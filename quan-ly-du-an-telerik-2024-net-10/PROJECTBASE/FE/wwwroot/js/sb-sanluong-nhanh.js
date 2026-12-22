/* =====================================================================================
   06/12/2026 — NHẬP NHANH SẢN LƯỢNG của người quản lý cho người lao động (SBSanLuongNhanh)
   Lưới NGƯỜI × CÔNG VIỆC theo ngày hoặc khoảng ngày (≤31): chọn trường Giờ / Khối lượng / OT giờ / OT KL,
   gõ thẳng vào ô, ↑↓←→ / Enter di chuyển, dán khối từ Excel (Ctrl+V), kéo chọn vùng → «Điền» / «Xoá», chép ngày trước,
   thành tiền TẠM TÍNH (cùng công thức bảng công, tính ở máy chủ) theo dòng + tổng → «Lưu» ghi bảng công qua
   dbo.sp_CL_CHAMNHANH_GhiCong (tự đưa việc chưa có vào kế hoạch chi phí 0đ, lịch sử theo ô Nguon NHANH).
   Đợt 2 (06/12 tối):
   • Việc PHÁT SINH ngoài dự kiến phân công của người (ô có nhãn «PS») → khi Lưu tự BỔ SUNG PHÂN CÔNG (sp_DUAN_PHANBO_CONGVIEC,
     lịch sử + phục hồi ở màn Phân bổ nhanh). Bỏ chọn «Tự bổ sung phân công» ở chân để chỉ ghi công.
   • Cột «Khoán chung (₫)»: việc chung chung không có trong danh mục công việc → ghi một cục số tiền + nội dung (việc 'cp-khac').
   • Tab «Phân công người chấm»: giao người lao động cho người quản lý / tổ trưởng (có tài khoản) theo thời gian; người được giao
     chỉ thấy / nhập cho người của mình; giao hàng loạt, lọc tổ / chưa có người chấm, chép sang dự án / kỳ khác, lịch sử + phục hồi.
   API: POST /ChamCongNhanVien/SanLuongNhanhApi/{duan|ds|tinh|ghi|pc-ds|pc-tim|pc-gan|pc-bo|pc-chep|pc-ls|pc-phuchoi}.
   Quyền theo dự án (fn_CL_CHAMNHANH_Quyen): bit 1 xem, bit 2 ghi; người chỉ được phân công người lao động = xem + ghi trong phạm vi.
   Mở: SBSanLuongNhanh.mo({ duAnId, ngay, tab: 'pc' }) · link ?slnhanh=1&duAnId=&ngay=yyyy-mm-dd[&tab=pc][&saisot=1 mở hộp Sai sót]
   ===================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBSanLuongNhanh || !$) return;
    var API = "/ChamCongNhanVien/SanLuongNhanhApi/";
    /* 07/12 (chủ dự án «căn cứ những chức năng này, thiết lập công thức cho phù hợp và tự động điền cho đúng»):
       NÚT GẠT MẶC ĐỊNH = «Trong giờ» · «Tăng ca» · «Đơn giá» — mỗi CỘT tự nhập vào ĐÚNG trường làm ra tiền theo CÁCH TÍNH THẬT của việc
       (SP «ds» trả Cach / TheoGio từ DM_CONGVIEC_QUYDOI như fn_CL_QuyDoi: GIO · KY · KHOANDUAN tính theo giờ, còn lại theo khối lượng):
         Trong giờ (AUTO)    → việc theo giờ: Giờ (TGian)       · việc theo KL: KL (KLuong)
         Tăng ca  (AUTO_OT)  → việc theo giờ: OT giờ (OT_TGian) · việc theo KL: OT KL (OT_KLuong)
         Khoán chung          → luôn số tiền (KLuong)
       → không còn nhập nhầm trường ra tạm tính 0. 4 trường riêng (KL / Giờ / OT KL / OT giờ) vẫn chọn được ở «Trường nhập» (thanh công cụ)
       cho trường hợp đặc biệt (vd ghi giờ cho việc theo KL để thống kê giờ công).
       --- mô tả 4 trường gốc (giữ để tham chiếu) ---
       NÚT GẠT TRƯỜNG NHẬP (KL · Giờ · OT KL · OT giờ · Giá) — chọn lưới đang nhập / hiển thị TRƯỜNG nào.
       Mỗi ô người × việc × ngày có 4 con số (cột CHAMCONGNHANSUCHINHLY_CONGVIEC); lưới chỉ hiện 1 trường một lúc cho gọn,
       chấm xanh trong ô = ô có số ở trường khác. Thành tiền (fn_CL_QuyDoi, cùng công thức bảng công / SP «tinh»):
         - việc «theo giờ»  (DM_CONGVIEC.LoaiChamCongId ≠ 2): mức công ÷ giờ công/ngày (8) × (Giờ + OT giờ × hệ số OT)
         - việc «theo KL»   (LoaiChamCongId = 2)           : mức công ÷ định mức × (KL + OT KL × hệ số OT)
         - hệ số OT = NHANSUCHINHLY.HeSoOT (chủ nhật HeSoCN), mặc định 1,3; ngày trước fn_CL_QuyTacTien_TuNgay() hệ số 1.
       → Nhập vào trường KHÔNG làm ra tiền cho loại việc đó (vd «Giờ» cho việc theo KL) thì tạm tính = 0: nhãn «theo KL/theo giờ»
         ở tiêu đề cột đổi màu (.lech) để báo. Không âm (SP 51454, loiO()); Giờ + OT giờ > 24 / việc / ngày chỉ ĐÁNH DẤU vàng (canhO(), 07/12 chủ dự án «số nhập sao thì vẫn chấp nhận» — vẫn tính, vẫn lưu).
       «Giá» (data-truong='Gia') không phải trường sản lượng: lưới chuyển sang sửa ĐƠN GIÁ (mức công riêng người × việc, áp dụng từ «Từ ngày»).
       Mặc định khi tải: KL nếu khoảng đang xem có số KL hoặc không có giờ, ngược lại Giờ; người dùng đã bấm thì giữ lựa chọn (S.truongDaChon). */
    var TRUONG = [
        { k: "KLuong", t: "Khối lượng", n: "KL", g: "Khối lượng (sản lượng) làm trong giờ hành chính — ra tiền cho việc «theo KL»: mức công ÷ định mức × KL" },
        { k: "TGian", t: "Giờ", n: "Giờ", g: "Số giờ làm trong giờ hành chính — ra tiền cho việc «theo giờ»: mức công ÷ 8 × giờ (Giờ + OT ≤ 24/ngày)" },
        { k: "OT_KLuong", t: "OT khối lượng", n: "OT KL", g: "Khối lượng làm ngoài giờ (tăng ca) — việc «theo KL», nhân hệ số OT của người (mặc định 1,3; chủ nhật hệ số CN)" },
        { k: "OT_TGian", t: "OT giờ", n: "OT giờ", g: "Số giờ tăng ca — việc «theo giờ», nhân hệ số OT của người (mặc định 1,3; chủ nhật hệ số CN)" }];
    var TRUONG_K = ["TGian", "OT_TGian", "KLuong", "OT_KLuong"];
    var S = null;   // trạng thái phiên mở

    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Không kết nối được máy chủ."); });
    }
    document.addEventListener("sb:hangdoi-gui", function () { if (S && S.ds && S.$ && S.$.closest("body").length && typeof bangSua === "function" && !bangSua().length) tai(true); });
    function hdLuc() { var d = new Date(); return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 19); }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(x, d) { return x == null || x === "" || isNaN(x) ? "" : (+x).toLocaleString("vi-VN", { maximumFractionDigits: d == null ? 2 : d }); }
    function tien(x) { return so(Math.round(+x || 0), 0) + " ₫"; }
    function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function homNay() { return iso(new Date()); }
    function cong(s, n) { var d = new Date(s + "T00:00:00"); d.setDate(d.getDate() + n); return iso(d); }
    function thu(s) { var d = new Date(s + "T00:00:00"); return ["CN", "T2", "T3", "T4", "T5", "T6", "T7"][d.getDay()] + " " + s.slice(8, 10) + "/" + s.slice(5, 7); }
    function vn(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    function docSo(v) {   // nhận "1.234,5" (vi) hoặc "1234.5"
        v = String(v == null ? "" : v).trim().replace(/\s/g, "").replace(/₫|đ/gi, "");
        if (v === "" || v === "-") return null;
        if (/^\d{1,3}(\.\d{3})+(,\d+)?$/.test(v)) v = v.replace(/\./g, "").replace(",", ".");
        else v = v.replace(",", ".");
        var x = parseFloat(v);
        return isNaN(x) ? NaN : x;
    }
    function bao(ok, m) { if (ok && w.showSuccessNotify) w.showSuccessNotify(m); else if (!ok && w.showErrorNotify) w.showErrorNotify(m); else if (!ok) alert(m); }
    function key(ns, ngay, cv) { return String(ns).toLowerCase() + "|" + ngay + "|" + String(cv).toLowerCase(); }
    function lo(s) { return String(s || "").toLowerCase(); }

    /* ---------------- giao diện ---------------- */
    var CSS = "\
.sln-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}\
.sln{position:relative;background:var(--bg-card,#fff);border-radius:var(--sb-bo-khung,10px);width:min(1320px,100%);height:min(92vh,980px);display:flex;flex-direction:column;box-shadow:0 20px 60px rgba(0,0,0,.25);font-size:14px;color:var(--font-color-dark,#1f2937);overflow:hidden}\
.sln-dau{display:flex;align-items:center;gap:10px;padding:10px 14px 0;}\
.sln-dau h5{margin:0;font-size:16px;font-weight:700;flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.sln-dau h5 i{color:var(--primary-color);margin-right:6px}\
.sln .nut.sln-anq,.sln .sln-anq{display:none!important}\
.sln-tat{width:41px;height:41px;min-width:41px;flex:0 0 41px;padding:0;display:inline-flex;align-items:center;justify-content:center;border:0;background:transparent;border-radius:8px;font-size:20px;line-height:1;cursor:pointer;color:var(--font-color,#6f7b90)}\
.sln-phong{display:none;font-size:16px}\
.sln-nen.nhung{position:relative;inset:auto;z-index:auto;background:transparent;padding:0;display:block;margin:10px 0 0}\
.sln-nen.nhung .sln{width:100%;height:clamp(443px,72vh,780px);box-shadow:0 2px 10px rgba(15,23,42,.08);border:1px solid color-mix(in srgb,var(--primary-color,#4a6cd0) 30%,var(--border-color,#e2e7ee))}\
.sln-nen.nhung .sln-phong{display:inline-flex;align-items:center;justify-content:center}\
.sln-tk{margin:14px 12px 16px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff)}\
.sln-tk>summary{cursor:pointer;padding:10px 14px;font-weight:600;list-style:revert;color:var(--font-color-dark,#1f2937)}\
.sln-tk>summary i{color:var(--primary-color);margin-right:6px}.sln-tk>summary small{font-weight:400;color:var(--font-color,#6f7b90);font-size:12px}\
.sln-tk-than{padding:0 12px 12px}.sln-tk-trong{padding:14px;text-align:center;color:var(--font-color,#6f7b90)}\
.sln-tk-o{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px;margin-bottom:10px}\
.sln-tk-o>div{border:1px solid var(--border-color,#eef1f5);border-radius:var(--sb-bo-o,8px);padding:8px 10px;min-width:0;background:color-mix(in srgb,var(--primary-color,#4a6cd0) 4%,#fff)}\
.sln-tk-o span{display:block;font-size:12px;color:var(--font-color,#6f7b90)}.sln-tk-o b{display:block;font-size:16px;overflow-wrap:anywhere}.sln-tk-o small{display:block;font-size:12px;color:var(--font-color,#6f7b90)}\
.sln-tk-o .tien b{color:var(--primary-color)}\
.sln-tk-bang{overflow-x:auto;margin-top:8px}.sln-tk-bang table{width:100%;border-collapse:collapse;font-size:13px}\
.sln-tk-bang th{position:static;background:var(--bg-body,#f6f8fb);font-weight:600;padding:6px 8px;text-align:right;white-space:nowrap;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.sln-tk-bang th:first-child,.sln-tk-bang td:first-child{text-align:left}.sln-tk-bang td.sl{text-align:left;white-space:normal;min-width:140px}\
.sln-tk-bang td{padding:6px 8px;text-align:right;border-bottom:1px solid var(--border-color,#eef1f5);white-space:nowrap}\
.sln-tk-bang td small{display:block;color:var(--font-color,#6f7b90);font-size:12px}.sln-tk-bang .tg{font-weight:700}.sln-tk-bang .m{color:var(--text-muted,#c3c9d3)}\
html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang table{table-layout:auto!important;width:max-content!important;min-width:100%}\
html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang th,html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang td{white-space:nowrap;word-break:normal;overflow-wrap:normal;height:auto;overflow:visible}\
html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang td:first-child,html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang td.sl{white-space:normal;min-width:130px;max-width:200px}\
html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang th:first-child,html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang td:first-child{position:sticky;left:0;z-index:1;background:var(--bg-card,#fff);box-shadow:1px 0 0 var(--border-color,#eef1f5)}\
html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang th:first-child,html body:is(#idpagebodywrapper,*) .sln .sln-tk-bang tfoot td:first-child{background:var(--bg-body,#f6f8fb)}\
.sln-tk-bang tfoot td{font-weight:700;background:var(--bg-body,#f6f8fb)}.sln-tk-bang tr.loi td:first-child b,.sln-tk-bang .loi-n{color:var(--color-danger-text,#dc2626)}\
.sln-tong.dang-tinh,#slnTong.dang-tinh{opacity:.55}\
.sln-tat:hover{background:var(--primary-color-soft,#eef3fb)}\
.sln-tab{display:flex;gap:4px;padding:0 14px;border-bottom:1px solid var(--border-color,#e2e7ee);overflow-x:auto;flex:0 0 auto}\
.sln-tab button{min-height:41px;border:0;background:transparent;padding:0 12px;white-space:nowrap;cursor:pointer;color:var(--font-color,#6f7b90);border-bottom:2px solid transparent;font-weight:500}\
.sln-tab button.on{color:var(--primary-color);border-bottom-color:var(--primary-color);font-weight:600}\
.sln-tab .ngan{display:none}\
.sln-ss .dem{display:inline-block;min-width:20px;padding:0 6px;border-radius:999px;background:var(--danger-color,#c0392b);color:var(--primary-color-contrast,#fff);font-size:12px;line-height:20px}\
.sln-ss.co{border-color:var(--danger-color,#c0392b);color:var(--color-danger-text,#c0392b)}\
.sln-tab .dem{display:inline-block;min-width:20px;padding:0 6px;margin-left:6px;border-radius:999px;background:var(--bg-body,#eef1f5);font-size:12px}\
.sln-loc{display:grid;grid-template-columns:minmax(220px,2fr) minmax(130px,1fr) minmax(130px,1fr) auto;gap:8px;padding:10px 14px 0;align-items:end}\
.sln.pc .sln-loc{grid-template-columns:minmax(220px,2fr) minmax(130px,1fr) auto}\
.sln.pc .sln-loc .sl-only,.sln:not(.pc) .sln-loc .pc-only{display:none}\
.sln-loc label,.sln-hop label{display:block;font-size:12px;color:var(--font-color,#6f7b90);margin:0 0 2px}\
.sln-loc select,.sln-loc input,.sln-thanh input,.sln-thanh select,.sln-hop input,.sln-hop select,.sln-hop textarea{width:100%;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:4px 8px;background:var(--bg-card,#fff)}\
.sln .nut{min-height:41px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color);white-space:nowrap;min-width:max-content;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;font-weight:500}\
.sln .nut:hover{background:var(--primary-color-soft,#eef3fb)}\
.sln .nut:disabled{opacity:.5;cursor:default}\
.sln .nut.chinh{background:var(--primary-color);color:var(--primary-color-contrast,#fff);border-color:var(--primary-color)}\
.sln .nut.do{color:var(--color-danger-text,#c0392b)}\
.sln-p{flex:1 1 auto;min-height:0;display:flex;flex-direction:column}\
.sln-ssk{padding:8px 10px 12px;overflow:hidden}\
.sln-dau .sln-kh.on{border-color:var(--primary-color,#2563eb)!important;background:color-mix(in srgb,var(--primary-color,#2563eb) 10%,#fff)!important;color:var(--primary-color,#2563eb)!important}\
.sln-p[hidden]{display:none}\
.sln-thanh{display:flex;flex-wrap:wrap;gap:8px;padding:10px 14px;align-items:center;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.sln-gat{display:inline-flex;border:1px solid var(--border-color,#e2e7ee);border-radius:999px;padding:3px;gap:2px;background:var(--bg-body,#f6f8fb)}\
.sln-gat button{min-height:35px;border:0;border-radius:999px;background:transparent;padding:0 12px;white-space:nowrap;cursor:pointer;color:var(--font-color,#6f7b90)}\
.sln-gat button .ngan{display:none}\
.sln-gat button:hover{background:color-mix(in srgb,var(--primary-color,#2563eb) 6%,transparent)}\
.sln-gat button.on{background:linear-gradient(135deg,var(--primary-color,#4a6cd0),var(--primary-color-dark,color-mix(in srgb,var(--primary-color,#4a6cd0) 78%,#000)));color:var(--primary-color-contrast,#fff);font-weight:600;letter-spacing:.2px;box-shadow:0 2px 8px color-mix(in srgb,var(--primary-color,#4a6cd0) 38%,transparent),inset 0 1px 0 rgba(255,255,255,.22)}\
.sln-gat button.gia{color:var(--color-warning-text,#b26a00)}.sln-gat button.gia:hover{background:color-mix(in srgb,var(--warning-color,#d9822b) 10%,transparent)}\
.sln-gat button.gia.on{color:var(--primary-color-contrast,#fff);background:linear-gradient(135deg,var(--warning-color,#d9822b),color-mix(in srgb,var(--warning-color,#d9822b) 75%,#000));box-shadow:0 2px 8px color-mix(in srgb,var(--warning-color,#d9822b) 38%,transparent),inset 0 1px 0 rgba(255,255,255,.22)}\
.sln-thanh .dien{display:inline-flex;gap:6px;align-items:center}\
.sln-thanh .dien input{width:96px}\
.sln-thanh .themcv{width:220px}\
.sln-thanh .sln-cc{display:none}\
.sln-thanh .goiy{margin-left:auto;font-size:12px;color:var(--font-color,#6f7b90)}\
/* 07/12 Đợt 2: chế độ «Theo hạng mục» — nút ≥48px, chữ số lớn */\
.sln-than.hm .sln-hm{padding:10px 14px 14px}\
.sln-hm .hm-chon{display:flex;flex-direction:column;gap:8px}\
.sln-hm .hm-chip{display:flex;gap:8px;overflow-x:auto;padding-bottom:2px;scrollbar-width:thin}\
.sln-hm .hm-chip button{flex:0 0 auto;min-height:48px;max-width:220px;padding:4px 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);text-align:left;line-height:1.2;cursor:pointer;min-width:max-content}\
.sln-hm .hm-chip button b{display:block;font-size:14px}.sln-hm .hm-chip button small{display:block;max-width:190px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--font-color,#6f7b90);font-size:12px}\
.sln-hm .hm-chip button.on{border-color:var(--primary-color,#2563eb);background:color-mix(in srgb,var(--primary-color,#2563eb) 10%,#fff);color:var(--primary-color,#2563eb)}\
.sln-hm .hm-chip.ngay button{min-width:84px;text-align:center}\
.sln-hm .hm-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin:12px 0 8px;padding:10px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-khung,10px);background:var(--bg-body,#f8fafc)}\
.sln-hm .hm-ten{flex:1 1 220px;min-width:0;display:flex;flex-direction:column}.sln-hm .hm-ten b{font-size:15px}.sln-hm .hm-ten small{font-size:12.5px;color:var(--font-color,#6f7b90)}\
.sln-hm .hm-ten .khoa{color:var(--color-danger-text,#c53030)}\
.sln-hm .hm-gia{flex:1 1 100%;display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;font-size:13px;color:var(--font-color,#4a5568)}\
.sln-hm .hm-gia label{display:flex;align-items:center;gap:8px;margin:0;font-weight:400}\
.sln-hm .hm-gia .hm-dg{height:41px;width:130px;min-width:0;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:0 10px;text-align:right;font-weight:600;font-size:15px;background:var(--bg-white,#fff);color:inherit}\
.sln-hm .hm-gia .hm-dg:focus{outline:2px solid var(--primary-color,#3c5ba9);outline-offset:0}\
.sln-hm .hm-gia .hm-dg.sua{background:var(--color-warning-bg,#fff4e5);border-color:var(--color-warning,#f0a35e)}\
.sln-hm .hm-gia .hm-dg[readonly]{background:var(--bg-light,#f4f6fa);color:var(--font-color,#6f7b90)}\
.sln-hm .hm-gia .hm-tv{margin-left:auto;font-size:14px;color:var(--font-color,#4a5568);white-space:nowrap}.sln-hm .hm-gia .hm-tv b{color:var(--color-success-text,#2f855a);font-size:15px}\
.sln-hm .hm-tt small{font-size:11.5px;color:var(--font-color,#6f7b90);font-weight:400}\
.sln-hm .hm-gia small{font-size:12px;color:var(--color-warning-text,#b4690e)}\
.sln-hm .hm-gia .lk{border:0;background:none;padding:0 2px;min-height:0;height:auto;color:var(--primary-color,#3c5ba9);text-decoration:underline;font-size:12px}\
.sln-hm .hm-tong{display:flex;flex-direction:column;align-items:flex-end;line-height:1.15}.sln-hm .hm-tong span{font-size:12px;color:var(--font-color,#6f7b90)}.sln-hm .hm-tong b{font-size:18px;color:var(--primary-color,#2563eb);font-variant-numeric:tabular-nums}\
.sln-hm .hm-dau .nut{min-height:48px}\
.sln-hm .hm-ds{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:8px}\
.sln-hm .hm-ds li{display:flex;align-items:center;gap:10px;flex-wrap:wrap;padding:8px 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff)}\
.sln-hm .hm-ds li.sua{border-color:color-mix(in srgb,var(--warning-color,#d9822b) 60%,#fff);background:color-mix(in srgb,var(--warning-color,#d9822b) 6%,#fff)}\
.sln-hm .hm-ds li.loi{border-color:var(--danger-color,#c53030)}\
.sln-hm .hm-ds li.kho{background:repeating-linear-gradient(45deg,#fafbfc,#fafbfc 6px,#f1f3f6 6px,#f1f3f6 12px)}\
.sln-hm .hm-ng{flex:1 1 200px;min-width:0;display:grid;grid-template-columns:auto 1fr auto;grid-template-rows:auto auto;column-gap:8px;align-items:center}\
.sln-hm .hm-ng>.sbqr-nho{grid-row:1/3;width:44px;height:44px}.sln-hm .hm-ng>.sbqr-nho svg{width:38px!important;height:38px!important}\
.sln-hm .hm-ng .t{font-weight:600;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sln-hm .hm-ng .p{grid-column:2/4;font-size:12px;color:var(--font-color,#6f7b90);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.sln-hm .hm-ng .ngoai{color:var(--color-danger-text,#c53030)}\
.sln-hm .hm-tt{grid-column:3;grid-row:1;font-size:12.5px;color:var(--color-success-text,#2f855a);font-variant-numeric:tabular-nums;white-space:nowrap}\
.sln-hm .hm-so{display:flex;gap:6px;align-items:center;flex:0 0 auto}\
.sln-hm .hm-so .hm-dv{flex:0 0 auto;font-size:13px;color:var(--font-color,#4a5568);max-width:90px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.sln-hm .hm-so button{height:48px;min-width:48px;padding:0 6px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);font-weight:600;font-size:15px;cursor:pointer;color:var(--primary-color,#2563eb)}\
.sln-hm .hm-so button:disabled{opacity:.45;cursor:not-allowed}\
.sln-hm .hm-so .hm-c[data-hmc^='-']{color:var(--font-color,#4a5568)}\
.sln-hm .hm-so .hm-gt{height:48px;width:140px;min-width:96px;flex:1 1 140px;padding:0 6px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);text-align:center;font-weight:700;font-size:20px;color:var(--font-color-dark,#1f2937);background:var(--bg-body,#f6f8fb);font-variant-numeric:tabular-nums}\
.sln-hm .hm-so .hm-gt:focus{outline:none;border-color:var(--primary-color,#2563eb);box-shadow:0 0 0 2px color-mix(in srgb,var(--primary-color,#2563eb) 25%,transparent);background:var(--bg-card,#fff)}.sln-hm .hm-so .hm-gt:disabled{opacity:.45}\
.sln-hm .hm-so .hm-gt.sua{background:color-mix(in srgb,var(--warning-color,#d9822b) 16%,#fff)}\
.sln-hm .hm-so .hm-anh{position:relative;color:var(--font-color,#4a5568)}.sln-hm .hm-so .hm-anh.co{color:var(--color-success-text,#2f855a);border-color:color-mix(in srgb,var(--success-color,#2f855a) 45%,#fff)}\
.sln-hm .hm-so .hm-anh .dem{position:absolute;top:-6px;right:-6px;min-width:18px;height:18px;padding:0 4px;border-radius:9px;background:var(--success-color,#2f855a);color:var(--primary-color-contrast,#fff);font-size:11px;line-height:18px}\
.sln-hm .hm-ghi{margin-top:10px;font-size:12.5px;color:var(--font-color,#6f7b90)}\
.sln-thanh.hm .dien,.sln-thanh.hm [data-sln=xoa],.sln-thanh.hm [data-sln=chep],.sln-thanh.hm .goiy{display:none!important}\
.sln-thanh .sln-hmnut.chinh{border-color:var(--primary-color,#2563eb);color:var(--primary-color,#2563eb);background:color-mix(in srgb,var(--primary-color,#2563eb) 10%,#fff)}\
.sln-than{flex:1 1 auto;min-height:0;overflow:auto;position:relative}\
/* 06/12: lưới nhập sản lượng ≥413px hoặc lấp đầy — màn thấp thì cả khung cuộn, chân (tổng + Lưu) ghim đáy */\
.sln{overflow:auto}\
.sln-p[data-p=sl]{flex:1 0 auto}\
.sln-p[data-p=sl] .sln-than{flex:1 0 413px;min-height:413px}\
.sln-p[data-p=sl] .sln-chan{position:sticky;bottom:0;z-index:5;background:var(--bg-card,#fff)}\
.sln-thanh .themcv{display:none!important}\
.sln-ghichu{display:flex;flex-wrap:wrap;gap:4px 14px;padding:8px 14px;border-top:1px solid var(--border-color,#e2e7ee);font-size:12px;color:var(--font-color,#6f7b90);line-height:1.4}\
.sln-ghichu span{display:inline}\
.sln-ghichu span .sln-mau{display:inline-block;vertical-align:-2px;margin-right:6px}\
.sln-mau{display:inline-block;width:14px;height:14px;border:1px solid var(--border-color,#e2e7ee);border-radius:3px;flex:0 0 14px}\
.sln-mau.kho{background:repeating-linear-gradient(45deg,#eef1f5,#eef1f5 3px,#cfd6e0 3px,#cfd6e0 6px)}\
.sln-mau.sua{background:color-mix(in srgb,var(--warning-color,#d9822b) 14%,#fff)}\
.sln-mau.cham{width:8px;height:8px;flex-basis:8px;border:0;border-radius:50%;background:var(--primary-color,#2563eb);opacity:.55}\
.sln-ps{color:var(--color-warning-text,#b7791f)}\
.sln-bang{border-collapse:separate;border-spacing:0;min-width:100%;font-variant-numeric:tabular-nums}\
.sln table.sln-bang{table-layout:auto;width:auto}.sln table.sln-pcb{table-layout:auto;width:100%}\
.sln-bang th,.sln-bang td{border-bottom:1px solid var(--border-color,#e2e7ee);border-right:1px solid var(--border-color,#eef1f5);padding:0;background:var(--bg-card,#fff)}\
.sln-bang thead th{position:sticky;top:0;z-index:3;background:var(--bg-body,#f6f8fb);font-weight:600;font-size:12px;padding:6px 6px;text-align:center;vertical-align:bottom;cursor:pointer;min-width:96px;max-width:150px}\
.sln-bang thead th .ma{display:block;font-size:13px;color:var(--font-color-dark,#1f2937)}\
.sln-bang thead th .ten{display:block;width:0;min-width:100%;font-weight:400;color:var(--font-color,#6f7b90);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}\
.sln-bang thead th.ng{white-space:normal;overflow:hidden;text-align:left}\
.sln-bang thead th .ma{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}\
.sln-bang thead th.ng>span{display:block;width:0;min-width:100%;font-size:12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}\
.sln-dau .nut{flex:0 0 auto}\
.sln-quyen{padding:8px 14px 0}.sln-qhang{display:flex;align-items:center;gap:8px}.sln-qhang .sln-qchip{flex:1 1 auto;min-width:0}.sln-qrda{flex:0 0 auto;line-height:0}.sln-qrda:not([hidden]){display:flex;gap:8px;align-items:center}.sln-qrda:empty{display:none}\
.sln-qchip{display:flex;align-items:center;gap:8px;width:100%;min-height:41px;padding:6px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);text-align:left;cursor:pointer;font-size:13px}\
.sln-qchip>i{flex:0 0 auto;font-size:15px}.sln-qchip>span{flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sln-qchip small{font-size:12px;color:var(--font-color,#6f7b90)}\
.sln-qchip em{flex:0 0 auto;font-style:normal;font-weight:600;color:var(--primary-color);white-space:nowrap}.sln-qchip em i{margin-left:4px;font-size:11px}\
.sln-qchip.q-ceo>i,.sln-qchip.q-ld>i{color:var(--color-warning-text,#d9822b)}.sln-qchip.q-ql>i,.sln-qchip.q-pt>i{color:var(--color-success-text,#2f855a)}.sln-qchip.q-xem>i{color:var(--font-color,#6f7b90)}\
.sln-qchip.q-ceo,.sln-qchip.q-ld{background:color-mix(in srgb,var(--warning-color,#d9822b) 7%,#fff)}.sln-qchip.q-ql,.sln-qchip.q-pt{background:color-mix(in srgb,var(--success-color,#2f855a) 6%,#fff)}\
.sln-ql{margin-top:8px;border:1px solid var(--border-color,#e2e7ee);border-left:4px solid var(--primary-color,#4a6cd0);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);max-height:min(60vh,480px);overflow:auto}\
.sln-ql>.sln-trong{padding:14px}\
.sln-ql .ql-dau{position:sticky;top:0;z-index:1;display:flex;align-items:center;gap:10px;padding:10px 10px 10px 12px;background:var(--bg-card,#fff);border-bottom:1px dashed var(--border-color,#e2e7ee)}\
.sln-ql .ql-dau>i{color:var(--primary-color);font-size:15px}\
.sln-ql .ql-dau>span{flex:1 1 auto;min-width:0;display:flex;flex-direction:column;line-height:1.25}\
.sln-ql .ql-dau small{font-size:12.5px;color:var(--font-color,#6f7b90)}.sln-ql .ql-dau b{font-size:15px;color:var(--primary-color);overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.sln-ql .ql-x{flex:0 0 41px;width:41px;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-body,#f7f8fb);color:var(--font-color,#4a5568);font-size:16px;cursor:pointer}\
.sln-ql .ql-x:hover{background:var(--bg-body,#eef1f6)}\
.sln-ql .ql-nhom{padding:10px 12px}\
.sln-ql .ql-td{display:flex;align-items:center;gap:8px;font-weight:600;font-size:13.5px;margin-bottom:7px}.sln-ql .ql-td>i{width:16px;text-align:center;color:var(--primary-color)}\
.sln-ql .ql-td small{font-weight:400;font-size:12px;color:var(--font-color,#6f7b90)}\
.sln-ql .ql-td .so{margin-left:auto;min-width:22px;height:22px;padding:0 6px;border-radius:11px;background:var(--bg-body,#eef1f6);font-size:12px;line-height:22px;text-align:center;color:var(--font-color,#5b6576)}\
.sln-ql .ql-ds{display:flex;flex-wrap:wrap;gap:6px;min-width:0;padding-left:24px}\
.sln-ql .ql-n{display:inline-flex;align-items:center;gap:6px;height:32px;padding:0 10px 0 3px;border-radius:16px;background:var(--bg-body,#f3f5f9);font-size:13px;max-width:100%}\
.sln-ql .ql-n .av{flex:0 0 26px;width:26px;height:26px;border-radius:50%;background:color-mix(in srgb,var(--primary-color,#4a6cd0) 16%,#fff);color:var(--primary-color);font-style:normal;font-weight:700;font-size:12px;line-height:26px;text-align:center}\
.sln-ql .ql-n .t{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-weight:500}\
.sln-ql .ql-n em{font-style:normal;font-size:11.5px;color:var(--color-success-text,#2f855a);white-space:nowrap}\
.sln-ql .ql-rong{font-size:13px;color:var(--font-color,#8a93a3)}\
.sln-ql .ql-cuoi{display:flex;align-items:center;gap:8px;margin:2px 12px 10px;padding:8px 10px;border-radius:var(--sb-bo-o,8px);background:var(--bg-body,#f7f8fb);font-size:12.5px;color:var(--font-color,#6f7b90)}.sln-ql .ql-cuoi i{color:var(--primary-color)}\
.sln-ql .ql-ghi{padding:0 12px 12px;font-size:12.5px;color:var(--font-color,#6f7b90)}\
.sln-ql .ql-sua{display:flex;gap:8px;padding:0 12px 12px}.sln-ql .ql-sua .nut{flex:1 1 0;justify-content:center;text-decoration:none}.sln-ql .ql-sua .nut.mo{border-color:var(--primary-color);color:var(--primary-color)}\
.sln-ql .ql-qln{padding:0 12px 12px}\
.sln-loc .ngay-nhanh{grid-column:1/-1;display:flex;gap:8px}\
.sln-loc .ngay-nhanh .nut{flex:1 1 0;min-width:0;justify-content:center;gap:6px}\
#sbSlnNhung .sln-loc .da,#sbSlnNhung .sln-tab,#sbSlnNhung .sln-ss:not(.co){display:none}\
#sbSlnNhung .sln-loc{grid-template-columns:minmax(130px,1fr) minmax(130px,1fr) auto}\
#sbSlnNhung .sln-nen.nhung .sln{height:auto;max-height:none}\
#sbSlnNhung .sln-p[data-p=sl] .sln-than{flex:0 0 auto;min-height:413px;max-height:min(72vh,680px)}\
.sln-loc .k-datepicker{height:41px!important;display:block;width:100%!important;border:0;background:transparent;padding:0}\
.sln-loc .k-datepicker .k-picker-wrap{height:41px;display:flex;align-items:stretch;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);padding:0;overflow:hidden}\
.sln-loc .k-datepicker .k-input{min-height:0!important;height:auto!important;border:0!important;border-radius:0!important;flex:1 1 auto;min-width:0;padding:4px 8px!important;background:transparent}\
.sln-loc .k-datepicker .k-select{display:flex;align-items:center;justify-content:center;width:40px;height:auto;position:static;border:0}\
.sln-bang thead th .loai{display:inline-block;margin-top:2px;font-size:11px;font-weight:500;border-radius:6px;padding:0 6px;background:var(--bg-body,#eef1f5);color:var(--font-color,#6f7b90)}\
.sln-bang thead th .loai.lech{background:color-mix(in srgb,var(--warning-color,#d9822b) 16%,#fff);color:var(--color-warning-text,#b7791f)}\
.sln-bang thead th.cp{background:color-mix(in srgb,var(--warning-color,#d9822b) 10%,#f6f8fb)}.sln-bang thead th .loai.cp{background:color-mix(in srgb,var(--warning-color,#d9822b) 16%,#fff);color:var(--color-warning-text,#9a5a12)}\
.sln-cpthem.mo{border-color:var(--primary-color);color:var(--primary-color)}\
.sln-cpds{margin:0 14px 10px;border:1px solid var(--border-color,#e2e7ee);border-left:4px solid var(--warning-color,#d9822b);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff)}\
.sln-cpds .cp-dau{display:flex;align-items:center;gap:10px;padding:8px 8px 8px 12px;border-bottom:1px dashed var(--border-color,#e2e7ee)}\
.sln-cpds .cp-dau>span{flex:1 1 auto;min-width:0;display:flex;flex-direction:column;line-height:1.25}.sln-cpds .cp-dau small{font-size:12px;color:var(--font-color,#6f7b90)}.sln-cpds .cp-dau b{font-size:14px}\
.sln-cpds .ql-x{flex:0 0 41px;width:41px;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-body,#f7f8fb);cursor:pointer}\
.sln-cpds .cp-ds{display:flex;flex-wrap:wrap;gap:8px;padding:10px 12px}\
.sln-cpds .cp-n{display:inline-flex;align-items:center;gap:6px;min-height:36px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:18px;background:var(--bg-card,#fff);font-size:13px;cursor:pointer;max-width:100%}\
.sln-cpds .cp-n i{color:var(--color-warning-text,#d9822b);font-size:11px}.sln-cpds .cp-n em{font-style:normal;font-size:11.5px;color:var(--font-color,#6f7b90)}\
.sln-cpds .cp-n:hover{border-color:var(--warning-color,#d9822b);background:color-mix(in srgb,var(--warning-color,#d9822b) 6%,#fff)}\
.sln-cpds .cp-rong{padding:10px 12px;font-size:13px;color:var(--font-color,#6f7b90)}.sln-cpds .cp-ghi{padding:0 12px 10px;font-size:12px;color:var(--font-color,#6f7b90)}\
.sln-bang thead th .loai.khoan{background:color-mix(in srgb,var(--primary-color,#2563eb) 12%,#fff);color:var(--primary-color)}\
.sln-bang thead th .bo{border:0;background:transparent;color:var(--font-color,#6f7b90);cursor:pointer;padding:0 2px;font-size:12px}\
.sln-bang .ng{position:sticky;left:0;z-index:2;text-align:left;padding:4px 8px;min-width:190px;max-width:240px;cursor:pointer;background:var(--bg-card,#fff)}\
.sln-bang thead .ng{z-index:4;background:var(--bg-body,#f6f8fb);cursor:default}\
.sln-bang .ng>.sbqr-nho{float:left;margin:2px 8px 2px 0;width:46px;height:46px}.sln-bang .ng>.sbqr-nho svg{width:38px!important;height:38px!important}.sln-bang .ng>.sbqr-nho.an+.t{margin-left:0}\
.sln-bang .ng .t{display:block;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}\
.sln-bang .ng .p{display:block;font-size:12px;color:var(--font-color,#6f7b90);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}\
.sln-bang .ng .lh{display:block;margin-top:2px}.sln-bang .ng .lh .ccs-thieu{max-width:100%;overflow:hidden;text-overflow:ellipsis}\
.sln-bang .ng .ngoai{color:var(--color-warning-text,#b7791f)}\
.sln-bang .tt{text-align:right;padding:4px 8px;min-width:118px;white-space:nowrap;font-weight:600}\
.sln-bang thead .tt{text-align:right}\
.sln-bang tr.ngay td{background:var(--bg-body,#f1f5fb);font-weight:700;padding:6px 8px;position:sticky;left:0}\
.sln-bang tr.ngay td .khoa{font-weight:500;color:var(--color-danger-text,#c0392b);margin-left:8px;font-size:12px}\
.sln-bang td.o{position:relative;min-width:96px}\
.sln-bang td.o input{width:100%;height:40px;border:0;background:transparent;text-align:right;padding:0 8px;font:inherit;outline:none}\
.sln-bang td.o.chon{background:color-mix(in srgb,var(--primary-color,#2563eb) 12%,#fff)}\
.sln-bang td.o.dang{box-shadow:inset 0 0 0 2px var(--primary-color,#2563eb)}\
.sln-bang td.o.sua{background:color-mix(in srgb,var(--warning-color,#d9822b) 14%,#fff)}\
.sln-bang td.o.sua.chon{background:color-mix(in srgb,var(--warning-color,#d9822b) 24%,#fff)}\
.sln-bang td.o.loi{background:color-mix(in srgb,var(--danger-color,#dc2626) 12%,#fff);box-shadow:inset 0 0 0 1px var(--danger-color,#dc2626)}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.cp{background:color-mix(in srgb,var(--warning-color,#d9822b) 5%,#fff)!important}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.kho{background:repeating-linear-gradient(45deg,#eef1f5,#eef1f5 5px,#e1e6ed 5px,#e1e6ed 10px)!important}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.sua{background:color-mix(in srgb,var(--warning-color,#d9822b) 14%,#fff)!important}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.loi{background:color-mix(in srgb,var(--danger-color,#dc2626) 12%,#fff)!important}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.chon{background:color-mix(in srgb,var(--primary-color,#2563eb) 12%,#fff)!important}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.sua.chon{background:color-mix(in srgb,var(--warning-color,#d9822b) 24%,#fff)!important}\
.sln-bang td.o.loi input{color:var(--color-danger-text,#dc2626);font-weight:600}\
.sln-bang td.o .loi-chu{position:absolute;left:4px;top:2px;font-size:12px;line-height:1.1;color:var(--color-danger-text,#dc2626);pointer-events:none;white-space:nowrap}\
.sln-bang td.o.loi input{padding-top:12px}\
.sln-bang td.o.canh{background:var(--color-warning-bg,#fff8e1);box-shadow:inset 0 0 0 1px var(--color-warning,#e0a100)}\
html body:is(#idpagebodywrapper,*) .sln .sln-bang tbody td.o.canh{background:var(--color-warning-bg,#fff8e1)!important}\
.sln-bang td.o.canh input{padding-top:12px;color:var(--color-warning-text,#8a5a00);font-weight:600}\
.sln-bang td.o .loi-chu.canh-chu{color:var(--color-warning-text,#a86b00)}\
.sln-hm .hm-ds li.canh{border-color:var(--color-warning,#e0a100)}\
.sln-hm .hm-canh{flex:1 1 100%;font-size:12.5px;color:var(--color-warning-text,#8a5a00);background:var(--color-warning-bg,#fff8e1);border-radius:var(--sb-bo-o,8px);padding:4px 8px}\
.sln-tk-bang tr.canh td:first-child b,.sln-tk-bang .canh-n,.sln-tong-canh{color:var(--color-warning-text,#a86b00)}\
.sln-tong-loi{color:var(--color-danger-text,#dc2626);font-weight:600}\
.sln-bang td.o.kho input{color:var(--text-muted,#8a93a3);cursor:not-allowed;background:transparent}\
.sln-bang td.o.kho{cursor:not-allowed;background:repeating-linear-gradient(45deg,#eef1f5,#eef1f5 5px,#e1e6ed 5px,#e1e6ed 10px)}\
.sln-bang td.o.kho:after{content:'\\f023';font-family:'Font Awesome 5 Pro';font-weight:900;position:absolute;top:2px;right:4px;font-size:10px;color:var(--text-muted,#9aa3b2);pointer-events:none}\
.sln-bang td.o.kho.sua:after,.sln-bang td.o.kho.loi:after{content:none}\
.sln-bang td.o .phu{position:absolute;left:3px;right:3px;bottom:2px;font-size:11px;line-height:1.1;font-weight:600;color:var(--primary-color,#2563eb);text-align:right;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;pointer-events:none}\
.sln-bang td.o.co-phu input{padding-bottom:13px}\
.sln-bang td.o .cham{position:absolute;left:4px;top:4px;width:6px;height:6px;border-radius:50%;background:var(--primary-color,#2563eb);opacity:.55}\
.sln-bang td.o .ps{position:absolute;left:3px;bottom:2px;font-size:10px;line-height:1;font-weight:700;color:var(--color-warning-text,#b7791f);pointer-events:none}\
.sln-bang td.o .nd{position:absolute;left:3px;top:3px;font-size:10px;line-height:1;color:var(--primary-color);pointer-events:none}\
.sln-bang td.o .nd.thieu{color:var(--color-danger-text,#c0392b)}\
.sln-bang tfoot td{position:sticky;bottom:0;z-index:2;background:var(--bg-body,#f6f8fb);font-weight:700;text-align:right;padding:8px;white-space:nowrap}\
.sln-bang tfoot td.ng{z-index:4;text-align:left}\
.sln-trong{display:flex;align-items:center;justify-content:center;min-height:413px;color:var(--font-color,#6f7b90);text-align:center;padding:20px}\
.sln-chan{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee)}\
.sln-chan .tong{display:flex;flex-direction:column;margin-right:auto;min-width:0}\
.sln-chan .tong b{font-size:18px;color:var(--primary-color)}\
.sln-chan .tong span{font-size:12px;color:var(--font-color,#6f7b90)}\
.sln-chan .tong .chua{color:var(--color-warning-text,#b7791f)}\
.sln-chan .bs{display:inline-flex;align-items:center;gap:6px;min-height:41px;font-size:13px;cursor:pointer;color:var(--font-color-dark,#1f2937)}\
.sln-chan .bs input{width:18px;height:18px}\
.sln-chan .bs[hidden]{display:none}\
.sln-pc-loc{display:flex;flex-wrap:wrap;gap:8px;padding:10px 14px;align-items:center;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.sln-pc-loc select,.sln-pc-loc input[type=search]{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:4px 8px;background:var(--bg-card,#fff)}\
.sln-pc-loc input[type=search]{width:200px}\
.sln-pc-loc .chk{display:inline-flex;align-items:center;gap:6px;min-height:41px;cursor:pointer}\
.sln-pc-loc .chk input{width:18px;height:18px}\
.sln-pc-loc .phai{margin-left:auto;display:flex;gap:8px}\
.sln-pcb{width:100%;border-collapse:separate;border-spacing:0}\
.sln-pcb th,.sln-pcb td{border-bottom:1px solid var(--border-color,#e2e7ee);padding:6px 8px;text-align:left;vertical-align:middle;background:var(--bg-card,#fff)}\
.sln-pcb thead th{position:sticky;top:0;z-index:2;background:var(--bg-body,#f6f8fb);font-size:12px;font-weight:600}\
.sln-pcb td.ck,.sln-pcb th.ck{width:44px;text-align:center}\
.sln-pcb input[type=checkbox]{width:18px;height:18px;cursor:pointer}\
.sln-pcb tr.chon td{background:color-mix(in srgb,var(--primary-color,#2563eb) 8%,#fff)}\
.sln-pcb .t{font-weight:600}\
.sln-pcb .p{display:block;font-size:12px;color:var(--font-color,#6f7b90)}\
.sln-pcb .chua{color:var(--color-warning-text,#b7791f);font-weight:500}\
.sln-pcb .the{display:inline-block;border-radius:6px;padding:1px 8px;background:var(--bg-body,#eef1f5);font-size:12px}\
.sln-pc-gan{display:grid;grid-template-columns:minmax(220px,2fr) minmax(130px,1fr) minmax(130px,1fr) minmax(160px,1.4fr) auto auto;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee);align-items:end}\
.sln-pc-gan label{display:block;font-size:12px;color:var(--font-color,#6f7b90);margin:0 0 2px}\
.sln-pc-gan select,.sln-pc-gan input{width:100%;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:4px 8px;background:var(--bg-card,#fff)}\
.sln-pc-gan .ncw{display:flex;gap:6px}\
.sln-pc-gan .ncw select{flex:1 1 auto;min-width:0}\
.sln-pc-gan .ncw input{flex:0 0 130px}\
.sln-pc-gan .so{font-size:12px;color:var(--font-color,#6f7b90);grid-column:1/-1}\
.sln-hopnen{position:absolute;inset:0;z-index:30;background:rgba(15,23,42,.35);display:flex;align-items:center;justify-content:center;padding:16px}\
.sln-hop{background:var(--bg-card,#fff);border-radius:var(--sb-bo-khung,10px);width:min(560px,100%);max-height:100%;display:flex;flex-direction:column;box-shadow:0 12px 40px rgba(0,0,0,.25)}\
.sln-hop .hd{display:flex;align-items:center;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.sln-hop .hd b{flex:1 1 auto;font-size:15px}\
.sln-hop .bd{padding:12px 14px;overflow:auto;display:flex;flex-direction:column;gap:10px}\
.sln-hop .ft{display:flex;gap:8px;justify-content:flex-end;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee)}\
.sln-hop .dong-nd{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.4fr);gap:8px;align-items:center}\
.sln-hop .dong-nd span{font-size:13px}\
.sln-hop .ls{display:flex;gap:8px;align-items:center;border-bottom:1px solid var(--border-color,#eef1f5);padding:6px 0}\
.sln-hop .ls div{flex:1 1 auto;min-width:0}\
.sln-hop .ls small{display:block;color:var(--font-color,#6f7b90)}\
@media (max-width:767.98px){\
 .sln-nen{padding:0}\
 .sln{width:100%;height:100%;max-height:none;border-radius:0}\
 .sln-nen.nhung .sln{height:min(82vh,760px);border-radius:var(--sb-bo-khung,10px)}\
 .sln-tk{margin:10px 0}.sln-tk-o{grid-template-columns:repeat(2,minmax(0,1fr))}\
 .sln-dau{padding:6px 10px 0}\
 .sln-tab{padding:0 10px}\
 .sln-tab button{flex:1 1 0;padding:0 6px}\
 .sln-tab .dai{display:none}\
 .sln-tab .ngan{display:inline}\
 .sln-loc,.sln.pc .sln-loc{grid-template-columns:minmax(0,1fr) minmax(0,1fr) 44px;padding:8px 10px 0;gap:6px}\
 .sln.pc .sln-loc{grid-template-columns:minmax(0,1fr) 44px}\
 .sln-loc>div{min-width:0}\
 .sln-loc .k-widget,.sln-loc .k-datepicker,.sln-loc .k-picker{width:100%!important;min-width:0!important}\
 .sln-loc .da{grid-column:1/-1}\
 .sln-loc .tai .nut{width:44px;padding:0}\
 .sln-quyen{padding:8px 10px 0}.sln-qchip small{display:none}\
 .sln-loc .ngay-nhanh .nut{min-height:40px;padding:0 6px;font-size:13px}\
 #sbSlnNhung .sln-loc{grid-template-columns:minmax(0,1fr) minmax(0,1fr) 44px}\
 #sbSlnNhung .sln-kh{display:none}\
 #sbSlnNhung .sln-nen.nhung .sln{height:auto}\
 #sbSlnNhung .sln-p[data-p=sl] .sln-than{min-height:0;max-height:none;overflow-y:visible;overflow-x:auto}\
 #sbSlnNhung .sln-dau h5{font-size:15px}\
 .sln-bang .ng .t{white-space:normal;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;line-height:1.25}\
 .sln-loc .tai .nut .chu{display:none}\
 .sln-dau .sln-ss .chu,.sln-dau .sln-kh .chu{display:none}\
 .sln-thanh{padding:8px 10px;gap:6px}\
 .sln-gat{flex:1 1 0;min-width:0;display:grid;grid-template-columns:repeat(3,1fr);border-radius:16px}\
 .sln-gat button{padding:0 2px;min-height:38px;font-size:12px;white-space:nowrap;line-height:1.1;min-width:0;overflow:hidden;text-overflow:ellipsis}\
 .sln-gat button .dai{display:none}.sln-gat button .ngan{display:inline}\
 .sln-thanh .sln-cc{display:inline-flex;flex:0 0 44px;width:44px;padding:0}\
 .sln-thanh .sln-cc .chu{display:none}\
 .sln-thanh>.nut.sln-cpthem{flex:0 0 44px;width:44px;min-width:44px;padding:0;justify-content:center}.sln-thanh .sln-cpthem .chu{display:none}\
 .sln-cpds{margin:0 10px 10px}.sln-cpds .cp-n{min-height:40px}\
 .sln-thanh:not(.mo) .dien,.sln-thanh:not(.mo) [data-sln=xoa],.sln-thanh:not(.mo) [data-sln=chep],.sln-thanh:not(.mo) [data-sln=file],.sln-thanh:not(.mo) .themcv{display:none}\
 .sln-thanh .dien{flex:1 1 100%}\
 .sln-thanh .dien input{flex:1 1 auto;width:auto;min-width:0}\
 .sln-thanh .themcv{flex:1 1 100%;width:100%}\
 .sln-thanh>.nut:not(.sln-cc):not(.sln-cpthem){flex:1 1 calc(50% - 4px)}\
 .sln-thanh .goiy{display:none}\
 .sln-than.hm .sln-hm{padding:8px 10px 12px}\
 .sln-hm .hm-ds li{padding:8px}\
 .sln-thanh>.nut.sln-hmnut.sln-hmnut{flex:1 1 100%;order:1;min-height:48px}\
 .sln-hm .hm-ng{flex:1 1 100%}\
 .sln-hm .hm-so{flex:1 1 100%;gap:6px;min-width:0}\
 .sln-hm .hm-so button{flex:1 1 0;min-width:0;padding:0 2px}\
 .sln-hm .hm-so .hm-gt{flex:1 1 0;width:0;min-width:0}\
 .sln-hm .hm-so .hm-anh{flex:0 0 56px}\
 .sln-hm .hm-dau .nut{flex:1 1 100%}\
 .sln-bang .ng{min-width:150px;max-width:150px;padding:4px 6px}\
 .sln-bang .ng>.sbqr-nho{width:40px;height:40px;margin-right:6px}.sln-bang .ng>.sbqr-nho svg{width:34px!important;height:34px!important}\
 .sln-bang td.o,.sln-bang thead th{min-width:90px}\
 .sln-bang td.o input{padding:0 5px;font-variant-numeric:tabular-nums}\
 .sln-bang td.o input{height:44px}\
 .sln-chan{padding:8px 10px;display:grid;grid-template-columns:1fr 1fr;gap:8px}\
 .sln-chan .tong{grid-column:1/-1;flex-direction:row;flex-wrap:wrap;align-items:baseline;gap:2px 8px}\
 .sln-chan .bs{grid-column:1/-1}\
 .sln-chan .nut{width:100%}\
 .sln-pc-loc{padding:8px 10px;gap:6px}\
 .sln-pc-loc select,.sln-pc-loc input[type=search]{flex:1 1 calc(50% - 3px);min-width:0;width:auto}\
 .sln-pc-loc .phai{margin-left:0;flex:1 1 100%;display:grid;grid-template-columns:1fr 1fr}\
 .sln-pc-loc .phai .nut{width:100%}\
 .sln-pcb .an-dt{display:none}\
 .sln-pcb th,.sln-pcb td{padding:6px}\
 .sln-pc-gan{grid-template-columns:minmax(0,1fr) minmax(0,1fr);padding:8px 10px;gap:6px}\
 .sln-pc-gan>div{min-width:0}\
 .sln-pc-gan .k-widget,.sln-pc-gan .k-datepicker,.sln-pc-gan .k-picker{width:100%!important;min-width:0!important}\
 .sln-pc-gan .ncw select{min-width:0;width:auto}\
 .sln-pc-gan .sln-nc,.sln-pc-gan .sln-gc{grid-column:1/-1}\
 .sln-p[data-p=pc]{overflow:auto}\
 .sln-p[data-p=pc] .sln-than{flex:0 0 auto;overflow:visible;min-height:0}\
 .sln-p[data-p=pc] .sln-trong{min-height:200px}\
 .sln-pc-gan .ncw input{flex:0 0 40%;min-width:0;width:40%}\
 .sln-pc-gan .nut{width:100%}\
 .sln-hopnen{padding:0;align-items:flex-end}\
 .sln-hop{width:100%;max-height:90%;border-radius:12px 12px 0 0}\
 .sln-hop .dong-nd{grid-template-columns:1fr}\
 .sln-hop .ft{display:grid;grid-template-columns:1fr 1fr}\
 .sln-hop .ft .nut{width:100%}\
}";

    var NGUONG_DONG = 400, CO_TRANG = 50;   // 12/12/2026: quá 400 dòng (người × ngày) thì chia trang 50 người
    var CSS_TRANG = ".sln-trangbar{display:flex;align-items:center;gap:10px;flex-wrap:wrap;padding:6px 0}.sln-trangbar input{flex:1 1 220px;min-width:180px;max-width:360px;min-height:38px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);padding:4px 10px;background:var(--bg-card,#fff);color:inherit}" +
        ".sln-trangbar .tt{font-size:12.5px;color:var(--text-muted,#6b7280)}.sln-trangbar .tt b{color:var(--text-color,inherit)}.sln-trangbar .pg{display:inline-flex;align-items:center;gap:6px;margin-left:auto}" +
        ".sln-trangbar .pg button{min-width:38px;min-height:38px;border:1px solid var(--border-color,#d7dce5);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#4B69BD);font-size:18px;cursor:pointer}.sln-trangbar .pg button[disabled]{opacity:.45;cursor:not-allowed}";
    function napCss() { if (document.getElementById("sbSlnCss")) return; var s = document.createElement("style"); s.id = "sbSlnCss"; s.textContent = CSS + CSS_TRANG; document.head.appendChild(s); }

    function khung() {
        var h = "<div class='sln-nen' role='dialog' aria-modal='true' aria-label='Nhập nhanh sản lượng'><div class='sln'>" +
            "<div class='sln-dau'><h5><i class='fas fa-bolt' aria-hidden='true'></i>Nhập nhanh sản lượng cho người lao động</h5>" +
            "<button type='button' class='nut sln-kh' data-sln='kh' title='So với kế hoạch dự trù: khối lượng / tiền công từng công việc (danh mục Công việc) đã chấm ↔ kế hoạch, đánh giá vượt / chậm / tiết kiệm + chi phí khác' aria-label='So với kế hoạch'><i class='fas fa-balance-scale' aria-hidden='true'></i><span class='chu'>So với kế hoạch</span></button>" +
            "<button type='button' class='nut sln-xm' data-sln='xuatmau' title='Xuất Excel theo mẫu «Bảng chấm công cộng tác viên dự án» (tháng của «Từ ngày»): sheet chấm công tháng · TT NHAN SU · khối lượng' aria-label='Xuất theo mẫu'><i class='fas fa-file-excel' aria-hidden='true'></i><span class='chu'>Xuất theo mẫu</span></button>" +
            "<button type='button' class='nut sln-ss' data-sln='ss' title='Sai sót chấm công – chi phí: tự phát hiện (mỗi giờ, sau cập nhật theo file), khắc phục hoặc giải trình' aria-label='Sai sót'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i><span class='chu'>Sai sót</span><span class='dem' id='slnDemSs' hidden></span></button>" +
            "<button type='button' class='sln-tat sln-phong' data-sln='phong' title='Mở toàn màn (giữ nguyên số đang nhập)' aria-label='Mở toàn màn'><i class='fas fa-expand-alt' aria-hidden='true'></i></button>" +
            "<button type='button' class='sln-tat' data-sln='tat' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='sln-tab' role='tablist'><button type='button' class='on' data-tab='sl' role='tab'><i class='fas fa-th mr-1' aria-hidden='true'></i>Nhập sản lượng</button>" +
            "<button type='button' data-tab='pc' role='tab'><i class='fas fa-user-check mr-1' aria-hidden='true'></i><span class='dai'>Phân công người chấm</span><span class='ngan'>Người chấm</span><span class='dem' id='slnDemChua' hidden></span></button></div>" +
            "<div class='sln-loc'>" +
            "<div class='da'><label for='slnDuAn'>Dự án</label><select id='slnDuAn'><option value=''>Đang tải…</option></select></div>" +
            "<div class='sl-only'><label for='slnTu'>Từ ngày</label><input type='date' id='slnTu'></div>" +
            "<div class='sl-only'><label for='slnDen'>Đến ngày</label><input type='date' id='slnDen'></div>" +
            "<div class='pc-only'><label for='slnPcNgay'>Phân công tại ngày</label><input type='date' id='slnPcNgay'></div>" +
            "<div class='tai'><button type='button' class='nut' data-sln='tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt' aria-hidden='true'></i><span class='chu'>Tải</span></button></div>" +
            // 07/12 «trên di động màn hình nhỏ vẫn thao tác nhanh nhất»: chuyển ngày một chạm (giữ độ dài khoảng ngày, tự tải; có số chưa lưu thì hỏi như nút Tải)
            "<div class='sl-only ngay-nhanh' role='group' aria-label='Chuyển ngày nhanh'><button type='button' class='nut' data-ngay='-1' title='Lùi một ngày (giữ độ dài khoảng)'><i class='fas fa-chevron-left' aria-hidden='true'></i><span>Ngày trước</span></button>" +
            "<button type='button' class='nut' data-ngay='0' title='Về hôm nay'><i class='fas fa-calendar-day' aria-hidden='true'></i><span>Hôm nay</span></button>" +
            "<button type='button' class='nut' data-ngay='1' title='Tới một ngày (giữ độ dài khoảng)'><span>Ngày sau</span><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div></div>" +
            // 07/12 «chip Quyền của bạn + Ai được nhập?»: một dòng cho biết VÌ SAO mình được nhập; bấm → danh sách ai được nhập dự án này
            "<div class='sln-quyen' hidden><div class='sln-qhang'><span class='sln-qrda'></span><button type='button' class='sln-qchip' data-sln='quyen' aria-expanded='false'></button></div><div class='sln-ql' hidden></div></div>" +
            // ---- tab nhập sản lượng
            "<div class='sln-p' data-p='sl'>" +
            "<div class='sln-thanh'>" +
            "<div class='sln-gat' role='tablist'>" +
                "<button type='button' data-truong='AUTO' title='Trong giờ — mỗi cột TỰ nhập đúng trường làm ra tiền: việc theo giờ → số giờ, việc theo khối lượng → khối lượng (theo cách tính của danh mục Công việc)'><span class='dai'>Trong giờ</span><span class='ngan'>Trong giờ</span></button>" +
                "<button type='button' data-truong='AUTO_OT' title='Tăng ca (OT) — tự nhập OT giờ cho việc theo giờ, OT khối lượng cho việc theo khối lượng; tiền × hệ số OT của người (mặc định 1,3; chủ nhật hệ số CN)'><span class='dai'>Tăng ca (OT)</span><span class='ngan'>Tăng ca</span></button>" +
                "<button type='button' data-truong='KLuong' title='Khối lượng — nhập KL (sản lượng) cho MỌI việc: việc theo khối lượng ra tiền; việc theo giờ ghi KL để thống kê sản lượng (tiền vẫn theo giờ)'><span class='dai'>Khối lượng</span><span class='ngan'>KL</span></button>" +
                "<button type='button' data-truong='TGian' title='Giờ — nhập số giờ trong giờ hành chính cho MỌI việc: việc theo giờ ra tiền (mức công ÷ 8 × giờ); việc theo khối lượng ghi giờ để thống kê giờ công (tiền vẫn theo KL). Giờ + OT ≤ 24/ngày'><span class='dai'>Giờ</span><span class='ngan'>Giờ</span></button>" +
                "<button type='button' data-truong='OT_TGian' title='OT giờ — nhập số giờ tăng ca cho MỌI việc: việc theo giờ ra tiền × hệ số OT của người (mặc định 1,3; chủ nhật hệ số CN); việc theo khối lượng chỉ để thống kê'><span class='dai'>OT giờ</span><span class='ngan'>OT giờ</span></button>" +
                "<button type='button' data-truong='Gia' class='gia' title='Đơn giá: không nhập sản lượng mà sửa mức công riêng từng người × việc (₫/ĐVT hoặc ₫/công) — Lưu thì áp dụng từ «Từ ngày»'><span class='dai'>Đơn giá</span><span class='ngan'>Giá</span></button></div>" +
            "<button type='button' class='nut sln-hmnut' data-sln='hm' aria-pressed='false' title='Theo hạng mục: chọn MỘT công việc + MỘT ngày → danh sách người làm, bấm +1 / +5 / +10 hoặc Chia đều tổng của tổ, chụp ảnh minh chứng (đóng dấu giờ + GPS) — dễ nhập trên điện thoại. Bấm lần nữa về lưới'><i class='fas fa-list-ol' aria-hidden='true'></i><span class='chu'>Theo hạng mục</span></button>" +
            "<button type='button' class='nut sln-cc' data-sln='cc' title='Công cụ: điền / xoá ô chọn, chép ngày trước, thêm cột công việc' aria-label='Công cụ' aria-expanded='false'><i class='fas fa-sliders-h' aria-hidden='true'></i><span class='chu'>Công cụ</span></button>" +
            "<button type='button' class='nut sln-cpthem' data-sln='cpthem' hidden title='Thêm cột chi phí khác (xăng xe, ăn uống, lưu trú…) — nhập theo người × ngày như chấm công' aria-expanded='false'><i class='fas fa-receipt' aria-hidden='true'></i><span class='chu'>＋ Chi phí khác</span></button>" +
            "<span class='dien'><input type='text' inputmode='decimal' id='slnGiaTri' placeholder='Giá trị' aria-label='Giá trị điền'>" +
            "<button type='button' class='nut' data-sln='dien' title='Điền giá trị vào các ô đang chọn (kéo chuột / Shift+bấm để chọn vùng, bấm tiêu đề cột / tên người để chọn cả cột / dòng)'><i class='fas fa-fill-drip' aria-hidden='true'></i>Điền ô chọn</button></span>" +
            "<button type='button' class='nut do' data-sln='xoa' title='Xoá số ở các ô đang chọn'><i class='fas fa-eraser' aria-hidden='true'></i>Xoá ô chọn</button>" +
            "<button type='button' class='nut' data-sln='chep' title='Chép số của ngày liền trước sang ngày sau trong khoảng đang xem (chỉ ô trống)'><i class='fas fa-copy' aria-hidden='true'></i>Chép ngày trước</button>" +
            "<button type='button' class='nut' data-sln='file' title='Cập nhật sản lượng theo file có sẵn (sổ BM12 .xlsm / .xlsx): xem trước mới / thay đổi / bỏ qua rồi ghi vào bảng công'><i class='fas fa-file-import' aria-hidden='true'></i>Cập nhật theo file</button>" +
            "<select class='themcv' id='slnTruongRieng' aria-label='Trường nhập' title='Trường nhập: mặc định theo nút gạt (Trong giờ / Tăng ca / KL / Giờ / OT giờ); chọn «OT khối lượng» khi cần nhập riêng khối lượng tăng ca'>" +
                "<option value=''>Trường: theo nút gạt</option>" + TRUONG.filter(function (t) { return t.k === "OT_KLuong"; }).map(function (t) {   /* 07/12 tránh trùng: KL / Giờ / OT giờ đã ra nút gạt, ô chọn chỉ còn OT khối lượng */ return "<option value='" + t.k + "'>Trường riêng: " + t.t + "</option>"; }).join("") + "</select>" +
            "<select class='themcv' id='slnThemCv' aria-label='Thêm công việc phát sinh'><option value=''>+ Thêm việc phát sinh…</option></select>" +
            "<span class='goiy'>Gõ số · Enter/↑↓←→ · Ctrl+V dán khối Excel · kéo chọn vùng</span></div>" +
            "<div class='sln-cpds' hidden></div>" +
            "<div class='sln-than'><div class='sln-trong'>Chọn dự án và ngày rồi bấm «Tải».</div></div>" +
            "<div class='sln-ghichu'><b>Ghi chú:</b> <span><i class='sln-mau kho'></i>Ô sọc xám có <i class=\'fas fa-lock\'></i> = khoá, không nhập được: việc <b>chưa phân công</b> cho người này (phân công trước ở Phân bổ nhanh / Người lao động rồi mới chấm), ngày đã duyệt / chốt, ngoài thời gian bạn phụ trách, hoặc ô có nhiều dòng</span>" +
            "<span><i class='sln-mau sua'></i>Ô cam = đã sửa, chưa lưu</span><span><i class='sln-mau cham'></i>Chữ nhỏ góc dưới ô = số ở trường khác (KL / giờ / OT)</span>" +
            "<span><b class='sln-ps'>!</b> = số cũ của việc chưa phân công (chỉ xoá / giảm)</span><span>Khoán chung = một cục số tiền cho việc không có trong danh mục, bấm đúp ghi nội dung</span>" +
            "<span><b>Nút Trong giờ · Tăng ca</b> = tự nhập đúng trường theo cách tính từng việc (việc <b>theo KL</b> nhập khối lượng, việc <b>theo giờ</b> nhập số giờ); <b>KL</b> = nhập khối lượng cho mọi việc; <b>Giá</b> = sửa đơn giá người × việc. Mỗi ô có 4 số (KL / giờ / OT KL / OT giờ), lưới hiện 1, các số khác ghi nhỏ góc dưới. OT = tăng ca, nhân hệ số OT của người (mặc định 1,3)</span>" +
            "<span><b style='color:var(--color-warning-text, #b26a00)'>Đơn giá</b> = mức công RIÊNG từng người × việc (đổi ô nào chỉ đổi người đó) (₫/ĐVT việc theo khối lượng, ₫/công việc theo giờ): sửa rồi Lưu → áp dụng từ «Từ ngày», dòng đã chấm tháng chưa chốt tự tính lại; lịch sử + phục hồi ở Phân bổ nhanh</span>" +
            "<span>Tạm tính = thành tiền tự tính theo mức công của người × số nhập (chưa lưu thì chưa vào bảng công)</span></div>" +
            "<div class='sln-chan'><div class='tong'><b id='slnTong'>0 ₫</b><span id='slnTongPhu'>Thành tiền tạm tính của khoảng đang xem</span></div>" +
            "<label class='bs' hidden title='Việc phát sinh ngoài dự kiến phân công của người lao động: khi lưu tự thêm vào phân công công việc của người đó (có lịch sử + phục hồi ở màn Phân bổ nhanh)'><input type='checkbox' id='slnBoSung' checked><span id='slnBoSungChu'>Tự bổ sung phân công</span></label>" +
            "<button type='button' class='nut' data-sln='huy' disabled><i class='fas fa-undo' aria-hidden='true'></i>Bỏ thay đổi</button>" +
            "<button type='button' class='nut chinh' data-sln='luu' disabled><i class='fas fa-save' aria-hidden='true'></i>Lưu <span id='slnSoSua'></span></button>" +
            "<span id='slnTuLuu' class='sln-tuluu' aria-live='polite' style='margin-left:8px;font-size:12px;color:var(--color-success-text,#1f9d55);opacity:0'></span></div>" +
            "</div>" +
            // ---- tab phân công người chấm
            "<div class='sln-p' data-p='pc' hidden>" +
            "<div class='sln-pc-loc'>" +
            "<select id='slnPcTo' aria-label='Lọc tổ'><option value=''>Mọi tổ</option></select>" +
            "<input type='search' id='slnPcTim' placeholder='Tìm người lao động…' aria-label='Tìm người lao động'>" +
            "<label class='chk'><input type='checkbox' id='slnPcChua'>Chỉ người chưa có người chấm</label>" +
            "<span class='phai'><button type='button' class='nut' data-pc='chep'><i class='fas fa-clone' aria-hidden='true'></i>Chép phân công</button>" +
            "<button type='button' class='nut' data-pc='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử</button></span></div>" +
            "<div class='sln-than' id='slnPcThan'><div class='sln-trong'>Chọn dự án để xem phân công người chấm.</div></div>" +
            "<div class='sln-pc-gan'>" +
            "<div class='sln-nc'><label for='slnPcNc'>Người chấm (quản lý / tổ trưởng có tài khoản)</label><div class='ncw'><select id='slnPcNc'><option value=''>— Chọn —</option></select>" +
            "<input type='search' id='slnPcNcTim' placeholder='Tìm người khác…' aria-label='Tìm người chấm khác'></div></div>" +
            "<div><label for='slnPcTu'>Từ ngày</label><input type='date' id='slnPcTu'></div>" +
            "<div><label for='slnPcDen'>Đến ngày (trống = đến khi thôi)</label><input type='date' id='slnPcDen'></div>" +
            "<div class='sln-gc'><label for='slnPcGc'>Ghi chú</label><input type='text' id='slnPcGc' maxlength='300' placeholder='Tổ 1, ca sáng…'></div>" +
            "<button type='button' class='nut do' data-pc='bo' disabled title='Thôi phân công người chấm cho người đang chọn từ «Từ ngày»'><i class='fas fa-user-times' aria-hidden='true'></i>Thôi</button>" +
            "<button type='button' class='nut chinh' data-pc='gan' disabled><i class='fas fa-user-check' aria-hidden='true'></i>Giao <span id='slnPcSo'></span></button>" +
            "<div class='so' id='slnPcGoiY'>Tích chọn người lao động (hoặc tích tiêu đề để chọn cả danh sách đang lọc) rồi chọn người chấm và bấm «Giao». Người chấm chỉ thấy và nhập sản lượng cho người được giao trong thời gian giao.</div>" +
            "</div></div>" +
            "</div></div>";
        return $(h);
    }

    /* ---------------- hộp hỏi trong khung (thay confirm / prompt) ---------------- */
    function hop(o) {   // o: {tieuDe, html, nut:[{t, k, chinh, do}], sau(hopEl)} → Promise(k, $hop)
        var d = $.Deferred();
        var $n = $("<div class='sln-hopnen'><div class='sln-hop' role='dialog' aria-modal='true'><div class='hd'><b></b><button type='button' class='sln-tat' data-k='' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
            "<div class='bd'></div><div class='ft'></div></div></div>");
        $n.find(".hd b").text(o.tieuDe || "Xác nhận");
        $n.find(".bd").html(o.html || "");
        (o.nut || [{ t: "Huỷ", k: "" }, { t: "Đồng ý", k: "ok", chinh: 1 }]).forEach(function (b) {
            $("<button type='button' class='nut'></button>").addClass(b.chinh ? "chinh" : "").addClass(b.do ? "do" : "").attr("data-k", b.k).text(b.t).appendTo($n.find(".ft"));
        });
        function xong(k) { $n.remove(); $(document).off("keydown.slnhop"); d.resolve(k, $n); }
        $n.on("click", "[data-k]", function () {
            var k = this.getAttribute("data-k");
            if (k && o.kiem) { var loi = o.kiem(k, $n); if (loi) { bao(false, loi); return; } }
            xong(k);
        });
        $n.on("mousedown", function (e) { if (e.target === $n[0]) $n.data("nen", 1); });
        $n.on("click", function (e) { if (e.target === $n[0] && $n.data("nen")) xong(""); $n.data("nen", 0); });
        $(document).on("keydown.slnhop", function (e) { if (e.key === "Escape") { e.preventDefault(); e.stopImmediatePropagation(); xong(""); } });
        S.$.find(".sln").append($n);
        if (o.sau) o.sau($n);
        setTimeout(function () { var f = $n.find(".bd input,.bd select,.bd textarea")[0] || $n.find(".ft .chinh")[0]; if (f) f.focus(); }, 30);
        return d.promise();
    }
    function hoi(tieuDe, cau, chu) { return hop({ tieuDe: tieuDe, html: "<div>" + esc(cau) + "</div>", nut: [{ t: "Huỷ", k: "" }, { t: chu || "Đồng ý", k: "ok", chinh: 1 }] }).then(function (k) { return k === "ok" ? true : $.Deferred().reject(); }); }

    /* ---------------- dữ liệu ---------------- */
    function ngayTrongKhoang() { var a = [], d = S.ds.TuNgay; while (d <= S.ds.DenNgay) { a.push(d); d = cong(d, 1); } return a; }
    function khoaNgay(ngay) {
        if (ngay > S.ds.HomNay) return "Ngày sau hôm nay";
        var t = (S.ds.Thang || []).filter(function (x) { return x.Thang === ngay.slice(0, 7); })[0];
        if (t && t.Chot) return "Tháng đã duyệt cuối";
        if (t && t.Bm12) return "Sổ BM12 đã chốt";
        return "";
    }
    function ngoaiPhuTrach(ns, ngay) {   // người chấm được phân công: người / ngày ngoài thời gian phụ trách
        if (!S.ds.PhamVi) return false;
        return !(S.ds.PhuTrach || []).some(function (p) { return lo(p.NhanSuId) === lo(ns) && p.TuNgay <= ngay && (!p.DenNgay || p.DenNgay >= ngay); });
    }
    function chiXem() { return !S.ds || (S.ds.Quyen & 2) === 0; }
    function o(ns, ngay, cv) { var k = key(ns, ngay, cv); return S.o[k] || (S.o[k] = { ns: ns, ngay: ngay, cv: cv, goc: {}, gt: {}, ThanhTien: 0, SoDong: 0, nd: "", ndGoc: "" }); }
    function laKhoan(cv) { return !!S.ds && !!S.ds.KhoanId && lo(cv) === lo(S.ds.KhoanId); }
    /* 06/12: chế độ «Đơn giá» — sửa mức công người × việc ngay trên lưới (lưu qua lệnh 'gia' → Phân bổ nhanh, có lịch sử + phục hồi) */
    function laGia() { return !!S && S.truong === "Gia"; }
    function kGia(ns, cv) { return lo(ns) + "|" + lo(cv); }
    function giaGoc(ns, cv) { return S.giaGoc ? S.giaGoc[kGia(ns, cv)] || null : null; }
    function giaHien(ns, cv) { var k = kGia(ns, cv), g = S.giaGoc && S.giaGoc[k]; if (!g) return null; return S.giaSua && S.giaSua[k] != null ? S.giaSua[k] : g.DonGia; }
    function soGiaSua() { return S && S.giaSua ? Object.keys(S.giaSua).length : 0; }
    function nSua() { return (S && S.ds ? bangSua().length : 0) + soGiaSua(); }
    function giaGui() {   // việc theo khối lượng: mức công = đơn giá × định mức (DonVi)
        return Object.keys(S.giaSua || {}).map(function (k) { var g = S.giaGoc[k], v = S.giaSua[k]; return { NhanSuId: g.ns, CongViecId: g.cv, MucCong: g.Kl ? Math.round(v * g.DonVi * 100) / 100 : v }; });
    }
    function giaKhoa(ns, c) { return chiXem() || !!S.ds.PhamVi || !c || !!c.Khoan || !giaGoc(ns, c.CongViecId); }
    function oGiaHtml(p, c, ci, ri) {
        var g = giaGoc(p.NhanSuId, c.CongViecId), kh = giaKhoa(p.NhanSuId, c), v = giaHien(p.NhanSuId, c.CongViecId), sua = !!g && S.giaSua[kGia(p.NhanSuId, c.CongViecId)] != null;
        var tip = c.Khoan ? "Khoán chung không có đơn giá (nhập thẳng số tiền)" : !g ? "Chưa phân công việc này cho người này — chưa có đơn giá" :
            chiXem() ? "🔒 Bạn chỉ có quyền xem dự án này" : S.ds.PhamVi ? "🔒 Người được phân công chấm không đổi được đơn giá" :
            "Đơn giá " + (g.Kl ? "₫/" + (c.DinhMuc || "đơn vị") + " (mức công " + so(g.MucCong, 0) + " ₫ / " + so(g.DonVi) + " " + (c.DinhMuc || "") + ")" : "₫/công") +
            (g.NgayApDung ? " · đang hiệu lực từ " + vn(g.NgayApDung) : "") + (sua ? " · giá cũ " + so(g.DonGia) : "") + " — sửa rồi Lưu: áp dụng từ " + vn(S.ds.TuNgay);
        return "<td class='o" + (kh ? " kho" : "") + (sua ? " sua" : "") + "' data-r='" + ri + "' data-c='" + ci + "' title='" + esc(tip) + "'>" +
            "<input type='text' inputmode='decimal' enterkeyhint='next' autocomplete='off' value='" + (v != null ? so(v) : "") + "'" + (kh ? " readonly tabindex='-1' aria-disabled='true'" : "") + " aria-label='" + esc(p.HoTen + " · đơn giá · " + (c.Ma || c.TenGoi || "")) + "'></td>";
    }
    function veGiaCot(ns, c) {   // một đơn giá hiện ở mọi ngày của người đó
        var cv = S.cot[c]; if (!cv) return;
        var v = giaHien(ns, cv.CongViecId), sua = S.giaSua[kGia(ns, cv.CongViecId)] != null;
        S.hang.forEach(function (hg, ri) { if (lo(hg.ns) !== lo(ns)) return; var td = oTd(ri, c); td.find("input").val(v != null ? so(v) : ""); td.toggleClass("sua", sua); });
    }
    function theoGio(c) { return c && c.TheoGio != null ? +c.TheoGio === 1 : +(c && c.LoaiChamCongId) !== 2; }   // cách tính thật (SP «ds»), BE cũ: theo LoaiChamCongId
    function tr(ci) {   // trường đang nhập của cột: khoán chung luôn số tiền (KLuong); tự động theo cách tính của việc
        var c = S.cot[ci]; if (c && c.Khoan) return "KLuong";
        if (S.truong === "AUTO") return theoGio(c) ? "TGian" : "KLuong";
        if (S.truong === "AUTO_OT") return theoGio(c) ? "OT_TGian" : "OT_KLuong";
        return S.truong;
    }
    function tenTruong() { return S.truong === "AUTO" ? "Trong giờ (tự theo cách tính)" : S.truong === "AUTO_OT" ? "Tăng ca (tự theo cách tính)" : laGia() ? "Đơn giá" : (TRUONG.filter(function (t) { return t.k === S.truong; })[0] || { t: S.truong }).t; }
    // 07/12 nguyên tắc chung: người lao động luôn kèm mã QR thẻ riêng (helper SBChamNhanh.qrNguoi — chưa phát thẻ / không quyền thì tự ẩn)
    function qrNg(ns) { return w.SBChamNhanh && w.SBChamNhanh.qrNguoi ? w.SBChamNhanh.qrNguoi(ns, S.$.find("#slnDuAn").val() || null) : ""; }
    function laCp(c) { return !!c && (+c.ChiPhi === 1 || c.Cach === "CHIPHI"); }   // khoản chi phí khác (Quy đổi CHIPHI)
    function cpTien(c) { return !c.DinhMuc || /đồng|vnd|₫/i.test(c.DinhMuc); }   // chưa có đơn vị riêng → số nhập = số tiền
    function laPS(ns, cv) {   // cùng quy tắc fn_CL_CHAMNHANH_PhatSinh
        if (laKhoan(cv) || (S.cpSet && S.cpSet[lo(cv)])) return false;   // 07/12: chi phí khác không cần phân công
        var g = S.gan[lo(ns)];
        if (g) return !g[lo(cv)];
        return !!S.coGanDuAn && !S.ganDuAn[lo(cv)];
    }
    function doi(x) { return TRUONG_K.some(function (f) { return (x.gt[f] || 0) !== (x.goc[f] || 0); }) || (laKhoan(x.cv) && (x.nd || "") !== (x.ndGoc || "")); }
    function bangSua() { var a = []; Object.keys(S.o).forEach(function (k) { if (doi(S.o[k])) a.push(S.o[k]); }); return a; }
    /* 07/12: kiểm ngay tại ô theo đúng quy tắc SP (51454) — ô sai tô đỏ, không gửi tạm tính, chặn Lưu; các ô khác vẫn tạm tính */
    function loiO(x) {
        if (!x || !x.gt) return "";
        if (TRUONG_K.some(function (f) { return (x.gt[f] || 0) < 0; })) return "Số liệu không được âm";
        return "";
    }
    /* 07/12 (chủ dự án «nhập quá cũng được tính nhưng có cảnh báo», «không được loại», «số nhập sao thì vẫn chấp nhận», «chỉ đánh dấu để quản lý nhận biết»):
       giờ + OT > 24 / việc / ngày → ô vàng + chữ nhỏ, VẪN tạm tính, VẪN lưu (SP đã bỏ chặn); tính từ số liệu nên mở lại sau khi lưu vẫn thấy */
    function canhO(x) {
        if (!x || !x.gt || loiO(x)) return "";
        var g = (x.gt.TGian || 0) + (x.gt.OT_TGian || 0);
        return g > 24 ? "Giờ + OT của một việc trong ngày là " + so(g) + " giờ — vượt 24 giờ (vẫn tính, chỉ đánh dấu để quản lý kiểm tra)" : "";
    }
    function canhNgan(x) { return canhO(x) ? "⚠ > 24 giờ" : ""; }   // ngắn để vừa ô hẹp điện thoại; chi tiết ở title ô
    function dsCanh() { return S && S.o ? Object.keys(S.o).map(function (k) { return S.o[k]; }).filter(function (x) { return coSo(x) && canhO(x); }) : []; }
    function loiNgan(x) { return loiO(x) ? "không được âm" : ""; }
    function dsLoi() { return S && S.o ? Object.keys(S.o).map(function (k) { return S.o[k]; }).filter(function (x) { return doi(x) && loiO(x); }) : []; }
    function coSo(x) { return TRUONG_K.some(function (f) { return x.gt[f]; }); }
    function oPS() { return bangSua().filter(function (x) { return coSo(x) && laPS(x.ns, x.cv); }); }

    // 07/12: nhảy tới NGÀY có dữ liệu mới nhất của dự án đang chọn (khi người dùng chưa tự chọn ngày) + báo một dòng
    function ngayMoiNhat(bao1) {
        if (!S || S.ngayTay) return;
        var d = duAnDangChon(); if (!d || !d.MoiNhatNgay) return;
        var ng = String(d.MoiNhatNgay).slice(0, 10), luc = String(d.MoiNhatLuc || "");
        if (ng > homNay()) return;
        S.$.find("#slnTu").val(ng); S.$.find("#slnDen").val(ng);
        if (bao1) bao(true, "Mở sẵn dữ liệu mới nhất: " + (S.daTuChonDa ? (d.MaDuAn || d.TenDuAn || "") + " · " : "") + "ngày " + ng.slice(8, 10) + "/" + ng.slice(5, 7) +
            (luc ? " (cập nhật " + luc.slice(11, 16) + " " + luc.slice(8, 10) + "/" + luc.slice(5, 7) + ")" : "") + ".");
    }
    function taiDuAn(chon) {
        return api("duan", {}).then(function (a) {
            a = (a || []).filter(function (d) { return (d.Quyen & 1) === 1; });
            a.sort(function (x, y) { return (y.SoNguoi || 0) - (x.SoNguoi || 0) || String(x.MaDuAn || "").localeCompare(String(y.MaDuAn || "")); });
            S.dsDuAn = a;
            var sel = S.$.find("#slnDuAn");
            if (!a.length) { sel.html("<option value=''>Bạn chưa được phân công chấm công dự án nào</option>"); return; }
            sel.html("<option value=''>— Chọn dự án —</option>" + a.map(function (d) {
                var t = (d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || ""); if (t.length > 70) t = t.slice(0, 68) + "…";
                var phu = d.PhamVi ? " (bạn chấm " + (d.SoPhuTrach || 0) + " người)" : (d.SoNguoi ? " (" + d.SoNguoi + " người)" : "");
                return "<option value='" + d.Id + "'>" + esc(t) + phu + "</option>";
            }).join(""));
            var co = a.filter(function (d) { return lo(d.Id) === lo(chon); })[0];
            // 07/12 (chủ dự án «có phát sinh dữ liệu mới nhất thì cho mặc định chọn»): không chỉ định → dự án có tự khai / điểm danh / nhập-sửa mới nhất (MoiNhatLuc, SP lệnh duan)
            var moi = a.filter(function (d) { return d.MoiNhatLuc; }).sort(function (x, y) { return String(y.MoiNhatLuc).localeCompare(String(x.MoiNhatLuc)); })[0];
            if (co) sel.val(co.Id); else if (a.length === 1) sel.val(a[0].Id); else if (moi) { sel.val(moi.Id); S.daTuChonDa = true; }
        }, function (m) { S.$.find("#slnDuAn").html("<option value=''>" + esc(m) + "</option>"); });
    }
    /* ---------- QUYỀN: chip «Quyền của bạn» + khung «Ai được nhập?» (nguồn dbo.fn_CL_SL_Quyen — không thêm quyền mới) ----------
       CEO = ceo/admin · LANHDAO = vai trò có quyền Duyệt màn Chấm công dự án (mọi dự án) · QUANLY = được phân công quản lý chấm công
       · QUANLY_XEM = phân công chỉ xem · PHUTRACH = tổ trưởng nhập cho người được giao. Người lao động khác tự khai qua mã QR. */
    var NGUON_Q = {
        CEO: { t: "Toàn quyền", g: "ceo / admin — nhập, sửa, duyệt mọi dự án", c: "ceo" },
        LANHDAO: { t: "Lãnh đạo", g: "vai trò có quyền Duyệt chấm công — nhập, sửa, duyệt mọi dự án", c: "ld" },
        QUANLY: { t: "Quản lý chấm công", g: "được phân công dự án này — nhập, sửa", c: "ql" },
        QUANLY_XEM: { t: "Chỉ xem", g: "được phân công xem — không sửa được", c: "xem" },
        PHUTRACH: { t: "Tổ trưởng", g: "nhập cho người lao động được giao phụ trách", c: "pt" }
    };
    function veQuyen() {
        var d = duAnDangChon(), $q = S.$.find(".sln-quyen");
        if (!d) { $q.prop("hidden", true); return; }
        var n = NGUON_Q[d.NguonQuyen] || { t: "Chỉ xem", g: "không được nhập trực tiếp", c: "xem" };
        var g = n.g; if (d.NguonQuyen === "QUANLY" && (d.Quyen & 4)) g = g.replace("nhập, sửa", "nhập, sửa, duyệt");
        $q.prop("hidden", false).find(".sln-qchip").attr("class", "sln-qchip q-" + n.c).html(
            "<i class='fas fa-user-shield' aria-hidden='true'></i><span>Quyền của bạn: <b>" + esc(n.t) + "</b><small> — " + esc(g) + "</small></span>" +
            "<em>Ai được nhập? <i class='fas fa-chevron-down' aria-hidden='true'></i></em>");
        $q.find(".sln-ql").prop("hidden", true).empty(); $q.find(".sln-qchip").attr("aria-expanded", "false");
        // 07/12 nguyên tắc chung: dự án luôn kèm mã QR chấm công (helper SBChamNhanh.qrNho — theo quyền sẵn có, không có mã thì tự ẩn)
        var qr = w.SBChamNhanh && w.SBChamNhanh.qrNho ? w.SBChamNhanh.qrNho(d.Id) : "";
        var av = w.SBDuAnAnh ? w.SBDuAnAnh.html(d.Id, d.MaDuAn, { sua: true, ten: d.TenDuAn }) : "";   // 13/12: ảnh đại diện dự án cạnh QR
        $q.find(".sln-qrda").html(av + qr).prop("hidden", !(av || qr));
        if (qr && w.SBChamNhanh.qrQuet) w.SBChamNhanh.qrQuet();
    }
    function moQuyen() {
        var $q = S.$.find(".sln-quyen"), $p = $q.find(".sln-ql"), d = duAnDangChon(); if (!d) return;
        if (!$p.prop("hidden")) { $p.prop("hidden", true).empty(); $q.find(".sln-qchip").attr("aria-expanded", "false").find("em i").attr("class", "fas fa-chevron-down"); return; }
        $q.find(".sln-qchip").attr("aria-expanded", "true").find("em i").attr("class", "fas fa-chevron-up");
        $p.prop("hidden", false).html("<div class='sln-trong'><i class='fas fa-spinner fa-spin mr-2'></i>Đang tải danh sách…</div>");
        api("quyen", { DuAnId: d.Id }).then(function (r) {
            r = r || {};
            var chu = function (t) { t = String(t || "").trim().split(/\s+/); return esc((t[t.length - 1] || "?").charAt(0).toUpperCase()); };
            var ten = function (x, nhan, tip) {
                var hoTen = x.HoTen || x.UserName || "";
                return "<span class='ql-n'" + (tip ? " title='" + esc(tip) + "'" : "") + "><i class='av' aria-hidden='true'>" + chu(hoTen) + "</i><span class='t'>" + esc(hoTen) + "</span>" + (nhan ? "<em>" + nhan + "</em>" : "") + "</span>";
            };
            var ld = (r.LanhDao || []).map(function (x) { return ten(x, x.Loai === "DUYET" ? "duyệt" : "", x.Loai === "ADMIN" ? "admin" : x.Loai === "CEO" ? "ceo" : "Vai trò có quyền Duyệt chấm công"); });
            var ql = (r.QuanLy || []).map(function (x) {
                var nhan = x.Quyen & 2 ? (x.Quyen & 4 ? "duyệt" : "") : "xem";
                var tip = [x.Quyen & 2 ? "nhập" + (x.Quyen & 4 ? ", duyệt" : "") : "chỉ xem", x.TatCaDuAn ? "mọi dự án" : "", x.Cap ? "uỷ quyền" + (x.UyQuyenTu ? " từ " + x.UyQuyenTu : "") : "", x.HetHan ? "đến " + vn(x.HetHan) : ""].filter(Boolean).join(" · ");
                if (x.HetHan) nhan = (nhan ? nhan + " · " : "") + "đến " + vn(x.HetHan).slice(0, 5);
                return ten(x, nhan, tip);
            });
            var pt = (r.PhuTrach || []).map(function (x) { return ten(x, (x.SoNguoi || 0) + " người", "Nhập cho " + (x.SoNguoi || 0) + " người lao động được giao"); });
            var nhom = function (icon, tieuDe, phu, ds, rong) {
                return "<div class='ql-nhom'><div class='ql-td'><i class='fas " + icon + "' aria-hidden='true'></i>" + tieuDe + "<small>" + phu + "</small>" + (ds.length ? "<b class='so'>" + ds.length + "</b>" : "") + "</div>" +
                    "<div class='ql-ds'>" + (ds.length ? ds.join("") : "<span class='ql-rong'>" + rong + "</span>") + "</div></div>";
            };
            var h = "<div class='ql-dau'><i class='fas fa-level-up-alt fa-rotate-90' aria-hidden='true'></i><span><small>Ai được nhập sản lượng</small><b>" + esc(d.MaDuAn || "") + "</b></span>" +
                "<button type='button' class='ql-x' data-sln='quyen' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
                nhom("fa-crown", "Lãnh đạo", "mọi dự án", ld, "Chưa có") +
                nhom("fa-user-tie", "Quản lý chấm công", "dự án này", ql, "Chưa phân công") +
                nhom("fa-users", "Tổ trưởng", "người được giao", pt, "Chưa giao") +
                "<div class='ql-cuoi'><i class='fas fa-qrcode' aria-hidden='true'></i><span>Người lao động khác tự khai qua <b>mã QR</b>, quản lý duyệt.</span></div>";
            if (r.Nguon === "CEO") h += "<div class='ql-sua'><button type='button' class='nut' data-ql='pc'><i class='fas fa-user-cog' aria-hidden='true'></i>Phân công quản lý</button>" +
                "<a class='nut' href='/VaiTro#phan-quyen-ca-nhan' target='_blank' rel='noopener'><i class='fas fa-user-shield' aria-hidden='true'></i>Quyền vai trò</a></div><div class='ql-qln' hidden></div>";
            else h += "<div class='ql-ghi'>Cần thêm / bớt người: nhờ ceo phân công.</div>";
            $p.html(h);
            $p.find("[data-ql='pc']").on("click", function () {
                var host = $p.find(".ql-qln"); host.prop("hidden", !host.prop("hidden")); $(this).toggleClass("mo", !host.prop("hidden"));
                if (host.prop("hidden") || host.data("nap")) return; host.data("nap", 1);
                if (w.SBChamNhanh && w.SBChamNhanh.quanLyNhanh) w.SBChamNhanh.quanLyNhanh(host[0], d.Id, { chiTiet: false, tenDuAn: d.MaDuAn });
                else host.html("<div class='ql-ghi'>Mở «Phân công dự án › Chấm công» để phân công.</div>");
            });
        }, function (m) { $p.html("<div class='ql-rong'>" + esc(m) + "</div>"); });
    }
    function duAnDangChon() { var id = S.$.find("#slnDuAn").val(); return (S.dsDuAn || []).filter(function (d) { return lo(d.Id) === lo(id); })[0] || null; }
    function capNhatTab() {   // tab phân công chỉ cho người có quyền dự án (không phải người chỉ được phân công người lao động)
        var d = duAnDangChon(), coPc = !!d && !d.PhamVi;
        S.$.find("[data-tab='pc']").toggle(coPc); veQuyen(); nutKh();
        if (!coPc && S.tab === "pc") chuyenTab("sl");
    }
    /* 07/12 nguyên tắc «có quyền gì chỉ hiện chức năng đó»: «So với kế hoạch» (khcp-du-tru-so-sanh) BE cần XEM màn Chi phí dự án
       (chiphiduancontroller) hoặc ngoại lệ «Dự án của tôi» đúng dự án (X-SB-DACT = w.sbDactId) → không có thì ẩn nút. Hỏi /Home/QuyenUrl một lần / phiên mở. */
    var khQ = null;   // null chưa biết · true có quyền XEM /ChiPhiDuAn · false không
    function nutKh() {
        if (!S) return;
        var da = S.$.find("#slnDuAn").val() || "", dact = !!da && !!w.sbDactId && String(w.sbDactId).toLowerCase() === da.toLowerCase();
        var $n = S.$.find("[data-sln='kh']");
        if (dact || khQ === true) { $n.removeClass("sln-anq"); return; }
        $n.addClass("sln-anq");   // chưa biết thì ẩn tới khi máy chủ trả lời (không hiện rồi lỗi khi bấm)
        if (khQ === false || nutKh.dang) return;
        nutKh.dang = true;
        $.ajax({ url: "/Home/QuyenUrl", data: { ds: "chiphiduan", ph: (/[?&]sbph=([a-z]+)/i.exec(location.search) || [])[1] || "" }, cache: false, global: false }).done(function (r) {
            if (r && r.IsSuccess) khQ = (r.Data || []).map(function (x) { return String(x).toLowerCase(); }).indexOf("chiphiduan") < 0;
        }).fail(function () { khQ = true; /* máy chủ chưa có /Home/QuyenUrl (FE cũ) → giữ như trước, BE vẫn kiểm */ })
          .always(function () { nutKh.dang = false; if (khQ !== null) nutKh(); });
    }

    function tai(boQuaHoi) {
        if (!S) return;
        if (S.tab === "pc") { taiPc(); return; }
        var da = S.$.find("#slnDuAn").val(), tu = S.$.find("#slnTu").val(), den = S.$.find("#slnDen").val() || tu;
        if (!da) { bao(false, "Chọn dự án."); return; }
        if (!tu) { bao(false, "Chọn ngày."); return; }
        var n = nSua();
        if (n && !boQuaHoi) { hoi("Tải lại lưới", "Có " + n + " ô chưa lưu — tải lại sẽ bỏ các thay đổi. Tiếp tục?", "Tải lại").then(function () { tai(true); }); return; }
        S.$.find("[data-p='sl'] .sln-than").html("<div class='sln-trong'><i class='fas fa-spinner fa-spin mr-2'></i>Đang tải…</div>").siblings(".sln-tk").prop("hidden", true);
        api("ds", { DuAnId: da, TuNgay: tu, DenNgay: den }).then(function (d) {
            S.duAn = da; S.ds = d; S.o = {}; S.chon = []; S.dang = null; S.undo = []; S.taiLuc = hdLuc(); S.trangNg = 1;   // 07/12 Đợt 3: lúc tải (kiểm xung đột khi gửi từ hàng đợi offline)
            taiLh(da, d.Nguoi);   // 07/12: chip «⚠ Thiếu CCCD · SĐT» cạnh tên → bổ sung tại chỗ (SBCcSua.lienHe)
            S.cot = (d.CongViec || []).slice();
            S.cpSet = {}; (d.ChiPhi || []).concat(S.cot).forEach(function (c) { if (laCp(c)) S.cpSet[lo(c.CongViecId)] = 1; });
            (S.cpThem || []).forEach(function (c) {   // cột chi phí khác vừa thêm (chưa có số) giữ lại khi tải lại / đổi ngày
                if (S.cot.some(function (x) { return lo(x.CongViecId) === lo(c.CongViecId); })) return;
                var vt = S.cot.length && S.cot[S.cot.length - 1].Khoan ? S.cot.length - 1 : S.cot.length; S.cot.splice(vt, 0, c);
            });
            S.gan = {}; S.ganDuAn = {}; S.coGanDuAn = false;
            (d.Gan || []).forEach(function (g) { (S.gan[lo(g.NhanSuId)] || (S.gan[lo(g.NhanSuId)] = {}))[lo(g.CongViecId)] = 1; });
            S.cot.forEach(function (c) { if (c.DaGanDuAn) { S.ganDuAn[lo(c.CongViecId)] = 1; S.coGanDuAn = true; } });
            S.giaGoc = {}; S.giaSua = {};
            (d.Gia || []).forEach(function (g) {
                var c = S.cot.filter(function (x) { return lo(x.CongViecId) === lo(g.CongViecId); })[0], m = +g.MucCong || 0, dv = +g.DonVi || 0;
                var kl = !!c && +c.LoaiChamCongId === 2 && dv > 0;
                S.giaGoc[kGia(g.NhanSuId, g.CongViecId)] = { ns: g.NhanSuId, cv: g.CongViecId, MucCong: m, DonVi: dv, Kl: kl, DonGia: kl ? Math.round(m / dv * 100) / 100 : m, NgayApDung: g.NgayApDung };
            });
            (d.O || []).forEach(function (r) {
                var x = o(r.NhanSuId, r.Ngay, r.CongViecId);
                TRUONG_K.forEach(function (f) { x.goc[f] = r[f] || 0; x.gt[f] = r[f] || 0; });
                x.ThanhTien = r.ThanhTien || 0; x.ttGoc = r.ThanhTien || 0; x.SoDong = r.SoDong || 0; x.DongId = r.DongId || null; x.SoTep = r.SoTep || 0;   // 07/12 Đợt 2: dòng bảng công + số ảnh minh chứng
                x.nd = x.ndGoc = r.NoiDung || "";
            });
            // trường mặc định: có số khối lượng (ngoài khoán) thì KL, không thì giờ
            var oThuong = (d.O || []).filter(function (r) { return !laKhoan(r.CongViecId); });
            if (!S.truongDaChon) S.truong = "AUTO";   // 07/12: mặc định tự điền đúng trường theo cách tính từng việc
            veThemCv(); ve(); tinhSau(0);
        }, function (m) { S.$.find("[data-p='sl'] .sln-than").html("<div class='sln-trong'>" + esc(m) + "</div>"); });
    }

    /* 07/12 «Ghi nhận chi phí = chấm công + chi phí khác phát sinh»: chọn khoản (danh mục Công việc › Quy đổi CHIPHI) thành cột */
    function veCpDs() {
        var co = {}; S.cot.forEach(function (c) { co[lo(c.CongViecId)] = 1; });
        var ds = (S.ds && S.ds.ChiPhi || []).filter(function (c) { return !co[lo(c.CongViecId)]; });
        S.$.find(".sln-cpthem").prop("hidden", !(S.chiPhi && S.ds && !chiXem() && !laGia() && (S.ds.ChiPhi || []).length));
        var $p = S.$.find(".sln-cpds"); if ($p.prop("hidden")) return;
        $p.html("<div class='cp-dau'><span><small>Thêm cột chi phí khác</small><b>Chọn khoản — nhập theo người × ngày</b></span>" +
            "<button type='button' class='ql-x' data-sln='cpthem' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            (ds.length ? "<div class='cp-ds'>" + ds.map(function (c) {
                return "<button type='button' class='cp-n' data-cpthem='" + c.CongViecId + "' title='" + esc((c.Ma ? c.Ma + " — " : "") + c.TenGoi + (cpTien(c) ? " · nhập số tiền" : " · " + c.DinhMuc)) + "'><i class='fas fa-plus' aria-hidden='true'></i>" + esc(c.TenGoi) + (cpTien(c) ? "" : "<em>" + esc(c.DinhMuc) + "</em>") + "</button>";
            }).join("") + "</div>" : "<div class='cp-rong'>Đã thêm hết các khoản. Thêm khoản mới ở danh mục Công việc › Quy đổi chi phí (cách «Khoản chi phí»).</div>") +
            "<div class='cp-ghi'>Không cần phân công · khoản tính bằng đồng: số nhập = số tiền · ra chi phí dự án ngay khi Lưu.</div>");
    }
    function moCpDs(mo) {
        var $p = S.$.find(".sln-cpds"); mo = mo == null ? $p.prop("hidden") : mo;
        $p.prop("hidden", !mo); S.$.find(".sln-cpthem").attr("aria-expanded", mo ? "true" : "false").toggleClass("mo", mo);
        if (mo) veCpDs(); else $p.empty();
    }
    function themCp(id) {
        var c = (S.ds.ChiPhi || []).filter(function (x) { return lo(x.CongViecId) === lo(id); })[0]; if (!c) return;
        var cot = $.extend({}, c, { SoDong: 0 });
        var vt = S.cot.length && S.cot[S.cot.length - 1].Khoan ? S.cot.length - 1 : S.cot.length;
        S.cot.splice(vt, 0, cot); S.cpThem.push(cot); S.cpSet[lo(id)] = 1;
        ve(); veCpDs(); bao(true, "Đã thêm cột «" + c.TenGoi + "» — nhập " + (cpTien(c) ? "số tiền" : c.DinhMuc) + " vào ô người × ngày");
    }
    function veThemCv() {
        veCpDs();
        var co = {}; S.cot.forEach(function (c) { co[lo(c.CongViecId)] = 1; });
        S.$.find("#slnThemCv").html("<option value=''>+ Thêm việc phát sinh…</option>" + (S.ds.DanhMuc || []).filter(function (c) { return !co[lo(c.CongViecId)]; })
            .map(function (c) { return "<option value='" + c.CongViecId + "'>" + esc((c.Ma ? c.Ma + " — " : "") + c.TenGoi) + "</option>"; }).join(""));
    }

    /* ---------------- vẽ lưới ---------------- */
    function ve() {
        var than = S.$.find("[data-p='sl'] .sln-than");
        S.$.find(".sln-gat button").each(function () { $(this).toggleClass("on", this.getAttribute("data-truong") === S.truong); });
        S.$.find("#slnTruongRieng").val(S.truong === "OT_KLuong" ? "OT_KLuong" : "");
        var nguoi = S.ds.Nguoi || [];
        if (!nguoi.length) {
            S.$.find(".sln-trangbar").remove();
            than.html("<div class='sln-trong'>" + (S.ds.PhamVi ? "Bạn chưa được giao người lao động nào trong khoảng ngày này." : "Dự án chưa có người lao động trong khoảng ngày này.<br>Thêm người ở Nhân sự dự án / Phân công dự án.") + "</div>");
            capNhatChan(); return;
        }
        if (!S.cot.length) { than.html("<div class='sln-trong'>Dự án chưa có công việc được phân công.<br>Chọn «+ Thêm việc phát sinh…» ở thanh trên để bắt đầu.</div>"); capNhatChan(); return; }
        S.$.find("[data-sln='hm']").toggleClass("chinh", !!S.hm).attr("aria-pressed", S.hm ? "true" : "false");
        S.$.find(".sln-thanh").toggleClass("hm", !!S.hm && !laGia());   // công cụ lưới (điền / xoá vùng chọn, chép ngày trước) không dùng ở chế độ hạng mục
        if (S.hm && !laGia()) { S.$.find(".sln-trangbar").remove(); veHm(than, nguoi, ngayTrongKhoang()); return; }
        S.$.find("[data-p='sl'] .sln-than").removeClass("hm");
        var ngays = ngayTrongKhoang(), nhieu = ngays.length > 1, sx = chiXem();
        /* 12/12/2026 (chủ dự án «dự án rất nhiều người — trình bày giúp thao tác nhanh nhất», Đợt A): dự án đông (người × ngày > NGUONG_DONG dòng) → tìm người + chia
           trang theo người (CO_TRANG người / trang) thay vì vẽ hết (1.200 người × 7 ngày ≈ 59.000 ô làm trình duyệt đứng ~1 phút). Số đã sửa ở trang khác vẫn giữ
           trong S.o và được Lưu cùng; tổng tạm tính dưới chân vẫn tính cả khoảng. Vùng chọn / điền / dán theo trang đang xem. */
        var tongNg = nguoi.length, timN = (S.timNg || "").trim(), bdN = function (x) { return (w.sbBoDau ? sbBoDau(String(x || "")) : String(x || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D")).toLowerCase(); };
        if (timN) { var q = bdN(timN); nguoi = nguoi.filter(function (p) { return bdN((p.HoTen || "") + " " + (p.MaNhanSu || "") + " " + (p.VaiTro || "")).indexOf(q) >= 0; }); }
        var chiaTrang = tongNg * ngays.length > NGUONG_DONG, soTrangN = 1, soKhop = nguoi.length;
        if (chiaTrang) {
            soTrangN = Math.max(1, Math.ceil(nguoi.length / CO_TRANG)); S.trangNg = Math.min(Math.max(1, S.trangNg || 1), soTrangN);
            nguoi = nguoi.slice((S.trangNg - 1) * CO_TRANG, S.trangNg * CO_TRANG);
        }
        var $bar = S.$.find("[data-p='sl'] .sln-trangbar");
        if (chiaTrang || timN) {
            if (!$bar.length) $bar = $("<div class='sln-trangbar'></div>").insertBefore(than);
            var dangGo = document.activeElement && document.activeElement.id === "slnTimNg", vt = dangGo ? document.activeElement.selectionStart : null;
            $bar.html("<input type='search' id='slnTimNg' autocomplete='off' placeholder='Tìm người: tên / mã… (không dấu)' aria-label='Tìm người lao động' value='" + esc(timN) + "'>" +
                "<span class='tt'>" + (timN ? "Tìm thấy <b>" + so(soKhop, 0) + "</b> / " + so(tongNg, 0) + " người" : "<b>" + so(tongNg, 0) + "</b> người") +
                (chiaTrang ? " · " + CO_TRANG + " người / trang" : "") + "</span>" +
                (chiaTrang && soTrangN > 1 ? "<span class='pg'><button type='button' data-slnpg='" + (S.trangNg - 1) + "'" + (S.trangNg <= 1 ? " disabled" : "") + " aria-label='Trang trước'>‹</button><b>" + S.trangNg + " / " + soTrangN + "</b><button type='button' data-slnpg='" + (S.trangNg + 1) + "'" + (S.trangNg >= soTrangN ? " disabled" : "") + " aria-label='Trang sau'>›</button></span>" : ""));
            $bar.prop("hidden", false);
            if (dangGo) { var ip = $bar.find("#slnTimNg")[0]; ip.focus(); try { ip.setSelectionRange(vt, vt); } catch (e) { } }
        } else $bar.remove();
        if (!nguoi.length) { than.html("<div class='sln-trong'>Không có người lao động khớp «" + esc(timN) + "».</div>"); S.hang = []; S.td = []; capNhatChan(); return; }
        var tru = { t: laGia() ? "Đơn giá riêng từng người (₫) — áp dụng từ " + vn(S.ds.TuNgay) : tenTruong() };
        var h = ["<table class='sln-bang'><thead><tr><th class='ng'>Người lao động <span class='font-weight-normal text-muted'>· " + esc(tru.t) + "</span></th>"];
        S.cot.forEach(function (c, ci) {
            if (c.Khoan) {
                h.push("<th data-cot='" + ci + "' title='Việc chung chung không có trong danh mục công việc: ghi một cục SỐ TIỀN khoán + nội dung (bấm đúp vào ô để sửa nội dung) — bấm để chọn cả cột'>" +
                    "<span class='ma'>Khoán chung</span><span class='ten'>số tiền (₫)</span><span class='loai khoan'>một cục</span></th>");
                return;
            }
            if (laCp(c)) {
                h.push("<th class='cp' data-cot='" + ci + "' title='Chi phí khác: " + esc(c.TenGoi || "") + " — " + (cpTien(c) ? "nhập SỐ TIỀN (₫)" : "nhập số " + esc(c.DinhMuc) + (c.MucCong ? " × " + so(c.MucCong, 0) + " ₫" : "")) + " cho từng người / ngày; không cần phân công — bấm để chọn cả cột'>" +
                    "<span class='ma'>" + esc(c.TenGoi || c.Ma || "") + (c.SoDong ? "" : " <button type='button' class='bo' data-bocot='" + ci + "' title='Bỏ cột này'>✕</button>") + "</span>" +
                    "<span class='ten'>" + (cpTien(c) ? "số tiền (₫)" : esc(c.DinhMuc) + (c.MucCong ? " × " + so(c.MucCong, 0) : "")) + "</span><span class='loai cp'>chi phí khác</span></th>");
                return;
            }
            var dvt = c.DinhMuc ? " · " + esc(c.DinhMuc) : "";
            // LoaiChamCongId 2 = tiền theo khối lượng, khác = theo giờ — nhập sai trường thì tạm tính ra 0
            var theoKl = !theoGio(c), f0 = tr(ci), lechTruong = !laGia() && ((theoKl && /TGian$/.test(f0)) || (!theoKl && /KLuong$/.test(f0)));
            var loai = "<span class='loai" + (lechTruong ? " lech" : "") + "' title='" + (theoKl ? "Thành tiền tính theo KHỐI LƯỢNG" : "Thành tiền tính theo GIỜ") + (lechTruong ? " — trường đang nhập không làm ra tiền cho việc này" : "") + "'>" + (laGia() ? (theoKl ? "₫/" + esc(c.DinhMuc || "ĐVT") : "₫/công") : /^AUTO/.test(S.truong) ? (theoKl ? (S.truong === "AUTO_OT" ? "OT " : "") + "khối lượng" : (S.truong === "AUTO_OT" ? "OT giờ" : "số giờ")) : (theoKl ? "theo KL" : "theo giờ")) + "</span>";
            h.push("<th data-cot='" + ci + "' title='" + esc((c.Ma ? c.Ma + " — " : "") + c.TenGoi) + (c.MucCong ? " · mức công " + so(c.MucCong, 0) + " ₫" : "") + (c.DaGanDuAn ? "" : " · việc PHÁT SINH (chưa phân công trong dự án)") + " — bấm để chọn cả cột'>" +
                "<span class='ma'>" + esc(c.Ma || "") + (c.SoDong ? "" : " <button type='button' class='bo' data-bocot='" + ci + "' title='Bỏ cột này'>✕</button>") + "</span><span class='ten'>" + esc(c.TenGoi || "") + dvt + "</span>" + loai + "</th>");
        });
        h.push("<th class='tt'>Tạm tính</th></tr></thead><tbody>");
        S.hang = [];   // [{ns, ngay, khoa}] theo thứ tự dòng
        ngays.forEach(function (ng) {
            var kh = khoaNgay(ng);
            if (nhieu) h.push("<tr class='ngay'><td colspan='" + (S.cot.length + 2) + "'>" + thu(ng) + (kh ? "<span class='khoa'><i class='fas fa-lock mr-1'></i>" + kh + "</span>" : "") + "</td></tr>");
            nguoi.forEach(function (p) {
                var ngoai = ngoaiPhuTrach(p.NhanSuId, ng), khDong = kh || (ngoai ? "Ngoài thời gian bạn phụ trách" : "");
                var ri = S.hang.length; S.hang.push({ ns: p.NhanSuId, ngay: ng, khoa: khDong || sx });
                h.push("<tr data-hang='" + ri + "'><td class='ng' data-dong='" + ri + "' title='Bấm để chọn cả dòng'>" + qrNg(p.NhanSuId) + "<span class='t'>" + esc(p.HoTen) + "</span><span class='p'>" +
                    esc([p.MaNhanSu, p.VaiTro].filter(Boolean).join(" · ")) + (p.CoTrongDuAn ? "" : " <span class='ngoai'>· không còn trong nhân lực</span>") +
                    ((!nhieu && kh) || ngoai ? " <span class='ngoai'>· " + (ngoai ? "ngoài thời gian phụ trách" : kh) + "</span>" : "") + "</span></td>");
                S.cot.forEach(function (c, ci) {
                    if (laGia()) { h.push(oGiaHtml(p, c, ci, ri)); return; }
                    var f = tr(ci), x = S.o[key(p.NhanSuId, ng, c.CongViecId)], v = x ? x.gt[f] : null;
                    var ps = !c.Khoan && laPS(p.NhanSuId, c.CongViecId);
                    // 06/12: việc chưa phân công cho người này → không cho chấm (ô đã có số cũ vẫn mở để xoá / giảm về 0)
                    var khoaO = !!(khDong || sx || (x && x.SoDong > 1) || (ps && !(x && x.SoDong)));
                    var khac = !c.Khoan && x && TRUONG_K.some(function (g) { return g !== f && x.gt[g]; });
                    var tip = c.Khoan ? (x && x.nd ? "Nội dung: " + x.nd : "Khoán chung — bấm đúp để nhập nội dung") :
                        (x ? TRUONG.map(function (t) { return t.n + ": " + so(x.gt[t.k] || 0); }).join(" · ") : "") + (ps ? (x ? " · " : "") + "Chưa phân công việc này cho người này — không chấm được; phân công trước ở Phân bổ nhanh / Người lao động" : "");
                    if (x && x.SoDong > 1) tip += " — có " + x.SoDong + " dòng, sửa ở lưới chi tiết";
                    if (khoaO && !ps) { var lyDo = khDong || (sx ? "Bạn chỉ có quyền xem dự án này" : "Ô có nhiều dòng — sửa ở lưới chi tiết"); tip = "🔒 Không nhập được: " + lyDo + (tip ? " · " + tip : ""); }
                    var loi = x ? loiO(x) : "", canh = x ? canhO(x) : ""; if (loi || canh) tip = "⚠ " + (loi || canh) + (tip ? " · " + tip : "");
                    var ndTag = c.Khoan && v ? "<span class='nd" + (x && x.nd ? "" : " thieu") + "'><i class='fas fa-comment-alt' aria-hidden='true'></i></span>" : "";
                    h.push("<td class='o" + (laCp(c) ? " cp" : "") + (khac ? " co-phu" : "") + (khoaO ? " kho" : "") + (x && doiO(x, f) ? " sua" : "") + (loi ? " loi" : "") + (canh ? " canh" : "") + "' data-r='" + ri + "' data-c='" + ci + "'" + (tip ? " title='" + esc(tip) + "'" : "") + ">" +
                        (khac ? phuHtml(x, f, c) : "") + (loi ? "<span class='loi-chu'>" + loiNgan(x) + "</span>" : canh ? "<span class='loi-chu canh-chu'>" + canhNgan(x) + "</span>" : "") + ndTag + (ps && x && x.SoDong ? "<span class='ps' title='Số cũ của việc chưa phân công — chỉ xoá / giảm được'>!</span>" : "") +
                        "<input type='text' inputmode='decimal' enterkeyhint='next' autocomplete='off' value='" + (v ? so(v) : "") + "'" + (khoaO ? " readonly tabindex='-1' aria-disabled='true'" : "") + " aria-label='" + esc(p.HoTen + " · " + (c.Khoan ? "Khoán chung" : (c.Ma || c.TenGoi)) + " · " + thu(ng)) + "'></td>");
                });
                h.push("<td class='tt' data-tt='" + ri + "'></td></tr>");
            });
        });
        h.push("</tbody><tfoot><tr><td class='ng'>" + (chiaTrang || timN ? "Cộng (trang / kết quả tìm đang xem)" : "Cộng") + "</td>");
        S.cot.forEach(function (c, ci) { h.push("<td data-cong='" + ci + "'></td>"); });
        h.push("<td class='tt' id='slnCongTt'></td></tr></tfoot></table>");
        than.html(h.join(""));
        // 07/12: khung thống kê NGOÀI vùng cuộn của lưới (cuộn ngang lưới trên điện thoại không kéo theo thống kê); giữ trạng thái mở/đóng
        var $tk = than.siblings(".sln-tk");
        if (!$tk.length) $tk = $("<details class='sln-tk' open><summary><i class='fas fa-chart-bar' aria-hidden='true'></i>Thống kê nhanh khoảng đang xem <small>(theo mẫu Tổng hợp sổ SHSL — cập nhật ngay khi nhập)</small></summary><div class='sln-tk-than'></div></details>").insertAfter(than);
        $tk.prop("hidden", false);
        S.td = []; than.find("td.o").each(function () { var r = +this.getAttribute("data-r"); (S.td[r] || (S.td[r] = []))[+this.getAttribute("data-c")] = this; });
        S.chon = []; S.dang = null;
        veTong(); veLh();
    }

    /* =============================== 07/12/2026 ĐỢT 2: «THEO HẠNG MỤC» (điện thoại) ===============================
       Người quản lý chấm công đứng tại hiện trường: chọn MỘT công việc + MỘT ngày → danh sách người làm việc đó,
       mỗi người một số lớn + nút −1 / +1 / +5 / +10 (≥48px), chạm số để gõ; «Chia» tổng của tổ cho mọi người chưa khoá theo cách chia của công việc (danh mục Công việc › Quy đổi)
       (làm tròn 2 số lẻ, phần dư dồn người cuối). Ghi vào CÙNG ô của lưới (S.o) → Lưu / Bỏ thay đổi / Ctrl+Z / tạm tính như lưới.
       📷 từng dòng: ảnh minh chứng đóng dấu giờ máy chủ + GPS + dự án / người / việc → gắn vào dòng bảng công (KT_DINHKEM 'CCCV',
       xem ở 📎 Bảng công). Ô chưa lưu thì phải Lưu trước (ảnh gắn theo dòng đã có). Quyền + phạm vi phụ trách kiểm ở SP. */
    function hmCot() { return S.cot.map(function (c, ci) { return { c: c, ci: ci }; }).filter(function (q) { return !q.c.Khoan && !laCp(q.c); }); }
    function hmCi() { var a = hmCot(), q = a.filter(function (x) { return lo(x.c.CongViecId) === S.hmCv; })[0] || a[0]; return q ? q.ci : -1; }
    function hmDv(ci) { var c = S.cot[ci], f = tr(ci); return /TGian$/.test(f) ? "giờ" : (c.DinhMuc || "khối lượng"); }
    function hmLyDo(ri, ci) {
        var hg = S.hang[ri], x = oDl(ri, ci), c = S.cot[ci];
        if (!hg) return "";
        if (hg.khoa) return typeof hg.khoa === "string" ? hg.khoa : "Bạn chỉ có quyền xem dự án này";
        if (x && x.SoDong > 1) return "Ô có " + x.SoDong + " dòng — sửa ở lưới chi tiết";
        if (c && laPS(hg.ns, c.CongViecId) && !(x && x.SoDong)) return "Chưa phân công việc này cho người này";
        return "";
    }
    function hmBuoc() { if (S.hmBuoc == null) { var v = +((w.localStorage && localStorage.getItem("sln.hmBuoc")) || 1); S.hmBuoc = [1, 0.5, 0.1].indexOf(v) >= 0 ? v : 1; } return S.hmBuoc; }
    function veHm(than, nguoi, ngays) {
        var sx = chiXem();
        S.hang = [];
        ngays.forEach(function (ng) {
            var kh = khoaNgay(ng);
            nguoi.forEach(function (p) { var ngoai = ngoaiPhuTrach(p.NhanSuId, ng); S.hang.push({ ns: p.NhanSuId, ngay: ng, khoa: kh || (ngoai ? "Ngoài thời gian bạn phụ trách" : "") || sx }); });
        });
        S.td = []; S.chon = []; S.dang = null;
        than.addClass("hm");
        var cots = hmCot();
        if (!cots.length) { than.html("<div class='sln-trong'>Chưa có công việc nào để nhập theo hạng mục.<br>Bấm «Theo hạng mục» lần nữa để về lưới.</div>"); veTong(); return; }
        var ci = hmCi(), c = S.cot[ci]; S.hmCv = lo(c.CongViecId);
        if (ngays.indexOf(S.hmNg) < 0) S.hmNg = ngays.indexOf(homNay()) >= 0 ? homNay() : ngays[ngays.length - 1];
        var kh = khoaNgay(S.hmNg), dv = hmDv(ci);
        var h = ["<div class='sln-hm'><div class='hm-chon'><div class='hm-chip' role='tablist' aria-label='Công việc (hạng mục)'>"];
        cots.forEach(function (q) {
            h.push("<button type='button' role='tab' data-hmcv='" + q.ci + "' aria-selected='" + (q.ci === ci) + "'" + (q.ci === ci ? " class='on'" : "") + " title='" + esc((q.c.Ma ? q.c.Ma + " — " : "") + (q.c.TenGoi || "")) + "'>" +
                "<b>" + esc(q.c.Ma || q.c.TenGoi || "") + "</b>" + (q.c.Ma ? "<small>" + esc(q.c.TenGoi || "") + "</small>" : "") + "</button>");
        });
        h.push("</div>");
        if (ngays.length > 1) h.push("<div class='hm-chip ngay' role='tablist' aria-label='Ngày'>" + ngays.map(function (ng) {
            return "<button type='button' role='tab' data-hmng='" + ng + "' aria-selected='" + (ng === S.hmNg) + "'" + (ng === S.hmNg ? " class='on'" : "") + ">" + thu(ng) + (khoaNgay(ng) ? " <i class='fas fa-lock' aria-hidden='true'></i>" : "") + "</button>";
        }).join("") + "</div>");
        h.push("</div><div class='hm-dau'><div class='hm-ten'><b>" + esc((c.Ma ? c.Ma + " — " : "") + (c.TenGoi || "")) + "</b><small>" + thu(S.hmNg) + " · nhập " + esc(tenTruong().replace(/ \(tự theo cách tính\)/, "")) + " (" + esc(dv) + ")" +
            (kh ? " · <span class='khoa'><i class='fas fa-lock' aria-hidden='true'></i> " + esc(kh) + "</span>" : "") + "</small></div>" +
            "<div class='hm-tong'><span>Tổng</span><b id='slnHmTong'>0</b></div>" +
            (sx ? "" : "<button type='button' class='nut' data-sln='hmchia' title='Chia một tổng (vd khối lượng cả tổ làm được) cho mọi người chưa khoá — theo cách chia của công việc ở danh mục Công việc › Quy đổi (giờ công / khối lượng / ngày), hoặc chia đều'><i class='fas fa-divide' aria-hidden='true'></i>Chia</button>" +
                "<button type='button' class='nut' data-sln='hmkhoan' title='Khoán trong ngày: một số tiền cho cả tổ — không cần chia (ghi cho người nhận khoán) hoặc chia theo nguyên tắc / chia đều; ghi vào cột Khoán chung'><i class='fas fa-hand-holding-usd' aria-hidden='true'></i>Khoán ngày</button>") + "</div><ul class='hm-ds'>");
        var co = 0;
        S.hang.forEach(function (hg, ri) {
            if (hg.ngay !== S.hmNg) return; co++;
            var p = nguoi.filter(function (n) { return lo(n.NhanSuId) === lo(hg.ns); })[0] || {}, ly = hmLyDo(ri, ci);
            h.push("<li data-hmr='" + ri + "' class='" + (ly ? "kho" : "") + "'><div class='hm-ng'>" + qrNg(hg.ns) + "<span class='t'>" + esc(p.HoTen || "") + "</span><span class='p'>" +
                esc([p.MaNhanSu, p.VaiTro].filter(Boolean).join(" · ")) + (ly ? " <span class='ngoai'><i class='fas fa-lock' aria-hidden='true'></i> " + esc(ly) + "</span>" : "") + "</span><span class='hm-tt' data-hmtt='" + ri + "'></span></div>" +
                "<div class='hm-so'></div><div class='hm-gia'></div></li>");
        });
        h.push("</ul>" + (co ? "" : "<div class='sln-trong'>Không có người lao động trong ngày này.</div>") +
            "<div class='hm-ghi'>Số nhập vào cùng ô của lưới · <b>Lưu</b> ở chân màn · 📷 = ảnh minh chứng đóng dấu giờ máy chủ + GPS, gắn vào dòng bảng công (xem ở 📎 Bảng công) — ô phải được lưu trước.</div></div>");
        than.html(h.join(""));
        than.find("li[data-hmr]").each(function () { veHmDong(+this.getAttribute("data-hmr")); });
        veTong();
    }
    function veHmDong(ri) {
        var ci = hmCi(), li = S.$.find("li[data-hmr='" + ri + "']"); if (!li.length || ci < 0) return;
        var x = oDl(ri, ci), f = tr(ci), v = x ? x.gt[f] || 0 : 0, ly = hmLyDo(ri, ci), sx = chiXem();
        // 07/12 (chủ dự án «bỏ các nút −/+, cho gõ thẳng»): mỗi người một ô số gõ trực tiếp (số lẻ dùng dấu phẩy) + đơn vị + 📷
        var anh = sx ? "" : "<button type='button' class='hm-anh" + (x && x.SoTep ? " co" : "") + "' data-hmanh title='" + (x && x.DongId ? "Chụp ảnh minh chứng (đóng dấu giờ máy chủ + GPS) gắn vào dòng bảng công" + (x.SoTep ? " — đã có " + x.SoTep + " tệp" : "") : "Ô chưa lưu — Lưu sản lượng trước rồi chụp ảnh minh chứng") + "' aria-label='Chụp ảnh minh chứng'>" +
            "<i class='fas fa-camera' aria-hidden='true'></i>" + (x && x.SoTep ? "<span class='dem'>" + x.SoTep + "</span>" : "") + "</button>";
        li.find(".hm-so").html("<input type='text' class='hm-gt" + (x && doiO(x, f) ? " sua" : "") + "' data-hmnhap inputmode='decimal' enterkeyhint='next' autocomplete='off' placeholder='0' value='" + (v ? so(v) : "") + "'" + (ly ? " disabled" : "") + " aria-label='" + esc(hmDv(ci)) + " — gõ trực tiếp (số lẻ dùng dấu phẩy)' title='Gõ trực tiếp, Enter / chạm ra ngoài để ghi'>" + "<span class='hm-dv'>" + esc(hmDv(ci)) + "</span>" + anh);
        // 07/12 (chủ dự án «khi nhập, có thể cho sửa đơn giá theo ý mỗi cá nhân»): đơn giá riêng người × việc ngay dưới ô số —
        // cùng cơ chế chế độ «Giá» của lưới (S.giaSua → Lưu: lệnh 'gia', áp dụng từ «Từ ngày», có lịch sử + phục hồi ở Phân bổ nhanh)
        var hg = S.hang[ri], c = S.cot[ci], g = hg && c && !c.Khoan ? giaGoc(hg.ns, c.CongViecId) : null, $g = li.find(".hm-gia"), suaG = false;
        if (!g) $g.empty().hide();
        else {
            var khG = giaKhoa(hg.ns, c), vg = giaHien(hg.ns, c.CongViecId); suaG = S.giaSua[kGia(hg.ns, c.CongViecId)] != null;
            var dvG = g.Kl ? (c.DinhMuc || "đơn vị") : "công";
            $g.show().html("<label><span>Đơn giá</span><input type='text' class='hm-dg" + (suaG ? " sua" : "") + "' data-hmgia inputmode='decimal' autocomplete='off' value='" + (vg != null ? so(vg) : "") + "'" +
                (khG ? " readonly tabindex='-1' aria-disabled='true'" : "") + " aria-label='Đơn giá riêng của người này (₫/" + esc(dvG) + ")' title='" +
                esc(khG ? (chiXem() ? "🔒 Bạn chỉ có quyền xem dự án này" : "🔒 Người được phân công chấm không đổi được đơn giá") :
                    "Đơn giá riêng của người này cho việc này — sửa rồi Lưu: áp dụng từ " + vn(S.ds.TuNgay) + " (ô đã chấm từ ngày đó tính lại, tháng đã chốt giữ giá cũ)") + "'>" +
                "<span class='dv'>₫/" + esc(dvG) + "</span></label><span class='hm-tv' data-hmtv='" + ri + "' title='Thành tiền việc này trong ngày (tạm tính theo số + đơn giá đang nhập, cùng công thức bảng công)'></span>" + (suaG ? "<small>giá cũ " + so(g.DonGia) + " · <button type='button' class='lk' data-hmgiagoc>về giá cũ</button></small>" : ""));
        }
        li.toggleClass("sua", !!(x && doiO(x, f)) || suaG).toggleClass("loi", !!(x && loiO(x))).toggleClass("canh", !!(x && canhO(x)));
        li.find(".hm-canh").remove(); if (x && canhO(x)) li.find(".hm-so").before("<div class='hm-canh'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> " + esc(canhO(x)) + "</div>");
    }
    function hmDatGia(ri, v) {   // v = null → về giá gốc
        var ci = hmCi(), hg = S.hang[ri], c = S.cot[ci]; if (!hg || !c || c.Khoan || giaKhoa(hg.ns, c)) return;
        var kg = kGia(hg.ns, c.CongViecId), g = S.giaGoc[kg]; if (!g) return;
        var moi = v == null ? g.DonGia : Math.max(0, Math.round(v * 100) / 100); if (moi === giaHien(hg.ns, c.CongViecId)) { veHmDong(ri); return; }
        batDauLo(); S.undoLo.push({ g: kg, v: S.giaSua[kg] });
        if (moi === g.DonGia) delete S.giaSua[kg]; else S.giaSua[kg] = moi;
        xongLo();
        S.hang.forEach(function (h2, r2) { if (lo(h2.ns) === lo(hg.ns)) veHmDong(r2); });   // một đơn giá cho mọi ngày của người đó
        veHmTong(); veTong();
    }
    function veHmTong() {
        var ci = hmCi(); if (ci < 0) return;
        var f = tr(ci), t = 0;
        S.hang.forEach(function (hg, ri) {
            if (hg.ngay !== S.hmNg) return;
            var x = S.o[key(hg.ns, hg.ngay, S.cot[ci].CongViecId)]; if (x) t += x.gt[f] || 0;
            var tt = 0, nv = 0; S.cot.forEach(function (c) { var y = S.o[key(hg.ns, hg.ngay, c.CongViecId)]; if (y && (y.ThanhTien || 0)) { tt += y.ThanhTien; nv++; } });
            // 07/12 (chủ dự án «kết quả không tự tính được?»): góc phải = cả ngày (mọi việc), dưới ô = thành tiền RIÊNG việc đang nhập
            S.$.find("[data-hmtt='" + ri + "']").html(tt ? (nv > 1 || (x ? !(x.ThanhTien || 0) : true) ? "<small>Cả ngày</small> " : "") + tien(tt) : "").attr("title", tt ? "Thành tiền cả ngày của người này (mọi việc" + (nv > 1 ? ", " + nv + " việc" : "") + ")" : null);
            var dang = !!(x && x._tinh);
            S.$.find("[data-hmtv='" + ri + "']").html(dang ? "<i class='fas fa-spinner fa-spin' aria-hidden='true'></i> đang tính" : x && coSo(x) ? "= <b>" + tien(x.ThanhTien || 0) + "</b>" : "");
        });
        S.$.find("#slnHmTong").text(so(t) + " " + hmDv(ci));
    }
    function hmDat(ri, v) {
        var ci = hmCi(), ly = hmLyDo(ri, ci); if (ly) { bao(false, ly); veHmDong(ri); return; }   // ô khoá: trả lại số cũ trên màn
        if (v == null || isNaN(v)) return;
        batDauLo(); datGt(ri, ci, Math.max(0, Math.round(v * 100) / 100), true); xongLo(); veHmDong(ri);
    }
    /* 07/12 (chủ dự án «duyệt theo nguyên tắc đang có trên hệ thống (CongViecController)»): chia tổng của tổ theo CÁCH CHIA của công việc
       ở danh mục Công việc › Quy đổi (DM_CONGVIEC_QUYDOI.ChiaTheo — cùng nguyên tắc sp_CL_QuyDoi_KhoanDuAn, thiếu = GIO):
       GIO = theo giờ công người đó trong ngày · SANLUONG = theo khối lượng người đó trong ngày · NGAY = mỗi người có mặt một phần (chia đều).
       Giờ / khối lượng lấy ở các ô KHÁC của cùng người cùng ngày (không lấy chính ô đang chia); không ai có số → chia đều. */
    var CHIA_TEN = { GIO: "theo giờ công trong ngày", SANLUONG: "theo khối lượng trong ngày", NGAY: "đều theo ngày có mặt" };
    function hmChiaTheo(cv) {
        S.chiaTheo = S.chiaTheo || {};
        var k = lo(cv); if (S.chiaTheo[k]) return $.Deferred().resolve(S.chiaTheo[k]).promise();
        return $.ajax({ url: "/CongViec/QuyDoiApi/doc", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ CongViecId: cv }), dataType: "json", global: false })
            .then(function (r) { var q = r && r.IsSuccess && r.Data && r.Data.QuyDoi; return (S.chiaTheo[k] = { ma: String((q && q.ChiaTheo) || "GIO").toUpperCase(), coDn: !!q }); },
                  function () { return (S.chiaTheo[k] = { ma: "GIO", coDn: false }); });
    }
    function hmTrongSo(ri, ci, ma) {   // trọng số của một người theo cách chia (các ô khác cùng người cùng ngày)
        if (ma === "NGAY") return 1;
        var hg = S.hang[ri], f = tr(ci), t = 0, gio = ma !== "SANLUONG";
        S.cot.forEach(function (c, cj) {
            if (cj === ci || c.Khoan || laCp(c)) return;
            var y = S.o[key(hg.ns, hg.ngay, c.CongViecId)]; if (!y) return;
            t += gio ? (y.gt.TGian || 0) + (y.gt.OT_TGian || 0) : (y.gt.KLuong || 0) + (y.gt.OT_KLuong || 0);
        });
        if (gio && !/TGian$/.test(f)) { var x = S.o[key(hg.ns, hg.ngay, S.cot[ci].CongViecId)]; if (x) t += (x.gt.TGian || 0) + (x.gt.OT_TGian || 0); }   // chia khối lượng: giờ của chính việc này cũng là căn cứ
        return t;
    }
    function hmPhan(tong, ds, ts) {   // phần từng người (2 số lẻ), phần dư dồn người trọng số lớn nhất
        var tt = ts.reduce(function (a, b) { return a + b; }, 0), deu = !(tt > 0);
        var ph = ds.map(function (ri, i) { return Math.floor((deu ? tong / ds.length : tong * ts[i] / tt) * 100) / 100; });
        var du = Math.round((tong - ph.reduce(function (a, b) { return a + b; }, 0)) * 100) / 100, lon = 0;
        ts.forEach(function (v, i) { if (deu ? i === ds.length - 1 : v > ts[lon]) lon = i; }); if (deu) lon = ds.length - 1;
        ph[lon] = Math.round((ph[lon] + du) * 100) / 100;
        return { ph: ph, deu: deu };
    }
    function hmChia() {
        var ci = hmCi(), f = tr(ci), ds = [];
        S.hang.forEach(function (hg, ri) { if (hg.ngay === S.hmNg && !hmLyDo(ri, ci)) ds.push(ri); });
        if (!ds.length) { bao(false, "Không có người nào nhập được trong ngày này."); return; }
        var c = S.cot[ci], dv = hmDv(ci), daCo = ds.filter(function (ri) { var x = oDl(ri, ci); return x && x.gt[f]; }).length;
        hmChiaTheo(c.CongViecId).then(function (ct) {
            var ma = CHIA_TEN[ct.ma] ? ct.ma : "GIO", ts = ds.map(function (ri) { return hmTrongSo(ri, ci, ma); }), coTs = ts.some(function (v) { return v > 0; });
            var tenNg = function (ri) { var p = (S.ds.Nguoi || []).filter(function (n) { return lo(n.NhanSuId) === lo(S.hang[ri].ns); })[0] || {}; return p.HoTen || ""; };
            var xem = function ($n) {
                var tong = docSo($n.find("#slnHmChia").val()), deuTay = $n.find(".hm-kieu [aria-pressed=true]").attr("data-kieu") === "deu";
                if (tong == null || isNaN(tong) || tong <= 0) { $n.find(".hm-xem").html(""); return; }
                var r = hmPhan(tong, ds, deuTay ? ds.map(function () { return 1; }) : ts);
                $n.find(".hm-xem").html("<ul style='list-style:none;padding:0;margin:8px 0 0;max-height:34vh;overflow:auto'>" + ds.map(function (ri, i) {
                    return "<li style='display:flex;justify-content:space-between;gap:10px;padding:4px 0;border-bottom:1px dashed var(--border-color)'><span>" + esc(tenNg(ri)) +
                        (!deuTay && ma !== "NGAY" && coTs ? " <small class='text-muted'>(" + so(ts[i]) + (ma === "SANLUONG" ? " KL" : " giờ") + ")</small>" : "") + "</span><b>" + so(r.ph[i]) + "</b></li>";
                }).join("") + "</ul>");
            };
            var nguyenTac = "Nguyên tắc của công việc (danh mục Công việc › Quy đổi" + (ct.coDn ? "" : " — chưa định nghĩa, mặc định") + "): chia <b>" + CHIA_TEN[ma] + "</b>" +
                (ma !== "NGAY" && !coTs ? " — chưa ai có " + (ma === "SANLUONG" ? "khối lượng" : "giờ công") + " trong ngày nên chia đều" : "");
            hop({ tieuDe: "Chia cho " + ds.length + " người", html: "<div><label for='slnHmChia'>Tổng " + esc(dv) + " của cả tổ</label><input type='text' inputmode='decimal' id='slnHmChia' autocomplete='off'></div>" +
                    "<div style='font-size:13px;margin-top:8px'>" + nguyenTac + "</div>" +
                    "<style>.hm-kieu [aria-pressed=true]{border-color:var(--primary-color)!important;color:var(--primary-color)!important;font-weight:700;box-shadow:inset 0 0 0 1px var(--primary-color)}</style><div class='hm-kieu' role='group' aria-label='Cách chia' style='display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:8px'>" +
                    "<button type='button' class='nut' data-kieu='nt' aria-pressed='true' style='min-height:41px;white-space:nowrap'>Theo nguyên tắc</button>" +
                    "<button type='button' class='nut' data-kieu='deu' aria-pressed='false' style='min-height:41px;white-space:nowrap'>Chia đều</button></div>" +
                    "<div class='hm-xem'></div>" +
                    "<div class='text-muted' style='font-size:12.5px;margin-top:6px'>Làm tròn 2 số lẻ, phần dư dồn người phần lớn nhất" + (daCo ? " — <b>ghi đè " + daCo + " người đã có số</b>" : "") + ". Người bị khoá không tính.</div>",
                nut: [{ t: "Huỷ", k: "" }, { t: "Chia", k: "ok", chinh: 1 }],
                kiem: function (k, $n) { if (k !== "ok") return; var v = docSo($n.find("#slnHmChia").val()); if (v == null || isNaN(v) || v <= 0) return "Nhập tổng là số > 0."; },
                sau: function ($n) {
                    $n.on("input change", "#slnHmChia", function () { xem($n); });
                    $n.on("click", ".hm-kieu [data-kieu]", function () { $n.find(".hm-kieu [data-kieu]").attr("aria-pressed", "false").removeClass("on"); $(this).attr("aria-pressed", "true").addClass("on"); xem($n); });
                    $n.on("keydown", "#slnHmChia", function (e) { if (e.key === "Enter") { e.preventDefault(); $n.find(".ft .chinh").click(); } });
                }
            }).then(function (k, $n) {
                if (k !== "ok") return;
                var tong = docSo($n.find("#slnHmChia").val()), deuTay = $n.find(".hm-kieu [aria-pressed=true]").attr("data-kieu") === "deu",
                    r = hmPhan(tong, ds, deuTay ? ds.map(function () { return 1; }) : ts);
                batDauLo(); ds.forEach(function (ri, i) { datGt(ri, ci, r.ph[i], true); }); xongLo();
                ds.forEach(veHmDong);
                bao(true, "Đã chia " + so(tong) + " " + dv + " cho " + ds.length + " người " + (deuTay || r.deu ? "(chia đều)" : "(" + CHIA_TEN[ma] + ")") + " — bấm Lưu để ghi bảng công.");
            });
        });
    }
    /* 07/12 (chủ dự án «khoán trong ngày», «không nhất thiết phải chia», «linh hoạt cho phép nhập»): KHOÁN NGÀY cho hạng mục đang chọn —
       một số tiền cho cả tổ trong ngày, ghi vào cột «Khoán chung» sẵn có (việc cp-khac, CHIPHI trả người lao động → vào chi phí dự án + lương):
       · Không chia (mặc định): cả số tiền ghi cho MỘT người nhận khoán (tổ trưởng / người đại diện), nội dung ghi rõ việc + ngày + số người.
       · Chia: theo cách chia của công việc (như nút «Chia») hoặc chia đều — mỗi người một khoản khoán chung.
       Ô khoán chung đã có số thì CỘNG thêm (không ghi đè), nội dung nối tiếp. Lưu như mọi ô (lịch sử + phục hồi + kiểm quyền ở SP). */
    function hmKhoanNgay() {
        var ci = hmCi(), ck = -1; S.cot.forEach(function (c, j) { if (c.Khoan) ck = j; });
        if (ck < 0) { bao(false, "Dự án chưa có cột «Khoán chung» — tải lại màn."); return; }
        var ds = []; S.hang.forEach(function (hg, ri) { if (hg.ngay === S.hmNg && !hmLyDo(ri, ck) && !oKhoa(ri, ck)) ds.push(ri); });
        if (!ds.length) { bao(false, "Không có người nào nhập được trong ngày này."); return; }
        var c = S.cot[ci], ten = (c.Ma ? c.Ma + " — " : "") + (c.TenGoi || "");
        var tenNg = function (ri) { var p = (S.ds.Nguoi || []).filter(function (n) { return lo(n.NhanSuId) === lo(S.hang[ri].ns); })[0] || {}; return p.HoTen || ""; };
        hmChiaTheo(c.CongViecId).then(function (ct) {
            var ma = CHIA_TEN[ct.ma] ? ct.ma : "GIO", ts = ds.map(function (ri) { return hmTrongSo(ri, ci, ma); });
            var ndMd = "Khoán " + ten + " ngày " + thu(S.hmNg) + " — tổ " + ds.length + " người";
            var kieu = function ($n) { return $n.find(".hm-kieu [aria-pressed=true]").attr("data-kieu"); };
            var xem = function ($n) {
                var tien0 = docSo($n.find("#slnKnTien").val()), k = kieu($n);
                $n.find(".kn-nhan").toggle(k === "khong");
                if (!(tien0 > 0) || k === "khong") { $n.find(".hm-xem").html(""); return; }
                var r = hmPhan(tien0, ds, k === "deu" ? ds.map(function () { return 1; }) : ts);
                $n.find(".hm-xem").html("<ul style='list-style:none;padding:0;margin:8px 0 0;max-height:30vh;overflow:auto'>" + ds.map(function (ri, i) {
                    return "<li style='display:flex;justify-content:space-between;gap:10px;padding:4px 0;border-bottom:1px dashed var(--border-color)'><span>" + esc(tenNg(ri)) + "</span><b>" + tien(r.ph[i]) + "</b></li>"; }).join("") + "</ul>");
            };
            hop({ tieuDe: "Khoán ngày · " + thu(S.hmNg), html:
                    "<style>.hm-kieu [aria-pressed=true]{border-color:var(--primary-color)!important;color:var(--primary-color)!important;font-weight:700;box-shadow:inset 0 0 0 1px var(--primary-color)}</style>" +
                    "<div style='font-size:13px;margin-bottom:8px'>Việc: <b>" + esc(ten) + "</b></div>" +
                    "<div><label for='slnKnTien'>Số tiền khoán cả tổ trong ngày (₫)</label><input type='text' inputmode='decimal' id='slnKnTien' autocomplete='off'></div>" +
                    "<div style='margin-top:8px'><label for='slnKnNd'>Nội dung</label><input type='text' id='slnKnNd' autocomplete='off' value='" + esc(ndMd) + "'></div>" +
                    "<div class='hm-kieu' role='group' aria-label='Cách ghi' style='display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-top:10px'>" +
                    "<button type='button' class='nut' data-kieu='khong' aria-pressed='true' style='min-height:41px;white-space:nowrap;padding:0 6px'>Không chia</button>" +
                    "<button type='button' class='nut' data-kieu='nt' aria-pressed='false' style='min-height:41px;white-space:nowrap;padding:0 6px' title='Chia " + esc(CHIA_TEN[ma]) + " (danh mục Công việc › Quy đổi)'>Nguyên tắc</button>" +
                    "<button type='button' class='nut' data-kieu='deu' aria-pressed='false' style='min-height:41px;white-space:nowrap;padding:0 6px'>Chia đều</button></div>" +
                    "<div class='kn-nhan' style='margin-top:8px'><label for='slnKnNhan'>Người nhận khoán</label><select id='slnKnNhan'>" +
                    ds.map(function (ri) { return "<option value='" + ri + "'>" + esc(tenNg(ri)) + "</option>"; }).join("") + "</select></div>" +
                    "<div class='hm-xem'></div>" +
                    "<div class='text-muted' style='font-size:12.5px;margin-top:6px'>Ghi vào cột «Khoán chung» (vào chi phí dự án + tiền công). Ô đã có khoán thì cộng thêm, không ghi đè. Bấm <b>Lưu</b> ở chân màn để ghi.</div>",
                nut: [{ t: "Huỷ", k: "" }, { t: "Ghi khoán", k: "ok", chinh: 1 }],
                kiem: function (k, $n) { if (k !== "ok") return; var v = docSo($n.find("#slnKnTien").val()); if (v == null || isNaN(v) || v <= 0) return "Nhập số tiền khoán > 0."; if (!$.trim($n.find("#slnKnNd").val())) return "Nhập nội dung khoán."; },
                sau: function ($n) {
                    $n.on("input", "#slnKnTien", function () { xem($n); });
                    $n.on("click", ".hm-kieu [data-kieu]", function () { $n.find(".hm-kieu [data-kieu]").attr("aria-pressed", "false"); $(this).attr("aria-pressed", "true"); xem($n); });
                    setTimeout(function () { var i = $n.find("#slnKnTien")[0]; if (i) i.focus(); }, 40);
                }
            }).then(function (k, $n) {
                if (k !== "ok") return;
                var tien0 = Math.round(docSo($n.find("#slnKnTien").val())), nd = $.trim($n.find("#slnKnNd").val()), kk = kieu($n), phan = [];
                if (kk === "khong") phan = [{ ri: +$n.find("#slnKnNhan").val(), v: tien0 }];
                else { var r = hmPhan(tien0, ds, kk === "deu" ? ds.map(function () { return 1; }) : ts); phan = ds.map(function (ri, i) { return { ri: ri, v: Math.round(r.ph[i]) }; }); var lech = tien0 - phan.reduce(function (a, b) { return a + b.v; }, 0); phan[phan.length - 1].v += lech; }
                var n = 0; batDauLo();
                phan.forEach(function (q) {
                    if (!(q.v > 0)) return;
                    var x = oDl(q.ri, ck); if (!x) return;
                    if (datGt(q.ri, ck, (x.gt[tr(ck)] || 0) + q.v, true)) { x.nd = x.nd ? x.nd + "; " + nd : nd; n++; }
                });
                xongLo();
                bao(n > 0, n ? "Đã ghi khoán " + tien(tien0) + (kk === "khong" ? " cho " + tenNg(phan[0].ri) : " cho " + n + " người") + " — bấm Lưu để ghi bảng công." : "Không ghi được (ô bị khoá).");
            });
        });
    }
    function hmGo(ri) {
        var ci = hmCi(), x = oDl(ri, ci), f = tr(ci), hg = S.hang[ri], p = (S.ds.Nguoi || []).filter(function (n) { return lo(n.NhanSuId) === lo(hg.ns); })[0] || {};
        hop({ tieuDe: (p.HoTen || "") + " · " + (S.cot[ci].Ma || S.cot[ci].TenGoi || ""), html: "<div><label for='slnHmGo'>" + esc(hmDv(ci)) + " — " + thu(hg.ngay) + "</label><input type='text' inputmode='decimal' id='slnHmGo' autocomplete='off' value='" + (x && x.gt[f] ? so(x.gt[f]) : "") + "'></div>",
            nut: [{ t: "Huỷ", k: "" }, { t: "Ghi", k: "ok", chinh: 1 }],
            kiem: function (k, $n) { if (k !== "ok") return; var s0 = $.trim($n.find("#slnHmGo").val()); if (s0 === "") return; var v = docSo(s0); if (isNaN(v) || v < 0) return "Nhập số ≥ 0."; },
            sau: function ($n) { $n.on("keydown", "#slnHmGo", function (e) { if (e.key === "Enter") { e.preventDefault(); $n.find(".ft .chinh").click(); } }); setTimeout(function () { var i = $n.find("#slnHmGo")[0]; if (i) i.select(); }, 40); }
        }).then(function (k, $n) { if (k !== "ok") return; var s0 = $.trim($n.find("#slnHmGo").val()); hmDat(ri, s0 === "" ? 0 : docSo(s0)); });
    }
    function hmAnh(ri) {
        var ci = hmCi(), x = oDl(ri, ci), c = S.cot[ci], hg = S.hang[ri];
        if (!x || !x.DongId || doiO(x, tr(ci))) {
            var n = nSua();
            if (!n) { bao(false, "Ô này chưa có số đã lưu — nhập số rồi Lưu, sau đó chụp ảnh minh chứng."); return; }
            hoi("Lưu trước khi chụp", "Ảnh minh chứng gắn vào dòng bảng công đã lưu. Có " + n + " ô chưa lưu — lưu ngay rồi bấm 📷 lần nữa?", "Lưu ngay").then(function () { luu(); });
            return;
        }
        if (!w.SBChamNhanh || !w.SBChamNhanh.anhDau) { bao(false, "Trang này chưa nạp được chức năng chụp ảnh — tải lại trang."); return; }
        var da = duAnDangChon() || {}, p = (S.ds.Nguoi || []).filter(function (n) { return lo(n.NhanSuId) === lo(hg.ns); })[0] || {};
        var nut = S.$.find("li[data-hmr='" + ri + "'] [data-hmanh]");
        w.SBChamNhanh.anhDau([(da.MaDuAn ? da.MaDuAn + " — " : "") + (da.TenDuAn || ""), (p.HoTen || "") + (p.MaNhanSu ? " · " + p.MaNhanSu : ""),
            (c.Ma ? c.Ma + " — " : "") + (c.TenGoi || "") + " · " + thu(hg.ngay) + " · " + so(x.gt[tr(ci)] || 0) + " " + hmDv(ci)]).then(function (a) {
            nut.prop("disabled", true).html("<i class='fas fa-spinner fa-spin' aria-hidden='true'></i>");
            var ten = "minh-chung-" + (c.Ma || "cv").replace(/[^\w-]+/g, "") + "-" + hg.ngay + ".jpg";
            return api("anh", { DuAnId: S.duAn, NhanSuId: hg.ns, CongViecId: c.CongViecId, Ngay: hg.ngay, Anh: a.B64, Ten: ten }).then(function (r) {
                x.SoTep = r.SoTep || (x.SoTep || 0) + 1; bao(true, "Đã gắn ảnh minh chứng (" + x.SoTep + " tệp) — xem ở 📎 Bảng công");
            }, function (m) { bao(false, m); }).always(function () { if (S) veHmDong(ri); });
        }, function (m) { if (m) bao(false, String(m)); });
    }

    /* 07/12: người lao động thiếu / sai CCCD · SĐT → chip dưới tên, bấm bổ sung ngay (quyền + nhật ký ở dbo.sp_CL_NS_LienHe) */
    function taiLh(da, nguoi) {
        S.lh = {}; if (!w.SBCcSua || !SBCcSua.lienHeDs) return;
        SBCcSua.lienHeDs(da, (nguoi || []).map(function (p) { return p.NhanSuId; })).then(function (m) { if (S && S.duAn === da) { S.lh = m || {}; veLh(); } });
    }
    document.addEventListener("sb:lienhe", function (e) {   // bổ sung xong → giữ trạng thái khi vẽ lại lưới
        var d = e.detail || {}; if (!S || !S.lh || d.loai !== "NS" || !S.lh[lo(d.id)]) return;
        var r = S.lh[lo(d.id)]; r.CCCD = d.CCCD; r.SDT = d.SDT;
        var c = SBCcSua.chuanSo(d.CCCD, "CCCD"), t = SBCcSua.chuanSo(d.SDT, "SDT");
        r.ThieuCCCD = !c; r.ThieuSDT = !t; r.SaiCCCD = !!c && !/^(\d{12}|\d{9})$/.test(c); r.SaiSDT = !!t && !/^0\d{9}$/.test(t);
    });
    function veLh() {
        if (!S || !S.lh || !w.SBCcSua) return;
        S.$.find("[data-p='sl'] td.ng[data-dong]").each(function () {
            var hg = S.hang[+this.getAttribute("data-dong")], r = hg && S.lh[lo(hg.ns)], $td = $(this);
            $td.find(".lh").remove();
            var chip = r && r.CoQuyen ? SBCcSua.chipThieu(S.duAn, r, "NS") : "";
            if (chip) $td.append("<span class='lh'>" + chip + "</span>");
        });
    }
    function doiO(x, f) { return (x.gt[f] || 0) !== (x.goc[f] || 0) || (laKhoan(x.cv) && (x.nd || "") !== (x.ndGoc || "")); }

    function chuO(r, c) {   // chữ hiển thị của ô (số theo trường đang nhập, hoặc đơn giá ở chế độ «Đơn giá»)
        if (laGia()) { var hg = S.hang[r], cv = S.cot[c], g = hg && cv ? giaHien(hg.ns, cv.CongViecId) : null; return g != null ? so(g) : ""; }
        var x = oDl(r, c), f = tr(c); return x && x.gt[f] ? so(x.gt[f]) : "";
    }
    function oTd(r, c) { return $(S.td && S.td[r] ? S.td[r][c] : null); }
    function oDl(r, c) { var hg = S.hang[r], cv = S.cot[c]; return hg && cv ? o(hg.ns, hg.ngay, cv.CongViecId) : null; }
    function oKhoa(r, c) { if (laGia()) { var h0 = S.hang[r]; return !h0 || giaKhoa(h0.ns, S.cot[c]); } var hg = S.hang[r], x = oDl(r, c), cv = S.cot[c]; return !hg || hg.khoa || (x && x.SoDong > 1) || (!!cv && !cv.Khoan && laPS(hg.ns, cv.CongViecId) && !(x && x.SoDong)); }
    /* 07/12 «các giá trị OT, KL trong view nhúng đâu hết rồi?»: ô chỉ hiện trường đang nhập → số ở trường KHÁC (KL / giờ / OT) ghi nhỏ
       ở góc dưới ô (trước chỉ có chấm xanh + tooltip) để thấy đủ khối lượng, giờ, OT mà không đổi nút */
    function phuHtml(x, f, c) {
        if (!x || (c && c.Khoan)) return "";
        var ds = TRUONG.filter(function (t) { return t.k !== f && x.gt[t.k]; }).map(function (t) { return t.n + " " + so(x.gt[t.k]); });
        return ds.length ? "<span class='phu' aria-hidden='true'>" + esc(ds.join(" · ")) + "</span>" : "";
    }
    function vePhu(td, x, f, c) { td.find(".phu").remove(); var p = phuHtml(x, f, c); td.toggleClass("co-phu", !!p); if (p) td.append(p); }
    function veOGon(td, x, f, c) {
        if (!td || !td.length) return;
        var loi = loiO(x), canh = canhO(x); td.toggleClass("sua", doiO(x, f)).toggleClass("loi", !!loi).toggleClass("canh", !!canh); td.find(".loi-chu").remove();
        if (loi) td.prepend("<span class='loi-chu'>" + loiNgan(x) + "</span>"); else if (canh) td.prepend("<span class='loi-chu canh-chu'>" + canhNgan(x) + "</span>");
        if (!S.cot[c].Khoan) td.attr("title", loi || canh ? "⚠ " + (loi || canh) : TRUONG.map(function (t) { return t.n + ": " + so(x.gt[t.k] || 0); }).join(" · "));
        vePhu(td, x, f, S.cot[c]);
    }
    function veO(r, c) {
        if (laGia()) { if (S.hang[r]) veGiaCot(S.hang[r].ns, c); return; }
        var x = oDl(r, c), f = tr(c), td = oTd(r, c); if (!x || !td.length) return;
        td.find("input").val(x.gt[f] ? so(x.gt[f]) : "");
        td.toggleClass("sua", doiO(x, f)); vePhu(td, x, f, S.cot[c]);
        var loi = loiO(x), canh = canhO(x); td.toggleClass("loi", !!loi).toggleClass("canh", !!canh); td.find(".loi-chu").remove();
        if (loi) td.prepend("<span class='loi-chu'>" + loiNgan(x) + "</span>"); else if (canh) td.prepend("<span class='loi-chu canh-chu'>" + canhNgan(x) + "</span>");
        if (!S.cot[c].Khoan) td.attr("title", loi || canh ? "⚠ " + (loi || canh) : TRUONG.map(function (t) { return t.n + ": " + so(x.gt[t.k] || 0); }).join(" · "));
        if (S.cot[c].Khoan) {
            td.find(".nd").remove();
            if (x.gt[f]) td.prepend("<span class='nd" + (x.nd ? "" : " thieu") + "'><i class='fas fa-comment-alt' aria-hidden='true'></i></span>");
            td.attr("title", x.nd ? "Nội dung: " + x.nd : "Khoán chung — bấm đúp để nhập nội dung");
        }
    }

    function datGt(r, c, v, khongVe) {
        if (oKhoa(r, c)) return false;
        if (laGia()) {   // xoá ô = trả về giá gốc
            var hg = S.hang[r], cv = S.cot[c], kg = kGia(hg.ns, cv.CongViecId), g = S.giaGoc[kg], cuG = giaHien(hg.ns, cv.CongViecId), moiG = v == null ? g.DonGia : v;
            if (cuG === moiG) return false;
            S.undoLo && S.undoLo.push({ g: kg, v: S.giaSua[kg] });
            if (moiG === g.DonGia) delete S.giaSua[kg]; else S.giaSua[kg] = moiG;
            if (!khongVe) veGiaCot(hg.ns, c);
            return true;
        }
        var x = oDl(r, c); if (!x) return false;
        var f = tr(c), cu = x.gt[f] || 0, moi = v == null ? 0 : v;
        if (cu === moi) return false;
        S.undoLo && S.undoLo.push({ r: r, c: c, f: f, v: cu });
        x.gt[f] = moi;
        if (!khongVe) veO(r, c);
        return true;
    }
    function batDauLo() { S.undoLo = []; }
    function xongLo() { if (S.undoLo && S.undoLo.length) { S.undo.push(S.undoLo); if (S.undo.length > 50) S.undo.shift(); } S.undoLo = null; veTong(); tinhSau(); henTuLuu(); }   // 08/12: sau mỗi lần sửa → hẹn tự lưu

    /* ---------------- tổng + tạm tính ---------------- */
    /* 07/12 (chủ dự án «dưới bảng ra kết quả thống kê đầy đủ … để người nhập xem nhanh sản lượng và chi phí từng cá nhân»):
       tổng hợp từ CHÍNH số trên lưới (gồm ô chưa lưu, tạm tính mới nhất) — cột theo sheet «Tong hop» sổ SHSL (sb-bm12.js TH_COT):
       giờ thường / giờ OT / số công (giờ ÷ 8) / sản lượng từng việc / tiền theo sản lượng (NS) / theo giờ (CC) / khoán / tổng. Không gọi máy chủ. */
    function veTk() {
        var $t = S.$.find(".sln-tk-than"); if (!$t.length || !S.hang) return;
        var ng = {}, cv = {}, thuTu = [];
        S.hang.forEach(function (hg) {
            S.cot.forEach(function (c) {
                var x = S.o[key(hg.ns, hg.ngay, c.CongViecId)]; if (!x) return;
                var g = x.gt, tien = x.ThanhTien || 0; if (!coSo(x) && !tien) return;
                var k = lo(hg.ns), p = ng[k];
                if (!p) { var nv = (S.ds.Nguoi || []).filter(function (n) { return lo(n.NhanSuId) === k; })[0] || {}; p = ng[k] = { ten: nv.HoTen || "", ma: nv.MaNhanSu || "", gio: 0, ot: 0, ngay: {}, sl: {}, ns: 0, cc: 0, kh: 0, cp: 0, loi: 0 }; thuTu.push(k); }
                if (loiO(x)) { p.loi++; return; }
                if (canhO(x)) p.canh = (p.canh || 0) + 1;   // ô tô đỏ: không cộng giờ/sản lượng/tiền (giống Tạm tính) — chỉ báo trên dòng người
                var tg = theoGio(c);
                p.gio += g.TGian || 0; p.ot += g.OT_TGian || 0; if (coSo(x)) p.ngay[hg.ngay] = 1;
                if (c.Khoan) p.kh += tien; else if (laCp(c)) p.cp += tien; else if (tg) p.cc += tien; else p.ns += tien;
                if (!c.Khoan && !laCp(c) && ((g.KLuong || 0) + (g.OT_KLuong || 0))) { /* KL mọi việc (việc theo giờ: KL thống kê, tiền vẫn theo giờ) */ var m = c.Ma || c.TenGoi; p.sl[m] = (p.sl[m] || 0) + (g.KLuong || 0) + (g.OT_KLuong || 0); }
                var q = cv[c.CongViecId] || (cv[c.CongViecId] = { c: c, kl: 0, okl: 0, gio: 0, ot: 0, nguoi: {}, tien: 0 });
                q.kl += g.KLuong || 0; q.okl += g.OT_KLuong || 0; q.gio += g.TGian || 0; q.ot += g.OT_TGian || 0; q.nguoi[k] = 1; q.tien += tien;
            });
        });
        if (!thuTu.length) { $t.html("<div class='sln-tk-trong'>Chưa có số liệu trong khoảng đang xem — nhập vào lưới phía trên, thống kê hiện ngay tại đây.</div>"); return; }
        var t = { gio: 0, ot: 0, ns: 0, cc: 0, kh: 0, cp: 0, cong: 0 };
        var dong = thuTu.map(function (k) { var p = ng[k]; p.tong = p.ns + p.cc + p.kh + p.cp; return p; }).sort(function (a, b) { return b.tong - a.tong; });
        dong.forEach(function (p) { t.gio += p.gio; t.ot += p.ot; t.ns += p.ns; t.cc += p.cc; t.kh += p.kh; t.cp += p.cp; });
        var coCp = t.cp !== 0;
        var tong = t.ns + t.cc + t.kh + t.cp, slTong = Object.keys(cv).map(function (i) { return cv[i]; }).filter(function (q) { return !q.c.Khoan && !laCp(q.c) && (q.kl + q.okl); });
        var o = function (v, d) { return v ? so(v, d) : "<span class='m'>—</span>"; };
        var h = ["<div class='sln-tk-o'>",
            "<div><span>Người có số</span><b>" + dong.length + "</b></div>",
            "<div><span>Giờ thường · OT</span><b>" + so(t.gio) + " · " + so(t.ot) + "</b><small>" + so((t.gio + t.ot) / 8) + " công (÷ 8 giờ)</small></div>",
            "<div><span>Sản lượng</span><b>" + (slTong.length ? slTong.map(function (q) { return so(q.kl + q.okl) + " " + esc(q.c.DinhMuc || q.c.Ma || ""); }).join(" · ") : "—") + "</b></div>",
            "<div class='tien'><span>Tạm tính</span><b>" + tien(tong) + "</b><small>NS " + so(Math.round(t.ns), 0) + " · CC " + so(Math.round(t.cc), 0) + (t.kh ? " · khoán " + so(Math.round(t.kh), 0) : "") + (coCp ? " · chi phí khác " + so(Math.round(t.cp), 0) : "") + "</small></div></div>"];
        h.push("<div class='sln-tk-bang'><table><thead><tr><th>Người lao động</th><th title='Tạm tính theo số đang nhập (cả ô chưa lưu) — tự tính lại sau mỗi lần sửa'>Tạm tính</th><th title='Phần trăm trong tổng tạm tính'>%</th><th>Giờ thường</th><th>Giờ OT</th><th title='(Giờ thường + OT) ÷ 8'>Số công</th><th>Sản lượng</th>" +
            "<th title='Việc tính theo khối lượng (NS)'>Tiền theo SL</th><th title='Việc tính theo giờ (CC)'>Tiền theo giờ</th><th>Khoán</th>" + (coCp ? "<th title='Khoản chi phí khác (xăng xe, ăn uống…)'>Chi phí khác</th>" : "") + "</tr></thead><tbody>");
        dong.forEach(function (p) {
            h.push("<tr" + (p.loi ? " class='loi' title='Có " + p.loi + " ô sai (tô đỏ) — chưa cộng vào thống kê'" : p.canh ? " class='canh' title='Có " + p.canh + " ô giờ + OT vượt 24 giờ / việc / ngày — vẫn tính, quản lý kiểm tra'" : "") + "><td><b>" + esc(p.ten) + "</b><small>" + esc(p.ma) + " · " + Object.keys(p.ngay).length + " ngày" + (p.loi ? " · <span class='loi-n'>⚠ " + p.loi + " ô sai</span>" : "") + (p.canh ? " · <span class='canh-n'>⚠ " + p.canh + " ô > 24 giờ</span>" : "") + "</small></td>" +
                "<td class='tg'>" + so(Math.round(p.tong), 0) + "</td><td>" + (tong ? so(p.tong / tong * 100, 1) + "%" : "") + "</td>" +
                "<td>" + o(p.gio) + "</td><td>" + o(p.ot) + "</td><td>" + o((p.gio + p.ot) / 8) + "</td>" +
                "<td class='sl'>" + (Object.keys(p.sl).map(function (m) { return esc(m) + " " + so(p.sl[m]); }).join(" · ") || "<span class='m'>—</span>") + "</td>" +
                "<td>" + o(Math.round(p.ns), 0) + "</td><td>" + o(Math.round(p.cc), 0) + "</td><td>" + o(Math.round(p.kh), 0) + "</td>" + (coCp ? "<td>" + o(Math.round(p.cp), 0) + "</td>" : "") + "</tr>");
        });
        h.push("</tbody><tfoot><tr><td>Cộng " + dong.length + " người</td><td class='tg'>" + so(Math.round(tong), 0) + "</td><td></td><td>" + o(t.gio) + "</td><td>" + o(t.ot) + "</td><td>" + o((t.gio + t.ot) / 8) + "</td><td></td><td>" + o(Math.round(t.ns), 0) + "</td><td>" + o(Math.round(t.cc), 0) + "</td><td>" + o(Math.round(t.kh), 0) + "</td>" + (coCp ? "<td>" + o(Math.round(t.cp), 0) + "</td>" : "") + "</tr></tfoot></table></div>");
        h.push("<div class='sln-tk-bang'><table><thead><tr><th>Công việc</th><th title='Tạm tính theo số đang nhập (cả ô chưa lưu)'>Tạm tính</th><th>Cách tính</th><th>Khối lượng</th><th>OT KL</th><th>Giờ</th><th>OT giờ</th><th>Số người</th></tr></thead><tbody>");
        Object.keys(cv).map(function (i) { return cv[i]; }).sort(function (a, b) { return b.tien - a.tien; }).forEach(function (q) {
            var c = q.c, cach = c.Khoan ? "Khoán một cục" : laCp(c) ? "Chi phí khác" : (theoGio(c) ? "Theo giờ" : "Theo khối lượng") + (c.Cach && !/^(GIO|SANLUONG)$/.test(c.Cach) ? " (" + esc(c.Cach) + ")" : "");
            h.push("<tr><td><b>" + esc(c.Khoan ? "Khoán chung" : laCp(c) ? (c.TenGoi || "") : (c.Ma || "")) + "</b><small>" + esc(c.Khoan ? "" : laCp(c) ? (cpTien(c) ? "số tiền" : c.DinhMuc || "") : (c.TenGoi || "") + (c.DinhMuc ? " · " + c.DinhMuc : "")) + "</small></td><td class='tg'>" + so(Math.round(q.tien), 0) + "</td><td>" + cach + "</td>" +
                "<td>" + (c.Khoan || (laCp(c) && cpTien(c)) ? "<span class='m'>—</span>" : o(q.kl)) + "</td><td>" + o(q.okl) + "</td><td>" + o(q.gio) + "</td><td>" + o(q.ot) + "</td><td>" + Object.keys(q.nguoi).length + "</td></tr>");
        });
        h.push("</tbody></table></div>");
        $t.html(h.join(""));
    }
    function veTong() {
        if (!S.hang) return;
        S.cot.forEach(function (c, ci) {
            var t = 0, f = tr(ci); S.hang.forEach(function (hg) { var x = S.o[key(hg.ns, hg.ngay, c.CongViecId)]; if (x) t += x.gt[f] || 0; });
            S.$.find("td[data-cong='" + ci + "']").text(t ? so(t) : "");
        });
        var tong = 0;
        S.hang.forEach(function (hg, ri) {
            var t = 0; S.cot.forEach(function (c) { var x = S.o[key(hg.ns, hg.ngay, c.CongViecId)]; if (x) t += x.ThanhTien || 0; });
            tong += t; S.$.find("td[data-tt='" + ri + "']").text(t ? so(Math.round(t), 0) : "");
        });
        if (S.hm) veHmTong();
        S.$.find("#slnCongTt").text(tong ? so(Math.round(tong), 0) : "");
        capNhatChan(tong); veTk();
    }
    function capNhatChan(tong) {
        if (tong == null) { tong = 0; Object.keys(S.o || {}).forEach(function (k) { tong += S.o[k].ThanhTien || 0; }); }
        var goc = 0; Object.keys(S.o || {}).forEach(function (k) { goc += S.o[k].ttGoc || 0; });
        var n = nSua(), ps = S.ds ? oPS() : [];
        var eTong = S.$.find("#slnTong")[0];   // 10/12 hiệu ứng vi mô: tổng tạm tính chạy số 400ms (chớp xanh tăng / đỏ giảm)
        if (eTong && window.SBHieuUng) SBHieuUng.so(eTong, Math.round(+tong || 0), { donVi: "₫" }); else S.$.find("#slnTong").text(tien(tong));
        S.$.find("#slnTongPhu").html(n ? "Tạm tính sau sửa · <span class='chua'>trước khi sửa " + esc(tien(goc)) + " · " + n + " ô chưa lưu</span>" : "Thành tiền tạm tính của khoảng đang xem (đã ghi bảng công)");
        S.$.find("#slnSoSua").text(n ? "(" + n + ")" : "");
        S.$.find(".sln-chan .bs").prop("hidden", true);   // 06/12: không tự bổ sung phân công nữa — việc chưa phân công bị khoá
        S.$.find("#slnBoSungChu").text("Tự bổ sung phân công " + ps.length + " ô việc phát sinh");
        var sai = S.ds && !laGia() ? dsLoi() : [];
        var canh = S.ds && !laGia() ? dsCanh() : [];
        if (!sai.length && canh.length) S.$.find("#slnTongPhu").append(" <span class='sln-tong-canh' title='Vẫn tính và lưu bình thường — chỉ đánh dấu để quản lý kiểm tra'>· ⚠ " + canh.length + " ô giờ + OT > 24 giờ / việc / ngày (vẫn tính)</span>");
        if (sai.length) S.$.find("#slnTongPhu").html("<span class='sln-tong-loi'>⚠ " + sai.length + " ô tô đỏ chưa tính: " + esc(loiO(sai[0])) + (sai.length > 1 ? "…" : "") + " — sửa ô đó, các ô khác đã tạm tính</span>");
        S.$.find("[data-sln='luu']").prop("disabled", !n || chiXem() || sai.length > 0).attr("title", sai.length ? "Còn " + sai.length + " ô sai (tô đỏ) — sửa trước khi lưu" : null).toggle(!chiXem());
        S.$.find("[data-sln='huy']").prop("disabled", !n).toggleClass("sln-anq", chiXem());
        S.$.find("[data-sln='dien'],[data-sln='xoa'],[data-sln='chep'],#slnGiaTri").prop("disabled", chiXem() || !S.ds);
        // 07/12 nguyên tắc «có quyền gì chỉ hiện chức năng đó»: chỉ xem → ẩn hẳn Công cụ (điền/xoá/chép/thêm cột) + Cập nhật theo file, không chỉ làm mờ
        S.$.find("[data-sln='cc'],[data-sln='file'],[data-sln='ss']").toggleClass("sln-anq", !!(S.ds && chiXem()));   /* Sai sót = khắc phục / giải trình → cũng chỉ người được nhập */   // lớp ẩn, KHÔNG .toggle(): toggle(true) gắn display cứng làm «Cập nhật theo file» lọt khỏi ngăn Công cụ
        if (S.ds && chiXem()) S.$.find(".sln-thanh").removeClass("mo");
    }
    var hTinh = 0, lanTinh = 0;
    function dongGui(x) { return { NhanSuId: x.ns, Ngay: x.ngay, CongViecId: x.cv, TGian: x.gt.TGian || 0, OT_TGian: x.gt.OT_TGian || 0, KLuong: x.gt.KLuong || 0, OT_KLuong: x.gt.OT_KLuong || 0, NoiDung: laKhoan(x.cv) ? (x.nd || null) : null }; }
    function tinhSau(ms) {
        clearTimeout(hTinh);
        if (S && S.ds && S.hm) {   // 07/12: ô vừa sửa số / đơn giá hiện «đang tính» NGAY (không hiện «= 0 ₫» / số cũ trong lúc chờ tạm tính)
            Object.keys(S.o).forEach(function (k) { var x = S.o[k]; x._tinh = coSo(x) && !khoaNgay(x.ngay) && (TRUONG_K.some(function (f) { return (x.gt[f] || 0) !== (x.goc[f] || 0); }) ||
                (S.giaSua && (S.giaSua[kGia(x.ns, x.cv)] != null || x.ThanhTien !== (x.ttGoc || 0)))); });
            veHmTong();
        }
        hTinh = setTimeout(function () {
            if (!S || !S.ds) return;
            var tat = Object.keys(S.o).map(function (k) { return S.o[k]; });
            tat.forEach(function (x) { if (!coSo(x) && !x.SoDong) x.ThanhTien = 0; });   // 07/12: ô vừa xoá / hoàn tác về trống không giữ tiền cũ
            var ds = tat.filter(function (x) { return coSo(x) || x.SoDong; });
            var sua = ds.filter(function (x) { return TRUONG_K.some(function (f) { return (x.gt[f] || 0) !== (x.goc[f] || 0); }) ||
                (coSo(x) && S.giaSua && S.giaSua[kGia(x.ns, x.cv)] != null && !khoaNgay(x.ngay)); });   // đơn giá đang sửa: tạm tính lại ô có số
            sua = sua.filter(function (x) { if (loiO(x)) { x.ThanhTien = 0; x._tinh = false; return false; } return true; });   // 07/12: ô sai không làm hỏng cả lần tạm tính
            if (!sua.length) { tat.forEach(function (x) { x._tinh = false; }); ds.forEach(function (x) { x.ThanhTien = loiO(x) && doi(x) ? 0 : x.ttGoc || 0; }); veTong(); return; }
            var lan = ++lanTinh; S.$.find("#slnTong").addClass("dang-tinh").attr("title", "Đang tạm tính…");
            tat.forEach(function (x) { x._tinh = false; }); sua.forEach(function (x) { x._tinh = true; }); if (S.hm) veHmTong();
            api("tinh", { DuAnId: S.duAn, Dong: sua.map(dongGui), Gia: giaGui() })
                .then(function (r) {
                    if (!S || lan !== lanTinh) return;
                    S.$.find("#slnTong").removeClass("dang-tinh").removeAttr("title");
                    ds.forEach(function (x) { x.ThanhTien = loiO(x) && doi(x) ? 0 : x.ttGoc || 0; });
                    (r.Dong || []).forEach(function (d) { var x = sua[d.i]; if (x) x.ThanhTien = d.ThanhTien || 0; });
                    tat.forEach(function (x) { x._tinh = false; });
                    veTong();
                }, function (m) { if (S) { sua.forEach(function (x) { x._tinh = false; }); S.$.find("#slnTong").removeClass("dang-tinh"); if (S.hm) veHmTong(); S.$.find("#slnTongPhu").text("Chưa tạm tính được: " + m); } });
        }, ms == null ? 600 : ms);
    }

    /* ---------------- chọn vùng ---------------- */
    function veChon() {
        S.$.find("td.o.chon").removeClass("chon");
        S.$.find("td.o.dang").removeClass("dang");
        (S.chon || []).forEach(function (p) { oTd(p[0], p[1]).addClass("chon"); });
        if (S.dang) oTd(S.dang[0], S.dang[1]).addClass("dang");
    }
    function chonVung(a, b) {
        var r1 = Math.min(a[0], b[0]), r2 = Math.max(a[0], b[0]), c1 = Math.min(a[1], b[1]), c2 = Math.max(a[1], b[1]), v = [];
        for (var r = r1; r <= r2; r++) for (var c = c1; c <= c2; c++) v.push([r, c]);
        S.chon = v; veChon();
    }
    function denO(r, c, giuChon) {
        r = Math.max(0, Math.min(S.hang.length - 1, r)); c = Math.max(0, Math.min(S.cot.length - 1, c));
        S.dang = [r, c]; if (!giuChon) S.chon = [[r, c]];
        veChon();
        var inp = oTd(r, c).find("input")[0]; if (inp) { inp.focus(); if (inp.select) inp.select(); }
    }

    function dien(v) {
        if (chiXem()) return;
        if (!S.chon || !S.chon.length) { bao(false, "Chọn ô (kéo chuột, Shift+bấm, bấm tiêu đề cột hoặc tên người) trước khi điền."); return; }
        batDauLo(); var n = 0, bo = 0;
        S.chon.forEach(function (p) { if (oKhoa(p[0], p[1])) bo++; else if (datGt(p[0], p[1], v)) n++; });
        xongLo();
        bao(true, (v == null ? "Đã xoá " : "Đã điền ") + n + " ô" + (bo ? " (bỏ qua " + bo + " ô khoá)" : ""));
    }

    function dan(txt) {
        if (!S.dang || chiXem()) return false;
        var dong = String(txt || "").replace(/\r/g, "").split("\n");
        if (dong.length && dong[dong.length - 1] === "") dong.pop();
        if (!dong.length) return false;
        var mang = dong.map(function (l) { return l.split("\t"); });
        if (mang.length === 1 && mang[0].length === 1) {   // một giá trị: dán vào mọi ô đang chọn (nếu chọn vùng) hoặc ô hiện tại
            var v1 = docSo(mang[0][0]); if (isNaN(v1)) { bao(false, "Giá trị dán không phải số: " + mang[0][0]); return true; }
            if (S.chon.length > 1) { dien(v1); return true; }
            batDauLo(); datGt(S.dang[0], S.dang[1], v1); xongLo(); return true;
        }
        batDauLo(); var n = 0, sai = 0, bo = 0;
        mang.forEach(function (cot, i) {
            cot.forEach(function (s, j) {
                var r = S.dang[0] + i, c = S.dang[1] + j;
                if (r >= S.hang.length || c >= S.cot.length) return;
                var v = docSo(s); if (isNaN(v)) { sai++; return; }
                if (oKhoa(r, c)) { bo++; return; }
                if (datGt(r, c, v)) n++;
            });
        });
        xongLo();
        chonVung(S.dang, [Math.min(S.hang.length - 1, S.dang[0] + mang.length - 1), Math.min(S.cot.length - 1, S.dang[1] + Math.max.apply(null, mang.map(function (x) { return x.length; })) - 1)]);
        bao(true, "Đã dán " + n + " ô" + (sai ? " · " + sai + " ô không phải số bỏ qua" : "") + (bo ? " · " + bo + " ô khoá bỏ qua" : ""));
        return true;
    }

    function chepVungChon() {
        if (!S.chon || !S.chon.length) return "";
        var rs = S.chon.map(function (p) { return p[0]; }), cs = S.chon.map(function (p) { return p[1]; });
        var r1 = Math.min.apply(null, rs), r2 = Math.max.apply(null, rs), c1 = Math.min.apply(null, cs), c2 = Math.max.apply(null, cs), out = [];
        for (var r = r1; r <= r2; r++) { var l = []; for (var c = c1; c <= c2; c++) { var x = oDl(r, c), f = tr(c); l.push(x && x.gt[f] ? String(x.gt[f]).replace(".", ",") : ""); } out.push(l.join("\t")); }
        return out.join("\n");
    }

    function chepNgayTruoc() {
        if (chiXem()) return;
        if (laGia()) { bao(false, "Chế độ Đơn giá: một giá áp dụng cho mọi ngày — không cần chép ngày trước."); return; }
        var ngays = ngayTrongKhoang();
        if (ngays.length < 2) { bao(false, "Chọn khoảng từ 2 ngày trở lên để chép ngày trước sang ngày sau."); return; }
        batDauLo(); var n = 0;
        S.hang.forEach(function (hg, ri) {
            if (hg.ngay === ngays[0]) return;
            var truoc = cong(hg.ngay, -1);
            S.cot.forEach(function (c, ci) {
                var f = tr(ci), xt = S.o[key(hg.ns, truoc, c.CongViecId)], x = oDl(ri, ci);
                if (!xt || !(xt.gt[f]) || (x && x.gt[f])) return;
                if (datGt(ri, ci, xt.gt[f])) { n++; if (c.Khoan && x && !x.nd) x.nd = xt.nd || ""; }
            });
        });
        xongLo(); ve();
        bao(true, "Đã chép " + n + " ô (" + tenTruong() + " + khoán chung) từ ngày liền trước sang ô trống");
    }

    function hoanTac() {
        var lo1 = S.undo.pop(); if (!lo1) return;
        for (var i = lo1.length - 1; i >= 0; i--) {
            var u = lo1[i];
            if (u.g) { if (u.v == null) delete S.giaSua[u.g]; else S.giaSua[u.g] = u.v; continue; }
            var x = oDl(u.r, u.c); if (x) x.gt[u.f] = u.v;
        }
        ve(); tinhSau();
    }

    /* nội dung khoán chung: một ô (bấm đúp) hoặc mọi ô mới còn thiếu trước khi lưu */
    function suaNoiDung(ds, batBuoc) {
        var h = (batBuoc ? "<div>Khoán chung là việc chung chung không có trong danh mục công việc — ghi rõ nội dung để người duyệt và kế toán hiểu khoản tiền.</div>" : "") +
            (ds.length > 1 ? "<div><label for='slnNdChung'>Dùng chung cho tất cả</label><input type='text' id='slnNdChung' maxlength='300' placeholder='Gõ rồi Enter để điền mọi dòng'></div>" : "") +
            ds.map(function (x, i) {
                var p = (S.ds.Nguoi || []).filter(function (n) { return lo(n.NhanSuId) === lo(x.ns); })[0];
                return "<div class='dong-nd'><span><b>" + esc(p ? p.HoTen : "") + "</b> · " + thu(x.ngay) + " · " + esc(tien(x.gt.KLuong)) + "</span>" +
                    "<input type='text' maxlength='300' data-nd='" + i + "' value='" + esc(x.nd || "") + "' placeholder='Nội dung (vd: dọn kho, bốc vác hồ sơ)' aria-label='Nội dung khoán'></div>";
            }).join("");
        return hop({
            tieuDe: "Nội dung khoán chung", html: h, nut: [{ t: "Huỷ", k: "" }, { t: batBuoc ? "Lưu" : "Xong", k: "ok", chinh: 1 }],
            kiem: function (k, $n) { if (batBuoc && $n.find("[data-nd]").filter(function () { return !$.trim(this.value); }).length) return "Nhập nội dung cho mọi khoản khoán chung."; },
            sau: function ($n) {
                $n.on("keydown", "#slnNdChung", function (e) { if (e.key === "Enter") { e.preventDefault(); $n.find("[data-nd]").val(this.value); } });
                $n.on("input", "#slnNdChung", function () { var v = this.value; $n.find("[data-nd]").each(function () { if (!this.getAttribute("data-tay")) this.value = v; }); });
                $n.on("input", "[data-nd]", function () { this.setAttribute("data-tay", "1"); });
            }
        }).then(function (k, $n) {
            if (k !== "ok") return $.Deferred().reject();
            $n.find("[data-nd]").each(function () { ds[+this.getAttribute("data-nd")].nd = $.trim(this.value); });
            return true;
        });
    }

    function luu(tuDong) {   // 08/12: tuDong=true → TỰ LƯU im lặng: không hộp thoại, không tải lại lưới, không toast lớn
        if (chiXem() || !S.ds) return;
        var sua = bangSua(), gia = giaGui(); if (!sua.length && !gia.length) return;
        var thieu = sua.filter(function (x) { return laKhoan(x.cv) && x.gt.KLuong && !x.SoDong && !x.nd; });
        if (thieu.length) { if (tuDong) return; suaNoiDung(thieu, true).then(function () { ve(); luu(); }); return; }
        if (gia.length) {   // 06/12: lưu đơn giá trước (từ «Từ ngày»), rồi mới ghi số
            if (tuDong) return;   // đổi đơn giá cần xác nhận → để người dùng bấm Lưu
            hoi("Đổi đơn giá", "Đổi " + gia.length + " đơn giá áp dụng từ " + vn(S.ds.TuNgay) + ". Các dòng đã chấm từ ngày đó (tháng chưa chốt / duyệt) sẽ tính lại thành tiền theo giá mới; lịch sử + phục hồi ở tab Phân bổ nhanh. Tiếp tục?", "Đổi đơn giá").then(function () {
                var nutG = S.$.find("[data-sln='luu']").prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>Đang lưu đơn giá…");
                api("gia", { DuAnId: S.duAn, NgayApDung: S.ds.TuNgay, Gia: gia }).then(function (r) {
                    Object.keys(S.giaSua).forEach(function (k) { var g = S.giaGoc[k]; g.DonGia = S.giaSua[k]; g.MucCong = g.Kl ? g.DonGia * g.DonVi : g.DonGia; g.NgayApDung = r.NgayApDung; });
                    S.giaSua = {};
                    bao(true, "Đã đổi " + (r.SoGia || 0) + " đơn giá từ " + vn(r.NgayApDung) + " · tính lại " + (r.SoDongTinhLai || 0) + " dòng đã chấm (tháng đã chốt / duyệt giữ giá cũ)");
                    nutG.html("<i class='fas fa-save' aria-hidden='true'></i>Lưu <span id='slnSoSua'></span>");
                    if (bangSua().length) luu(); else tai(true);
                }, function (m) { bao(false, m); nutG.html("<i class='fas fa-save' aria-hidden='true'></i>Lưu <span id='slnSoSua'></span>"); capNhatChan(); });
            });
            return;
        }
        var sai = dsLoi(); if (sai.length) { if (tuDong) return; bao(false, "Còn " + sai.length + " ô tô đỏ: " + loiO(sai[0]) + " — sửa trước khi lưu"); return; }
        var boSung = 0, soPs = 0;   // 06/12: chủ dự án — chưa phân công thì không cho chấm (SP chặn 51473)
        var nut = S.$.find("[data-sln='luu']").prop("disabled", true).html("<i class='fas fa-spinner fa-spin'></i>Đang lưu…");
        // 07/12 Đợt 3: qua hàng đợi offline dùng chung (sb-chamnhanh.js) — mất mạng thì cất trên máy, tự gửi khi có mạng
        var hd = window.SBChamNhanh && SBChamNhanh.hangDoi, duG = { DuAnId: S.duAn, BoSungPhanCong: boSung, Dong: sua.map(dongGui) };
        var tenDa = (duAnDangChon() || {}).MaDuAn || "dự án";
        (hd ? hd.gui(API + "ghi", duG, "Sản lượng " + tenDa + " · " + sua.length + " ô", S.taiLuc) : api("ghi", duG))
            .then(function (r) {
                if (r && r.XepHang) {
                    if (tuDong) { sua.forEach(function (x) { x.goc = $.extend({}, x.gt); x.ndGoc = x.nd; }); ve(); baoTuLuu("đã lưu trên máy (mất mạng)"); return; }
                    bao(true, "Mất mạng — " + sua.length + " ô đã lưu trên máy, có mạng sẽ tự gửi (nút «chờ gửi» góc dưới). Ô vẫn giữ số vừa nhập.");
                    sua.forEach(function (x) { x.goc = $.extend({}, x.gt); x.ndGoc = x.nd; }); ve(); return;
                }
                if (r && r.Trung) { if (tuDong) { capNhatChan(); return; } bao(true, "Các ô này đã được ghi trước đó."); tai(true); return; }
                mungDinhMuc(sua);   // 10/12: có người vừa đạt 100% định mức sản lượng ngày → mừng (trước khi goc = gt)
                sua.forEach(function (x) { x.goc = $.extend({}, x.gt); x.ndGoc = x.nd; });   // để tải lại không hỏi
                if (tuDong) {   // TỰ LƯU: không tải lại lưới (tránh làm phiền), chỉ cập nhật badge + báo nhẹ
                    baoTuLuu("đã tự lưu " + (r.SoDong || 0) + " dòng"); capNhatChan(); return;
                }
                bao(true, "Đã ghi bảng công " + (r.SoDong || 0) + " dòng · " + (r.SoNguoi || 0) + " người · " + tien(r.Tong || 0) +
                    (r.SoBoSung ? " · bổ sung phân công " + r.SoBoSung + " việc phát sinh" : (soPs && !boSung ? " · " + soPs + " ô việc phát sinh chưa bổ sung phân công" : "")));
                tai(true);
                var g = $("#gridChamCong").data("kendoGrid"); if (g) try { g.dataSource.read(); } catch (e) { }
            }, function (m) { if (!tuDong) bao(false, m); })
            .always(function () { nut.html("<i class='fas fa-save' aria-hidden='true'></i>Lưu <span id='slnSoSua'></span>"); capNhatChan(); });
    }

    /* 10/12/2026 hiệu ứng vi mô (chủ dự án duyệt): «đạt 100% định mức sản lượng ngày» = trong một ngày, một người có
       Σ (KL + OT KL) ÷ định mức một công (DonVi của mức công người đó) ≥ 1 trên các việc tính theo khối lượng
       (bỏ việc theo giờ / chi phí khác / khoán chung). Chỉ mừng khi vừa vượt ngưỡng nhờ lần lưu này; 1 lần / người / ngày / máy. */
    function tyLeDinhMuc(ns, ngay, goc) {
        var t = 0;
        (S.cot || []).forEach(function (c) {
            if (theoGio(c) || laCp(c) || laKhoan(c.CongViecId)) return;
            var x = S.o[key(ns, ngay, c.CongViecId)]; if (!x) return;
            var v = (goc ? x.goc : x.gt) || {}, q = (+v.KLuong || 0) + (+v.OT_KLuong || 0);
            var g = S.giaGoc && S.giaGoc[kGia(ns, c.CongViecId)], dv = g ? +g.DonVi || 0 : 0;
            if (q > 0 && dv > 0) t += q / dv;
        });
        return t;
    }
    function mungDinhMuc(sua) {
        if (!window.SBHieuUng || !S || !S.cot) return;
        var da = {}, dat = [];
        (sua || []).forEach(function (x) {
            var k = lo(x.ns) + "|" + x.ngay; if (da[k]) return; da[k] = 1;
            if (tyLeDinhMuc(x.ns, x.ngay) >= 1 && tyLeDinhMuc(x.ns, x.ngay, true) < 1) dat.push(x);
        });
        if (!dat.length) return;
        var x = dat[0], ri = -1;
        (S.hang || []).some(function (h, i) { if (lo(h.ns) === lo(x.ns) && h.ngay === x.ngay) { ri = i; return true; } return false; });
        var ten = ri >= 0 ? $.trim(S.$.find("tr[data-hang='" + ri + "'] .ng .t").first().text()) : "";
        SBHieuUng.mung("sanluong", (dat.length > 1 ? dat.length + " người" : (ten || "Người lao động")) + " đã đạt 100% định mức sản lượng ngày " + vn(x.ngay) + ".",
            { khoa: dat.map(function (y) { return lo(y.ns) + y.ngay; }).join(",").slice(0, 120) });
    }

    /* 08/12: TỰ LƯU (auto-save) — chủ dự án «ít thao tác», không mất số đã nhập.
       Chỉ lưu khi SẠCH: có thay đổi, không đổi đơn giá (cần xác nhận), không thiếu nội dung khoán, không ô đỏ, không đang gõ dở.
       Lưu IM LẶNG qua luu(true): không hộp thoại, không tải lại lưới. Hẹn 4s sau lần sửa cuối + lưu khi rời trang / ẩn tab. */
    function baoTuLuu(txt) {
        var el = S.$ && S.$.find("#slnTuLuu"); if (!el || !el.length) return;
        var g = new Date();
        el.text("✓ " + txt + " · " + ("0" + g.getHours()).slice(-2) + ":" + ("0" + g.getMinutes()).slice(-2)).stop(true, true).css("opacity", 1).delay(4000).animate({ opacity: 0 }, 600);
    }
    function dangGoDo() {   // đang gõ dở trong một ô (chữ chưa chốt) → hoãn tự lưu
        var a = document.activeElement;
        return !!(a && a.tagName === "INPUT" && S.$ && S.$[0] && S.$[0].contains(a) && $(a).closest("td.o").length && a.value !== a.getAttribute("data-truoc"));
    }
    function tuLuu() {
        if (!S || !S.ds || chiXem()) return;
        if (S.$.find("[data-sln='luu']").prop("disabled")) return;   // đang lưu / không có gì sửa / còn ô đỏ (nút đã phản ánh)
        if (dangGoDo()) { henTuLuu(); return; }                      // đang gõ → hoãn lại
        if (!bangSua().length || giaGui().length) return;            // đổi đơn giá → để người dùng bấm Lưu (có xác nhận)
        if (bangSua().some(function (x) { return laKhoan(x.cv) && x.gt.KLuong && !x.SoDong && !x.nd; })) return;  // thiếu nội dung khoán → cần hỏi
        if (dsLoi().length) return;
        luu(true);
    }
    function henTuLuu() { if (!S) return; clearTimeout(S.hTuLuu); S.hTuLuu = setTimeout(tuLuu, 4000); }
    $(document).on("visibilitychange.slntuluu", function () { if (document.hidden && S) { clearTimeout(S.hTuLuu); tuLuu(); } });
    $(w).on("pagehide.slntuluu", function () { if (S) { clearTimeout(S.hTuLuu); tuLuu(); } });

    /* =============================== PHÂN CÔNG NGƯỜI CHẤM =============================== */
    /* 06/12: cập nhật theo file sản lượng có sẵn (BM12 .xlsm) — module sb-sl-capnhatfile.js nạp khi bấm */
    function moCapNhatFile() {
        var da = S.$.find("#slnDuAn").val();
        if (!da) { bao(false, "Chọn dự án trước khi cập nhật theo file."); return; }
        var n = S.ds ? bangSua().length : 0;
        (n ? hoi("Cập nhật theo file", "Có " + n + " ô chưa lưu — sau khi cập nhật theo file, lưới sẽ tải lại và bỏ các thay đổi này. Tiếp tục?", "Tiếp tục") : $.Deferred().resolve().promise()).then(function () {
            (w.SBSlCapNhatFile ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-sl-capnhatfile.js?v=1112m6", dataType: "script", cache: true })).then(function () {
                if (!S || !w.SBSlCapNhatFile) return;
                var d = duAnDangChon();
                w.SBSlCapNhatFile.mo({
                    duAnId: da, tenDuAn: d ? (d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "") : "", cha: S.$.find(".sln")[0],
                    sau: function (r) {
                        if (!S) return;
                        if (r && r.tuNgay && !r.giuMo) { S.$.find("#slnTu").val(r.tuNgay); S.$.find("#slnDen").val(r.denNgay); }
                        tai(true);
                        var g = $("#gridChamCong").data("kendoGrid"); if (g) try { g.dataSource.read(); } catch (e) { }
                        // 06/12: tự phát hiện sai sót sau khi ghi hàng loạt
                        api("ss-kiem", { DuAnId: da, Loc: "mo" }).then(function (x) {
                            var n = +(x && x.SoMo) || 0; datDemSs(n);
                            if (n) bao(false, "Phát hiện " + n + " sai sót chấm công – chi phí ở dự án này — bấm «Sai sót» để khắc phục hoặc giải trình.");
                        });
                    }
                });
            }, function () { bao(false, "Không tải được chức năng cập nhật theo file."); });
        });
    }
    /* 06/12: SAI SÓT chấm công ↔ chi phí — huy hiệu đọc bảng CL_SAISOT (không quét khi mở); hộp sb-sl-saisot.js nạp khi bấm */
    function datDemSs(n) {
        if (!S) return;
        S.$.find("#slnDemSs").text(n || "").prop("hidden", !n); S.$.find(".sln-ss").toggleClass("co", !!n);   // «co»: khung nhúng chỉ hiện nút Sai sót khi có sai sót
        S.$.find(".sln-ss").toggleClass("co", !!n).attr("title", n ? n + " sai sót chấm công – chi phí cần khắc phục / giải trình" : "Sai sót chấm công – chi phí: tự phát hiện, khắc phục hoặc giải trình");
    }
    function demSaiSot() {
        var da = S && S.$.find("#slnDuAn").val();
        if (!da) { datDemSs(0); return; }
        api("ss-ds", { DuAnId: da, Loc: "mo" }).then(function (r) { if (S && S.$.find("#slnDuAn").val() === da) datDemSs(+(r && r.SoMo) || 0); }, function () { datDemSs(0); });
    }
    /* 07/12/2026 — XUẤT THEO MẪU «Bảng chấm công cộng tác viên dự án» (Google Sheet vận hành dự án chỉnh lý, vd Vũng Tàu):
       sheet «chấm công Tmm» (người × ngày, nhóm theo tổ, Công CB / Công OT, việc giao, khối lượng đạt, giờ ngoài 8h + ngày CN) ·
       «TT NHAN SU» (đúng cột mẫu; hồ sơ chỉ người có quyền nhập dự án) · «KHOI LUONG» (khối tài liệu + kế hoạch ↔ đạt trong tháng).
       Nguồn: lệnh «ds» (cùng lưới nhập) + «mau» (sp_CL_SANLUONG_NHANH, chỉ đọc). Ô ngày: 8 giờ = 1 · 4 giờ = 1/2 · khác = «3h30p» · OT = «+2h». */
    function xuatMau() {
        var da = S && S.$.find("#slnDuAn").val();
        if (!da) { bao(false, "Chọn dự án trước."); return; }
        // 12/12/2026: có bộ xuất theo mẫu chung (sb-bmchamcong.js) → mở cửa sổ chọn mẫu BMChamCong_BM1…BM4, chọn sẵn BM1 (mẫu này); không có thì xuất như cũ bên dưới
        if (!w.SBBmChamCong && !xuatMau.dangNap && !xuatMau.daThu) {   // màn chưa nạp bộ xuất (vd. popup dự án) → nạp khi bấm
            xuatMau.dangNap = 1;
            $.ajax({ url: "/js/sb-bmchamcong.js?v=1212bm2", dataType: "script", cache: true }).always(function () { xuatMau.dangNap = 0; xuatMau.daThu = 1; xuatMau(); });
            return;
        }
        if (w.SBBmChamCong) {
            var t1 = S.$.find("#slnTu").val() || homNay(), d1 = duAnDangChon();
            w.SBBmChamCong.mo({ duAnId: da, tenDuAn: d1 ? (d1.MaDuAn ? d1.MaDuAn + " — " : "") + (d1.TenDuAn || "") : "", tuNgay: t1.slice(0, 7) + "-01",
                denNgay: t1.slice(0, 7) + "-" + ("0" + new Date(+t1.slice(0, 4), +t1.slice(5, 7), 0).getDate()).slice(-2), chon: ["BM1"] });
            return;
        }
        if (!w.kendo || !kendo.ooxml) { bao(false, "Chưa nạp bộ xuất Excel."); return; }
        var t0 = S.$.find("#slnTu").val() || homNay(), y = +t0.slice(0, 4), m = +t0.slice(5, 7);
        var tu = t0.slice(0, 7) + "-01", soNgay = new Date(y, m, 0).getDate(), den = t0.slice(0, 7) + "-" + ("0" + soNgay).slice(-2), mm = ("0" + m).slice(-2);
        var $b = S.$.find("[data-sln='xuatmau']").prop("disabled", true);
        $.when(api("ds", { DuAnId: da, TuNgay: tu, DenNgay: den }), api("mau", { DuAnId: da, TuNgay: tu, DenNgay: den })).then(function (ds, mau) {
            var nguoi = (mau && mau.Nguoi) || [], cv = {}, o = {};
            (ds.CongViec || []).forEach(function (c) { cv[lo(c.CongViecId)] = c; });
            (ds.O || []).forEach(function (x) {
                var k = lo(x.NhanSuId); (o[k] = o[k] || []).push(x);
            });
            var B = { color: "#9aa5b5", size: 1 }, vien = { borderTop: B, borderBottom: B, borderLeft: B, borderRight: B };
            var c0 = function (v, x) { return $.extend({ value: v == null ? "" : v, fontSize: 10 }, x || {}); };
            var c_ = function (v, x) { return $.extend({ value: v == null ? "" : v, fontSize: 10, verticalAlign: "center" }, vien, x || {}); };
            var dau = { bold: true, background: "#dbe5f1", textAlign: "center", wrap: true };
            var gioChu = function (g) { var h = Math.floor(g + 1e-9), p = Math.round((g - h) * 60); return h + "h" + (p ? p + "p" : ""); };
            var oNgay = function (g, ot) {
                var v = g ? (Math.abs(g - 8) < 0.01 ? 1 : Math.abs(g - 4) < 0.01 ? "1/2" : gioChu(g)) : "";
                if (ot) v = (v === "" ? "" : v + " ") + "+" + gioChu(ot);
                return v;
            };
            var thu = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
            /* ---- sheet 1: chấm công tháng ---- */
            var nc = 4 + soNgay + 6, rows = [];
            rows.push({ cells: [c0("BẢNG CHẤM CÔNG CỘNG TÁC VIÊN DỰ ÁN " + String(((mau.DuAn || {}).TenDuAn) || "").toUpperCase() + " - THÁNG " + mm + "/" + y, { colSpan: nc, bold: true, fontSize: 13, textAlign: "center" })], height: 26 });
            var h1 = [c_("STT", $.extend({ rowSpan: 2 }, dau)), c_("Họ và tên", $.extend({ rowSpan: 2 }, dau)), c_("Tổng công T" + m, $.extend({ colSpan: 2 }, dau))], h2 = [c_("Công CB", dau), c_("Công OT", dau)];
            for (var d = 1; d <= soNgay; d++) { var dt = new Date(y, m - 1, d); h1.push(c_(("0" + d).slice(-2) + "/" + mm, $.extend({}, dau, dt.getDay() === 0 ? { background: "#fde2e2" } : {}))); h2.push(c_(thu[dt.getDay()], $.extend({}, dau, dt.getDay() === 0 ? { background: "#fde2e2" } : {}))); }
            ["Nội dung công việc giao", "K.lượng giao", "Khối lượng đạt", "Giờ công thêm giờ ngoài 8h/ngày hoặc ngày CN", "Năng suất vượt", "Ghi chú"].forEach(function (t) { h1.push(c_(t, $.extend({ rowSpan: 2 }, dau))); });
            rows.push({ cells: h1, height: 42 }); rows.push({ cells: h2 });
            var to = {}, dsTo = []; nguoi.forEach(function (n) { var k = n.TenTo || ""; if (!to[k]) { to[k] = []; dsTo.push(k); } to[k].push(n); });
            var tong = { cb: 0, ot: 0, ng: {} }, ngd = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; };
            dsTo.forEach(function (k) {
                if (dsTo.length > 1) rows.push({ cells: [c_(""), c_("Nhóm " + (k || "chưa phân tổ"), { bold: true, colSpan: nc - 1, background: "#f2f5f9" })] });
                to[k].forEach(function (n, i) {
                    var ds1 = o[lo(n.NhanSuId)] || [], ng = {}, viec = {}, kl = {}, gioNgoai = 0, cb = 0, ot = 0;
                    ds1.forEach(function (x) {
                        var dd = +x.Ngay.slice(8, 10), g = +x.TGian || 0, t = +x.OT_TGian || 0;
                        ng[dd] = ng[dd] || { g: 0, ot: 0 }; ng[dd].g += g; ng[dd].ot += t; cb += g; ot += t;
                        var c = cv[lo(x.CongViecId)] || {}; if (c.TenGoi) viec[c.TenGoi] = 1;
                        var q = (+x.KLuong || 0) + (+x.OT_KLuong || 0); if (q && !c.TheoGio && !c.ChiPhi) { var dv = c.DonVi || ""; kl[dv] = (kl[dv] || 0) + q; }
                    });
                    var r = [c_(i + 1, { textAlign: "center" }), c_(n.HoTen + (n.VaiTro ? " (" + n.VaiTro + ")" : ""), { bold: !!n.VaiTro }), c_(Math.round(cb / 8 * 100) / 100 || "", { format: "0.##" }), c_(Math.round(ot / 8 * 100) / 100 || "", { format: "0.##" })];
                    for (var d = 1; d <= soNgay; d++) {
                        var z = ng[d], cn = new Date(y, m - 1, d).getDay() === 0;
                        if (z && cn) gioNgoai += z.g; if (z) gioNgoai += z.ot;
                        if (z) { tong.ng[d] = (tong.ng[d] || 0) + z.g / 8; }
                        r.push(c_(z ? oNgay(z.g, z.ot) : "", $.extend({ textAlign: "center" }, cn ? { background: "#fdeeee" } : {})));
                    }
                    var gc = []; if (n.NgayVao && n.NgayVao.slice(0, 7) === t0.slice(0, 7)) gc.push("Vào " + ngd(n.NgayVao)); if (n.NgayRa && n.NgayRa <= den) gc.push("Nghỉ từ " + ngd(cong(n.NgayRa, 1)));
                    r.push(c_(Object.keys(viec).join("; "), { wrap: true }), c_(""), c_(Object.keys(kl).map(function (dv) { return so(kl[dv]) + (dv ? " " + dv : ""); }).join("; ")),
                           c_(gioNgoai ? Math.round(gioNgoai * 100) / 100 : "", { format: "0.##" }), c_(""), c_(gc.join(" · "), { wrap: true }));
                    tong.cb += cb / 8; tong.ot += ot / 8; rows.push({ cells: r });
                });
            });
            var rt = [c_(""), c_("Tổng cộng", { bold: true }), c_(Math.round(tong.cb * 100) / 100, { bold: true, format: "0.##" }), c_(Math.round(tong.ot * 100) / 100, { bold: true, format: "0.##" })];
            for (var d2 = 1; d2 <= soNgay; d2++) rt.push(c_(tong.ng[d2] ? Math.round(tong.ng[d2] * 100) / 100 : "", { bold: true, textAlign: "center", format: "0.##" }));
            for (var e = 0; e < 6; e++) rt.push(c_(""));
            rows.push({ cells: rt });
            rows.push({ cells: [c0("Ô ngày: 1 = đủ 8 giờ · 1/2 = 4 giờ · 3h30p = số giờ làm · «+2h» = giờ làm thêm (OT). Công = giờ ÷ 8. Nguồn: chấm công dự án trên SmartBee, xuất " + kendo.toString(new Date(), "HH:mm dd/MM/yyyy") + ".", { colSpan: nc, italic: true })] });
            var cols1 = [{ width: 36 }, { width: 190 }, { width: 56 }, { width: 56 }];
            for (var d3 = 0; d3 < soNgay; d3++) cols1.push({ width: 44 });
            cols1.push({ width: 200 }, { width: 70 }, { width: 90 }, { width: 110 }, { width: 70 }, { width: 160 });
            /* ---- sheet 2: TT NHAN SU (đúng cột mẫu) ---- */
            var hs = mau.CoHoSo, nd = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; };
            var cot2 = ["STT", "Ngày vào", "Mã ctv", "HỌ VÀ LÓT", "TÊN", "NGÀY SINH\n(Định dạng dd/mm/yyyy)", "SỐ CCCD\n(Nhập chính xác số CCCD)", "NGÀY CẤP\n(Định dạng dd/mm/yyyy)", "NƠI CẤP CCCD\n(Nhập thông tin từ mặt sau CCCD)",
                        "Chụp CCCD mặt trước", "Chụp CCCD mặt sau", "Đã ký Thỏa thuận bảo mật thông tin chưa ?", "SĐT\n(Nhập đầy đủ số 0 phía trước)", "EMAIL/ địa chỉ", "SỐ TÀI KHOẢN\n(Nhập chính xác STK)",
                        "NGƯỜI THỤ HƯỞNG\n(Nhập chữ in hoa, không dấu)", "TÊN NGÂN HÀNG", "CHI NHÁNH NGÂN HÀNG", "GHI CHÚ\n(Tất cả ghi chú chỉ điền duy nhất vào cột này)"];
            var rows2 = [{ cells: cot2.map(function (t) { return c_(t, dau); }), height: 54 }];
            nguoi.forEach(function (n, i) {
                var ht = String(n.HoTen || "").trim(), cat = ht.lastIndexOf(" "), anh = +n.SoAnhCCCD || 0;
                var gc = [n.TenTo ? "Nhóm " + n.TenTo : "", n.VaiTro || "", n.NgayRa ? "Nghỉ từ " + nd(cong(n.NgayRa, 1)) : "", n.GhiChu || ""].filter(Boolean).join(" · ");
                rows2.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(nd(n.NgayVao)), c_(n.MaNhanSu || ""), c_(cat > 0 ? ht.slice(0, cat) : ""), c_(cat > 0 ? ht.slice(cat + 1) : ht),
                    c_(nd(n.NgaySinh)), c_(n.CCCD || ""), c_(nd(n.NgayCap)), c_(n.NoiCap || ""), c_(anh ? "Đã có (" + anh + " ảnh)" : ""), c_(anh > 1 ? "Đã có" : ""), c_(""),
                    c_(n.SoDienThoai || ""), c_(n.Email || ""), c_(n.SoTaiKhoan || ""), c_(n.ChuTaiKhoan || ""), c_(n.NganHang || ""), c_(n.ChiNhanh || ""), c_(gc, { wrap: true })] });
            });
            if (!hs) rows2.push({ cells: [c_("Bạn chỉ có quyền xem dự án — các cột hồ sơ (CCCD, SĐT, tài khoản) để trống.", { colSpan: cot2.length, italic: true })] });
            /* ---- sheet 3: khối lượng ---- */
            var rows3 = [], klT = {};
            (ds.O || []).forEach(function (x) { var k = lo(x.CongViecId); klT[k] = klT[k] || { kl: 0, g: 0 }; klT[k].kl += (+x.KLuong || 0) + (+x.OT_KLuong || 0); klT[k].g += (+x.TGian || 0) + (+x.OT_TGian || 0); });
            if ((mau.KhoiLuong || []).length) {
                rows3.push({ cells: [c0("KHỐI LƯỢNG TÀI LIỆU CẦN HOÀN THIỆN (mét)", { colSpan: 8, bold: true })] });
                rows3.push({ cells: ["STT", "Khối tài liệu", "ĐVT KH (mét)", "TL trần / kiểm tra trước (mét)", "Phụ lục điều chỉnh", "Hồ sơ loại", "Còn lại (mét)", "Ghi chú"].map(function (t) { return c_(t, dau); }), height: 36 });
                var s3 = { m: 0, t: 0 };
                mau.KhoiLuong.forEach(function (k, i) {
                    var con = k.KiemTraMoi != null ? (+k.KiemTraMoi || 0) - (+k.HoSoLoai || 0) : ""; s3.m += +k.KiemTraMoi || 0; s3.t += +k.KiemTraTruoc || 0;
                    rows3.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(k.DiaBan), c_(k.KiemTraMoi, { format: "0.##" }), c_(k.KiemTraTruoc, { format: "0.##" }), c_(k.PhuLucDieuChinh, { format: "0.##" }), c_(k.HoSoLoai, { format: "0.##" }), c_(con, { format: "0.##" }), c_(k.GhiChu || "", { wrap: true })] });
                });
                rows3.push({ cells: [c_(""), c_("Tổng cộng", { bold: true }), c_(Math.round(s3.m * 100) / 100, { bold: true }), c_(Math.round(s3.t * 100) / 100, { bold: true }), c_(""), c_(""), c_(""), c_("")] });
                rows3.push({ cells: [c0("")] });
            }
            rows3.push({ cells: [c0("KẾ HOẠCH ↔ ĐẠT THÁNG " + mm + "/" + y + " THEO CÔNG VIỆC", { colSpan: 8, bold: true })] });
            rows3.push({ cells: ["STT", "Nội dung chi phí (kế hoạch)", "Công việc", "ĐVT", "Số lượng kế hoạch", "Khối lượng đạt trong tháng", "Giờ công trong tháng", "Công (giờ ÷ 8)"].map(function (t) { return c_(t, dau); }), height: 36 });
            (mau.KeHoach || []).forEach(function (k, i) {
                var z = klT[lo(k.CongViecId)] || { kl: 0, g: 0 };
                rows3.push({ cells: [c_(i + 1, { textAlign: "center" }), c_(k.NoiDungChi), c_(k.CongViec), c_(k.DVT || ""), c_(k.SoLuong, { format: "#,##0.##" }), c_(z.kl || "", { format: "#,##0.##" }), c_(z.g || "", { format: "#,##0.##" }), c_(z.g ? Math.round(z.g / 8 * 100) / 100 : "", { format: "0.##" })] });
            });
            var wb = new kendo.ooxml.Workbook({ sheets: [
                { title: "cham cong T" + m, columns: cols1, rows: rows, freezePane: { rowSplit: 3, colSplit: 2 } },
                { title: "TT NHAN SU", columns: [36, 80, 110, 120, 70, 90, 110, 90, 120, 110, 110, 110, 100, 150, 120, 160, 110, 120, 220].map(function (x) { return { width: x }; }), rows: rows2, freezePane: { rowSplit: 1 } },
                { title: "KHOI LUONG", columns: [36, 260, 150, 70, 100, 110, 100, 200].map(function (x) { return { width: x }; }), rows: rows3 }] });
            var ten = String((mau.DuAn || {}).MaDuAn || "DuAn").replace(/[^\w.-]+/g, "_");
            kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "BangChamCongCTV_" + ten + "_T" + mm + "-" + y + ".xlsx" });
            bao(true, "Đã xuất bảng chấm công T" + m + "/" + y + " theo mẫu (" + nguoi.length + " người).");
        }, function (msg) { bao(false, msg); }).always(function () { $b.prop("disabled", false); });
    }
    function moSaiSot(tuChuong) {
        if (!S) return;
        (w.SBSlSaiSot ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-sl-saisot.js?v=1212tt", dataType: "script", cache: true })).then(function () {
            if (!S || !w.SBSlSaiSot) return;
            var d = duAnDangChon();
            w.SBSlSaiSot.mo({
                duAnId: S.$.find("#slnDuAn").val() || "", uuTienCoSaiSot: tuChuong === true, tenDuAn: d ? (d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "") : "", cha: S.$.find(".sln")[0],
                sau: function (r) {
                    if (!S) return;
                    demSaiSot();
                    if (r && r.doi && S.tab === "sl" && S.ds && !nSua()) tai(true);   // khắc phục có thể đổi thành tiền → tải lại lưới khi không có ô chưa lưu
                },
                moNgay: function (ngay, duAnId, den) {   // 07/12: «Mở ngày» ở ô thiếu thành tiền → lưới sản lượng đúng ngày đó
                    if (!S || !ngay) return;
                    if (duAnId && S.$.find("#slnDuAn").val() !== duAnId) S.$.find("#slnDuAn").val(duAnId).trigger("change");
                    if (S.tab !== "sl") chuyenTab("sl");
                    S.$.find("#slnTu").val(ngay); S.$.find("#slnDen").val(den || ngay);
                    tai();
                }
            });
        }, function () { bao(false, "Không tải được chức năng sai sót."); });
    }
    /* «So với kế hoạch» nhúng: đóng → hiện lại đúng tab đang chọn */
    function dongKh() {
        var $p = S && S.$ && S.$.find(".sln-ssk"); if (!$p || !$p.length) return false;
        $p.remove(); w.removeEventListener("keydown", escKh, true);
        S.$.find("[data-sln='kh']").removeClass("on").attr("aria-pressed", "false");
        S.$.find(".sln-p").each(function () { this.hidden = this.getAttribute("data-p") !== (S.tab || "sl"); });
        return true;
    }
    function escKh(e) {   // pha capture: Esc chỉ đóng phần so sánh, không đóng cả cửa sổ nhập
        if (e.key !== "Escape" || !S || !S.$ || !S.$.find(".sln-ssk").length) return;
        if ($(".k-window:visible,.modal.show,.swal2-container,.khdt-nen,.sln-hopnen:visible,.sbx-nen:visible").length) return;
        e.stopPropagation(); e.preventDefault(); dongKh();
    }
    function chuyenTab(t) {
        dongKh();
        S.tab = t;
        S.$.find(".sln-tab button").each(function () { $(this).toggleClass("on", this.getAttribute("data-tab") === t).attr("aria-selected", this.getAttribute("data-tab") === t); });
        S.$.find(".sln-p").each(function () { this.hidden = this.getAttribute("data-p") !== t; });
        S.$.find(".sln").toggleClass("pc", t === "pc");
        if (t === "pc" && S.$.find("#slnDuAn").val() && (!S.pc || S.pc.duAn !== S.$.find("#slnDuAn").val())) taiPc();
        if (t === "sl" && S.pcDoi) { S.pcDoi = false; if (S.$.find("#slnDuAn").val()) tai(); }
    }
    function taiPc() {
        var da = S.$.find("#slnDuAn").val(), ng = S.$.find("#slnPcNgay").val() || homNay();
        var than = S.$.find("#slnPcThan");
        if (!da) { than.html("<div class='sln-trong'>Chọn dự án để xem phân công người chấm.</div>"); return; }
        than.html("<div class='sln-trong'><i class='fas fa-spinner fa-spin mr-2'></i>Đang tải…</div>");
        api("pc-ds", { DuAnId: da, Ngay: ng }).then(function (d) {
            S.pc = { duAn: da, ds: d, chon: {} };
            var to = S.$.find("#slnPcTo"), giu = to.val();
            to.html("<option value=''>Mọi tổ</option>" + (d.Tos || []).map(function (t) { return "<option value='" + t.ToId + "'>" + esc(t.TenTo) + "</option>"; }).join("") +
                ((d.NguoiLd || []).some(function (n) { return !n.ToId; }) ? "<option value='-'>(Chưa có tổ)</option>" : "")).val(giu || "");
            var nc = S.$.find("#slnPcNc"), giuNc = nc.val();
            nc.html("<option value=''>— Chọn người chấm —</option>" + (d.UngVien || []).map(function (u) { return "<option value='" + u.NhanSuId + "'>" + esc(u.HoTen + (u.MaNhanSu ? " · " + u.MaNhanSu : "") + (u.Nguon ? " — " + u.Nguon : "")) + "</option>"; }).join("")).val(giuNc || "");
            if (!S.$.find("#slnPcTu").val()) S.$.find("#slnPcTu").val(ng);
            var chua = (d.NguoiLd || []).filter(function (n) { return n.CoTrongDuAn && !n.NguoiChamId; }).length;
            S.$.find("#slnDemChua").text(chua).prop("hidden", !chua).attr("title", chua + " người lao động chưa có người chấm");
            vePc();
        }, function (m) { than.html("<div class='sln-trong'>" + esc(m) + "</div>"); });
    }
    function locPc() {
        var to = S.$.find("#slnPcTo").val(), tim = lo($.trim(S.$.find("#slnPcTim").val())), chua = S.$.find("#slnPcChua").prop("checked");
        return (S.pc.ds.NguoiLd || []).filter(function (n) {
            if (to === "-" ? !!n.ToId : (to && lo(n.ToId) !== lo(to))) return false;
            if (chua && n.NguoiChamId) return false;
            if (tim && (lo(n.HoTen) + " " + lo(n.MaNhanSu) + " " + lo(n.TenNguoiCham)).indexOf(tim) < 0) return false;
            return true;
        });
    }
    function vePc() {
        if (!S.pc) return;
        var ds = locPc(), than = S.$.find("#slnPcThan"), sx = (S.pc.ds.Quyen & 2) === 0;
        if (!ds.length) { than.html("<div class='sln-trong'>" + ((S.pc.ds.NguoiLd || []).length ? "Không có người lao động khớp bộ lọc." : "Dự án chưa có người lao động tại ngày này.") + "</div>"); capNhatPc(); return; }
        var tatCa = ds.every(function (n) { return S.pc.chon[lo(n.NhanSuId)]; });
        var h = ["<table class='sln-pcb'><thead><tr><th class='ck'><input type='checkbox' data-pcall" + (tatCa ? " checked" : "") + (sx ? " disabled" : "") + " aria-label='Chọn cả danh sách đang lọc'></th>" +
            "<th>Người lao động</th><th class='an-dt'>Tổ</th><th>Người chấm</th><th class='an-dt'>Thời gian</th></tr></thead><tbody>"];
        ds.forEach(function (n) {
            var c = !!S.pc.chon[lo(n.NhanSuId)];
            var tg = n.NguoiChamId ? vn(n.TuNgay) + " → " + (n.DenNgay ? vn(n.DenNgay) : "…") : "";
            h.push("<tr class='" + (c ? "chon" : "") + "' data-pcns='" + n.NhanSuId + "'><td class='ck'><input type='checkbox'" + (c ? " checked" : "") + (sx ? " disabled" : "") + " aria-label='Chọn " + esc(n.HoTen) + "'></td>" +
                "<td><span class='t'>" + esc(n.HoTen) + "</span><span class='p'>" + esc(n.MaNhanSu || "") + (n.CoTrongDuAn ? "" : " · <span class='chua'>không còn trong nhân lực</span>") +
                "<span class='d-md-none'>" + (n.TenTo ? " · " + esc(n.TenTo) : "") + "</span></span></td>" +
                "<td class='an-dt'>" + (n.TenTo ? "<span class='the'>" + esc(n.TenTo) + "</span>" : "<span class='p'>—</span>") + "</td>" +
                "<td>" + (n.NguoiChamId ? "<b>" + esc(n.TenNguoiCham || "") + "</b><span class='p d-md-none'>" + esc(tg) + "</span>" : "<span class='chua'>Chưa có người chấm</span>") +
                (n.SoSau ? "<span class='p'>+" + n.SoSau + " phân công sau ngày này</span>" : "") + "</td>" +
                "<td class='an-dt'>" + esc(tg) + "</td></tr>");
        });
        h.push("</tbody></table>");
        than.html(h.join(""));
        capNhatPc();
    }
    function soChonPc() { return S.pc ? Object.keys(S.pc.chon).filter(function (k) { return S.pc.chon[k]; }) : []; }
    function capNhatPc() {
        var n = soChonPc().length, sx = !S.pc || (S.pc.ds.Quyen & 2) === 0;
        S.$.find("#slnPcSo").text(n ? n + " người" : "");
        S.$.find("[data-pc='gan']").prop("disabled", sx || !n);
        S.$.find("[data-pc='bo']").prop("disabled", sx || !n);
        S.$.find("[data-pc='chep']").prop("disabled", sx || !S.pc);
        S.$.find(".sln-pc-gan").toggle(!sx);
    }
    function ganPc() {
        var ids = soChonPc(), nc = S.$.find("#slnPcNc").val(), tu = S.$.find("#slnPcTu").val(), den = S.$.find("#slnPcDen").val();
        if (!ids.length) { bao(false, "Tích chọn người lao động."); return; }
        if (!nc) { bao(false, "Chọn người chấm."); return; }
        if (!tu) { bao(false, "Chọn từ ngày."); return; }
        var tenNc = S.$.find("#slnPcNc option:selected").text().split(" — ")[0];
        var coCu = (S.pc.ds.NguoiLd || []).filter(function (n) { return S.pc.chon[lo(n.NhanSuId)] && n.NguoiChamId && lo(n.NguoiChamId) !== lo(nc); }).length;
        hoi("Giao người chấm", "Giao " + ids.length + " người lao động cho " + tenNc + " từ " + vn(tu) + (den ? " đến " + vn(den) : " (đến khi thôi)") + "." +
            (coCu ? " " + coCu + " người đang có người chấm khác — phân công cũ sẽ kết thúc trước ngày " + vn(tu) + "." : "") + " Có thể phục hồi ở «Lịch sử».", "Giao")
            .then(function () {
                return api("pc-gan", { DuAnId: S.pc.duAn, NguoiChamId: nc, NhanSuIds: ids, TuNgay: tu, DenNgay: den || null, GhiChu: $.trim(S.$.find("#slnPcGc").val()) || null });
            }).then(function (r) { bao(true, "Đã giao " + (r.SoGan || 0) + " người cho " + tenNc + (r.SoDoi ? " · điều chỉnh " + r.SoDoi + " phân công cũ" : "")); S.pc.chon = {}; S.pcDoi = true; taiPc(); }, function (m) { if (m) bao(false, m); });
    }
    function boPc() {
        var ids = soChonPc(), tu = S.$.find("#slnPcTu").val() || homNay();
        if (!ids.length) return;
        hoi("Thôi phân công người chấm", "Thôi phân công người chấm cho " + ids.length + " người lao động từ ngày " + vn(tu) + " (phân công trước ngày này giữ nguyên). Có thể phục hồi ở «Lịch sử».", "Thôi phân công")
            .then(function () { return api("pc-bo", { DuAnId: S.pc.duAn, NhanSuIds: ids, Ngay: tu }); })
            .then(function (r) { bao(true, "Đã thôi " + (r.SoDoi || 0) + " phân công"); S.pc.chon = {}; S.pcDoi = true; taiPc(); }, function (m) { if (m) bao(false, m); });
    }
    function chepPc() {
        var ng = S.$.find("#slnPcNgay").val() || homNay();
        var dsDa = (S.dsDuAn || []).filter(function (d) { return !d.PhamVi && (d.Quyen & 2) === 2; });
        var h = "<div>Chép phân công người chấm <b>đang hiệu lực ngày " + vn(ng) + "</b> của dự án đang chọn sang dự án / kỳ khác. Người lao động không có trong nhân lực dự án đích được bỏ qua.</div>" +
            "<div><label for='slnChepDa'>Dự án đích</label><select id='slnChepDa'>" + dsDa.map(function (d) { return "<option value='" + d.Id + "'" + (lo(d.Id) === lo(S.pc.duAn) ? " selected" : "") + ">" + esc((d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "") + (lo(d.Id) === lo(S.pc.duAn) ? " (dự án này — kỳ khác)" : "")) + "</option>"; }).join("") + "</select></div>" +
            "<div class='dong-nd'><div><label for='slnChepTu'>Từ ngày</label><input type='date' id='slnChepTu'></div><div><label for='slnChepDen'>Đến ngày (trống = đến khi thôi)</label><input type='date' id='slnChepDen'></div></div>";
        hop({
            tieuDe: "Chép phân công người chấm", html: h, nut: [{ t: "Huỷ", k: "" }, { t: "Chép", k: "ok", chinh: 1 }],
            kiem: function (k, $n) { if (!$n.find("#slnChepTu").val()) return "Chọn từ ngày."; },
            sau: function ($n) { $n.find("#slnChepTu").val(cong(ng, 1)); }
        }).then(function (k, $n) {
            if (k !== "ok") return;
            api("pc-chep", { DuAnId: S.pc.duAn, Ngay: ng, DuAnDichId: $n.find("#slnChepDa").val(), TuNgay: $n.find("#slnChepTu").val(), DenNgay: $n.find("#slnChepDen").val() || null })
                .then(function (r) { bao(true, "Đã chép " + (r.SoGan || 0) + " phân công" + (r.SoBoQua ? " · bỏ qua " + r.SoBoQua + " người không có trong nhân lực dự án đích" : "") + (r.SoDoi ? " · điều chỉnh " + r.SoDoi + " phân công cũ" : "")); S.pcDoi = true; taiPc(); }, function (m) { bao(false, m); });
        });
    }
    function lsPc() {
        api("pc-ls", { DuAnId: S.pc.duAn }).then(function (ds) {
            var h = (ds || []).length ? ds.map(function (l) {
                return "<div class='ls'><div><b>" + esc(l.MoTa || l.HanhDong) + "</b><small>" + esc(l.Nguoi || "") + " · " + esc(l.ThoiGian || "") + " · " + l.SoDong + " dòng</small></div>" +
                    (l.LaPhucHoi ? "" : "<button type='button' class='nut' data-phuchoi='" + l.LanId + "' title='Trả phân công về như trước lần này'><i class='fas fa-undo' aria-hidden='true'></i>Phục hồi</button>") + "</div>";
            }).join("") : "<div class='sln-trong' style='min-height:200px'>Chưa có thay đổi phân công người chấm.</div>";
            hop({
                tieuDe: "Lịch sử phân công người chấm", html: h, nut: [{ t: "Đóng", k: "" }],
                sau: function ($n) {
                    $n.on("click", "[data-phuchoi]", function () {
                        var lan = this.getAttribute("data-phuchoi"), b = $(this).prop("disabled", true);
                        api("pc-phuchoi", { DuAnId: S.pc.duAn, LanId: lan }).then(function (r) { bao(true, "Đã phục hồi " + (r.SoDoi || 0) + " phân công"); $n.find("[data-k]").first().click(); S.pcDoi = true; taiPc(); },
                            function (m) { bao(false, m); b.prop("disabled", false); });
                    });
                }
            });
        }, function (m) { bao(false, m); });
    }
    var hTimNc = 0;
    function timNc(q) {
        clearTimeout(hTimNc);
        if ($.trim(q).length < 2 || !S.pc) return;
        hTimNc = setTimeout(function () {
            api("pc-tim", { DuAnId: S.pc.duAn, Tim: q }).then(function (ds) {
                var sel = S.$.find("#slnPcNc"), co = {};
                sel.find("option").each(function () { co[lo(this.value)] = 1; });
                (ds || []).forEach(function (u) { if (!co[lo(u.NhanSuId)]) sel.append("<option value='" + u.NhanSuId + "'>" + esc(u.HoTen + (u.MaNhanSu ? " · " + u.MaNhanSu : "") + " — tài khoản " + (u.TaiKhoan || "")) + "</option>"); });
                if (ds && ds.length) sel.val(ds[0].NhanSuId); else bao(false, "Không tìm thấy người có tài khoản khớp «" + q + "».");
            }, function (m) { bao(false, m); });
        }, 400);
    }

    /* ---------------- sự kiện ---------------- */
    function ganSuKien() {
        var $k = S.$, keo = null;
        // 12/12/2026: tìm người + chia trang khi dự án đông (xem ve())
        $k.on("input", "#slnTimNg", function () { var v = this.value; clearTimeout(S.hTimNg); S.hTimNg = setTimeout(function () { S.timNg = v; S.trangNg = 1; ve(); }, 250); });
        $k.on("keydown", "#slnTimNg", function (e) { if (e.key === "Escape" && this.value) { e.stopPropagation(); e.preventDefault(); this.value = ""; S.timNg = ""; S.trangNg = 1; ve(); } });
        $k.on("click", "[data-slnpg]", function () { S.trangNg = +this.getAttribute("data-slnpg") || 1; ve(); var t = S.$.find("[data-p='sl'] .sln-than")[0]; if (t) t.scrollTop = 0; });
        $k.on("click", "[data-sln='tat']", function () { dong(); });
        $k.on("click", "[data-sln='phong']", phongTo);
        $k.on("mousedown", function (e) { if (e.target === $k[0]) S.nenBam = true; });
        $k.on("click", function (e) { if (e.target === $k[0] && S.nenBam && !S.nhung) dong(); if (S) S.nenBam = false; });
        $k.on("click", "[data-sln='tai']", function () { tai(); });
        $k.on("click", "[data-sln='quyen']", function () { moQuyen(); });
        $k.on("click", "[data-sln='cpthem']", function () { moCpDs(); });
        $k.on("click", "[data-cpthem]", function () { themCp(this.getAttribute("data-cpthem")); });
        $k.on("keydown", ".sln-cpds", function (e) { if (e.key === "Escape") { e.stopPropagation(); moCpDs(false); S.$.find(".sln-cpthem").trigger("focus"); } });
        $k.on("keydown", ".sln-ql", function (e) { if (e.key === "Escape") { e.stopPropagation(); moQuyen(); S.$.find(".sln-qchip").trigger("focus"); } });
        $k.on("click", "[data-ngay]", function () {
            if (S) S.ngayTay = true;   // 07/12: tự chọn ngày → không tự nhảy ngày mới nhất nữa
            var d = +this.getAttribute("data-ngay"), $tu = $k.find("#slnTu"), $den = $k.find("#slnDen"), tu = $tu.val(), den = $den.val() || tu;
            var iso = function (x) { return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); };
            var nd = function (x) { var p = String(x).split("-"); return new Date(+p[0], +p[1] - 1, +p[2]); };
            var a, b;
            if (!d || !tu) { a = b = iso(new Date()); }
            else { var t0 = nd(tu), t1 = nd(den), dai = Math.max(0, Math.round((t1 - t0) / 864e5)) + 1; t0.setDate(t0.getDate() + d * dai); t1.setDate(t1.getDate() + d * dai); a = iso(t0); b = iso(t1); }
            $tu.val(a); $den.val(b); tai();
        });
        $k.on("click", "[data-tab]", function () { chuyenTab(this.getAttribute("data-tab")); });
        // 07/12 Đợt 2: chế độ «Theo hạng mục»
        $k.on("click", "[data-sln='hm']", function () { S.hm = !S.hm; if (S.hm && laGia()) S.truong = "AUTO"; if (S.ds) ve(); });
        $k.on("click", "[data-hmcv]", function () { var c = S.cot[+this.getAttribute("data-hmcv")]; if (c) { S.hmCv = lo(c.CongViecId); ve(); } });
        $k.on("click", "[data-hmng]", function () { S.hmNg = this.getAttribute("data-hmng"); ve(); });
        $k.on("click", "[data-hmbuoc]", function () { S.hmBuoc = +this.getAttribute("data-hmbuoc"); try { localStorage.setItem("sln.hmBuoc", S.hmBuoc); } catch (e) { } $k.find("[data-hmbuoc]").each(function () { var on = +this.getAttribute("data-hmbuoc") === S.hmBuoc; $(this).toggleClass("on", on).attr("aria-pressed", on); }); $k.find("li[data-hmr]").each(function () { veHmDong(+this.getAttribute("data-hmr")); }); });
        $k.on("click", "[data-hmc]", function () { var ri = +$(this).closest("[data-hmr]").attr("data-hmr"), x = oDl(ri, hmCi()); hmDat(ri, ((x && x.gt[tr(hmCi())]) || 0) + (+this.getAttribute("data-hmc"))); });
        $k.on("click", "[data-hmgo]", function () { hmGo(+$(this).closest("[data-hmr]").attr("data-hmr")); });
        // 07/12 (chủ dự án «cho phép nhập luôn»): ô số gõ trực tiếp — Enter / ra khỏi ô thì ghi (số lẻ «1,5» hoặc «1.5»), Enter nhảy người kế tiếp
        $k.on("focus", "[data-hmnhap]", function () { var i = this; i._moi = true; try { i.select(); } catch (e) { } setTimeout(function () { try { i.select(); } catch (e) { } }, 10); });
        // chạm / bấm chuột vào ô: lần nhả chuột đầu tiên sau khi vào ô không đặt con trỏ giữa số → giữ bôi chọn cả số cũ để gõ đè (7,5 gõ 1,5 không thành 715,5)
        $k.on("mouseup touchend", "[data-hmnhap]", function (e) { if (this._moi) { this._moi = false; e.preventDefault(); try { this.select(); } catch (x) { } } });
        $k.on("blur", "[data-hmnhap]", function () { this._moi = false; });
        $k.on("change", "[data-hmnhap]", function () {
            var ri = +$(this).closest("[data-hmr]").attr("data-hmr"), s0 = $.trim(this.value), v = s0 === "" ? 0 : docSo(s0);
            if (v == null || isNaN(v) || v < 0) { bao(false, "Nhập số ≥ 0 (số lẻ dùng dấu phẩy, vd 1,5)."); veHmDong(ri); return; }
            hmDat(ri, v); veHmTong();
        });
        $k.on("keydown", "[data-hmnhap]", function (e) {
            if (e.key !== "Enter") return; e.preventDefault();
            var ds = $k.find("[data-hmnhap]:not(:disabled)"), i = ds.index(this); $(this).trigger("change");
            var sau = $k.find("[data-hmnhap]:not(:disabled)").eq(i + 1); if (sau.length) sau.focus(); else this.blur();
        });
        $k.on("focus", "[data-hmgia]", function () { var i = this; i._moi = true; setTimeout(function () { try { i.select(); } catch (e) { } }, 10); });
        $k.on("mouseup touchend", "[data-hmgia]", function (e) { if (this._moi) { this._moi = false; e.preventDefault(); try { this.select(); } catch (x) { } } });
        $k.on("change", "[data-hmgia]", function () {
            if (this.readOnly) return;
            var ri = +$(this).closest("[data-hmr]").attr("data-hmr"), s0 = $.trim(this.value), v = s0 === "" ? null : docSo(s0);
            if (s0 !== "" && (v == null || isNaN(v) || v < 0)) { bao(false, "Đơn giá là số ≥ 0 (để trống = về giá cũ)."); veHmDong(ri); return; }
            hmDatGia(ri, v);
        });
        $k.on("keydown", "[data-hmgia]", function (e) { if (e.key === "Enter") { e.preventDefault(); $(this).trigger("change"); this.blur(); } });
        $k.on("click", "[data-hmgiagoc]", function () { hmDatGia(+$(this).closest("[data-hmr]").attr("data-hmr"), null); });
        $k.on("click", "[data-hmanh]", function () { hmAnh(+$(this).closest("[data-hmr]").attr("data-hmr")); });
        $k.on("click", "[data-sln='hmchia']", function () { hmChia(); });
        $k.on("click", "[data-sln='hmkhoan']", function () { hmKhoanNgay(); });
        $k.on("click", "[data-sln='cc']", function () { var t = $k.find(".sln-thanh").toggleClass("mo"); this.setAttribute("aria-expanded", t.hasClass("mo")); $(this).toggleClass("chinh", t.hasClass("mo")); });
        $k.on("change", "#slnDuAn", function () { S.daTuChonDa = false; ngayMoiNhat(false); capNhatTab(); S.pc = null; demSaiSot(); if (this.value) { if (S.tab === "pc") taiPc(); else tai(); } });
        $k.on("change", "#slnTu, #slnDen", function () { if (S) S.ngayTay = true; });
        $k.on("change", "#slnTu", function () { var den = $k.find("#slnDen"); if (!den.val() || den.val() < this.value) den.val(this.value).trigger("change"); });
        $k.on("change", "#slnPcNgay", function () { if (S.tab === "pc") taiPc(); });
        $k.on("click", "[data-truong]", function () { S.truong = this.getAttribute("data-truong"); S.truongDaChon = true; if (S.ds) ve(); });
        $k.on("change", "#slnTruongRieng", function () { S.truong = this.value || "AUTO"; S.truongDaChon = true; if (S.ds) ve(); });
        $k.on("click", "[data-sln='dien']", function () { var v = docSo($k.find("#slnGiaTri").val()); if (v == null || isNaN(v) || v < 0) { bao(false, "Nhập giá trị số ≥ 0 để điền."); return; } dien(v); });
        $k.on("keydown", "#slnGiaTri", function (e) { if (e.key === "Enter") { e.preventDefault(); $k.find("[data-sln='dien']").click(); } });
        $k.on("click", "[data-sln='xoa']", function () { dien(null); });
        $k.on("click", "[data-sln='chep']", chepNgayTruoc);
        $k.on("click", "[data-sln='file']", moCapNhatFile);
        $k.on("click", "[data-sln='ss']", moSaiSot);
        $k.on("click", "[data-sln='xuatmau']", xuatMau);
        $k.on("click", "[data-sln='huy']", function () {
            hoi("Bỏ thay đổi", "Bỏ mọi thay đổi chưa lưu?", "Bỏ thay đổi").then(function () {
                Object.keys(S.o).forEach(function (k) { S.o[k].gt = $.extend({}, S.o[k].goc); S.o[k].nd = S.o[k].ndGoc; S.o[k].ThanhTien = S.o[k].ttGoc || 0; }); S.giaSua = {}; S.undo = []; ve();
            });
        });
        $k.on("click", "[data-sln='luu']", luu);
        $k.on("change", "#slnBoSung", function () { capNhatChan(); });
        $k.on("change", "#slnThemCv", function () {
            var id = this.value; if (!id) return;
            var c = (S.ds.DanhMuc || []).filter(function (x) { return x.CongViecId === id; })[0];
            if (c) {
                var vt = S.cot.length && S.cot[S.cot.length - 1].Khoan ? S.cot.length - 1 : S.cot.length;   // khoán chung luôn ở cuối
                S.cot.splice(vt, 0, { CongViecId: c.CongViecId, Ma: c.Ma, TenGoi: c.TenGoi, LoaiChamCongId: c.LoaiChamCongId, DinhMuc: c.DinhMuc, SoDong: 0, DaGanDuAn: 0 });
                veThemCv(); ve();
            }
        });
        $k.on("click", "[data-bocot]", function (e) {
            e.stopPropagation(); var ci = +this.getAttribute("data-bocot"), c = S.cot[ci];
            function bo() { S.hang.forEach(function (hg) { delete S.o[key(hg.ns, hg.ngay, c.CongViecId)]; }); S.cot.splice(ci, 1); veThemCv(); ve(); tinhSau(); }
            var co = S.hang.some(function (hg) { var x = S.o[key(hg.ns, hg.ngay, c.CongViecId)]; return x && coSo(x); });
            if (co) hoi("Bỏ cột", "Cột này đang có số chưa lưu — bỏ cột sẽ bỏ các số đó. Tiếp tục?", "Bỏ cột").then(bo); else bo();
        });
        // khoán chung: bấm đúp để nhập / sửa nội dung
        $k.on("dblclick", "td.o", function () {
            var r = +this.getAttribute("data-r"), c = +this.getAttribute("data-c");
            if (!S.cot[c] || !S.cot[c].Khoan || oKhoa(r, c)) return;
            var x = oDl(r, c); if (!x || !x.gt.KLuong) { bao(false, "Nhập số tiền khoán trước, rồi bấm đúp để ghi nội dung."); return; }
            suaNoiDung([x], false).then(function () { veO(r, c); capNhatChan(); });
        });
        // chọn cả cột / cả dòng
        $k.on("click", "thead th[data-cot]", function (e) {
            if ($(e.target).closest("[data-bocot]").length) return;
            var ci = +this.getAttribute("data-cot"); S.chon = S.hang.map(function (h, ri) { return [ri, ci]; }); S.dang = [0, ci]; veChon();
        });
        $k.on("click", "td.ng[data-dong]", function (e) { if ($(e.target).closest(".ccs-thieu").length) return; var ri = +this.getAttribute("data-dong"); S.chon = S.cot.map(function (c, ci) { return [ri, ci]; }); S.dang = [ri, 0]; veChon(); });
        // kéo chọn vùng (chuột) — Shift+bấm mở rộng vùng
        $k.on("mousedown", "td.o", function (e) {
            if (e.button !== 0) return;
            var p = [+this.getAttribute("data-r"), +this.getAttribute("data-c")];
            if (e.shiftKey && S.dang) { e.preventDefault(); chonVung(S.dang, p); return; }
            keo = p; S.dang = p; S.chon = [p]; veChon();
        });
        $k.on("mouseover", "td.o", function () { if (keo) chonVung(keo, [+this.getAttribute("data-r"), +this.getAttribute("data-c")]); });
        $(document).on("mouseup.sln", function () { if (keo && S) { var p = S.dang; keo = null; S.dang = p; veChon(); } });
        $k.on("focus", "td.o input", function () {
            var td = $(this).closest("td"), p = [+td.attr("data-r"), +td.attr("data-c")];
            if (!S.dang || S.dang[0] !== p[0] || S.dang[1] !== p[1]) { S.dang = p; if (!keo) S.chon = [p]; veChon(); }
            this.setAttribute("data-truoc", this.value); this.removeAttribute("data-song");
        });
        function camGhi(inp) {   // ghi giá trị đang gõ trong ô
            var td = $(inp).closest("td"), r = +td.attr("data-r"), c = +td.attr("data-c");
            if (inp.readOnly) return;
            var v = docSo(inp.value);
            if (isNaN(v) || v < 0) { bao(false, "Giá trị không hợp lệ: " + inp.value); inp.value = chuO(r, c); return; }
            batDauLo(); datGt(r, c, v); xongLo();
        }
        $k.on("change", "td.o input", function () { camGhi(this); });
        /* 07/12: tạm tính NGAY khi gõ (không chờ Enter / rời ô) — chủ dự án «gõ vào không tự tính».
           Lần gõ đầu trong ô ghi một bước hoàn tác với giá trị cũ; change sau đó thấy cu === moi nên không ghi trùng; Esc trả lại số cũ. */
        $k.on("input", "td.o input", function () {
            if (this.readOnly || laGia()) return;
            var td = $(this).closest("td"), r = +td.attr("data-r"), c = +td.attr("data-c"), x = oDl(r, c);
            if (!x || oKhoa(r, c)) return;
            var v = docSo(this.value); if (v != null && (isNaN(v) || v < 0)) return;
            var f = tr(c), moi = v == null ? 0 : v, cu = x.gt[f] || 0; if (cu === moi) return;
            if (!this.getAttribute("data-song")) { this.setAttribute("data-song", "1"); S.undo.push([{ r: r, c: c, f: f, v: cu }]); if (S.undo.length > 50) S.undo.shift(); }
            x.gt[f] = moi; veOGon(td, x, f, c); veTong(); tinhSau(350);
        });
        $k.on("blur", "td.o input", function () { var td = $(this).closest("td"); if (!isNaN(docSo(this.value))) this.value = chuO(+td.attr("data-r"), +td.attr("data-c")); });
        $k.on("paste", "td.o input", function (e) {
            var cd = (e.originalEvent || e).clipboardData; var t = cd && cd.getData("text");
            if (t == null) return;
            if (t.indexOf("\t") >= 0 || t.indexOf("\n") >= 0 || (S.chon && S.chon.length > 1)) { e.preventDefault(); dan(t); }
        });
        $k.on("copy", "td.o input", function (e) {
            if (!S.chon || S.chon.length < 2) return;
            var cd = (e.originalEvent || e).clipboardData; if (!cd) return;
            e.preventDefault(); cd.setData("text/plain", chepVungChon()); bao(true, "Đã chép " + S.chon.length + " ô");
        });
        $k.on("keydown", "td.o input", function (e) {
            if (!S.dang) return;
            var r = S.dang[0], c = S.dang[1], inp = this;
            var dauCuoi = inp.selectionStart === 0 && inp.selectionEnd === inp.value.length;
            if (e.key === "Tab") {   // 08/12: Tab = sang ô kế (Shift+Tab = ô trước), cuộn sang dòng kế khi hết hàng — như Excel; không rời lưới
                e.preventDefault(); if ($(inp).val() !== inp.getAttribute("data-truoc")) camGhi(inp);
                if (e.shiftKey) { if (c > 0) denO(r, c - 1); else if (r > 0) denO(r - 1, S.cot.length - 1); }
                else { if (c < S.cot.length - 1) denO(r, c + 1); else if (r < S.hang.length - 1) denO(r + 1, 0); }
            }
            else if (e.key === "Enter" || e.key === "ArrowDown") { e.preventDefault(); if ($(inp).val() !== inp.getAttribute("data-truoc")) camGhi(inp); denO(r + (e.shiftKey && e.key === "Enter" ? -1 : 1), c); }
            else if (e.key === "ArrowUp") { e.preventDefault(); if ($(inp).val() !== inp.getAttribute("data-truoc")) camGhi(inp); denO(r - 1, c); }
            else if (e.key === "ArrowRight" && (dauCuoi || inp.selectionStart === inp.value.length)) { e.preventDefault(); if ($(inp).val() !== inp.getAttribute("data-truoc")) camGhi(inp); if (e.shiftKey) { S.dang = [r, Math.min(S.cot.length - 1, c + 1)]; } else denO(r, c + 1); }
            else if (e.key === "ArrowLeft" && (dauCuoi || inp.selectionStart === 0)) { e.preventDefault(); if ($(inp).val() !== inp.getAttribute("data-truoc")) camGhi(inp); denO(r, c - 1); }
            else if ((e.key === "Delete" || e.key === "Backspace") && S.chon && S.chon.length > 1) { e.preventDefault(); dien(null); }
            else if ((e.ctrlKey || e.metaKey) && (e.key === "z" || e.key === "Z")) { e.preventDefault(); hoanTac(); }
            else if (e.key === "Escape") {
                e.stopPropagation(); inp.value = inp.getAttribute("data-truoc") || "";
                if (inp.getAttribute("data-song")) { inp.removeAttribute("data-song"); var xu = S.undo.pop(), u = xu && xu[0], xe = oDl(r, c);   // bỏ số đang gõ thử
                    if (u && xe && u.r === r && u.c === c) { xe.gt[u.f] = u.v; veOGon(oTd(r, c), xe, u.f, c); veTong(); tinhSau(0); } else if (xu) S.undo.push(xu); }
                inp.blur();
            }
        });
        // phân công người chấm
        $k.on("change", "#slnPcTo,#slnPcChua", vePc);
        $k.on("input", "#slnPcTim", function () { clearTimeout(S.hTimPc); S.hTimPc = setTimeout(vePc, 200); });
        $k.on("change", "[data-pcall]", function () { var on = this.checked; locPc().forEach(function (n) { S.pc.chon[lo(n.NhanSuId)] = on; }); vePc(); });
        $k.on("click", ".sln-pcb tbody tr", function (e) {
            if ((S.pc.ds.Quyen & 2) === 0) return;
            var id = lo(this.getAttribute("data-pcns")), on = $(e.target).is("input[type=checkbox]") ? e.target.checked : !S.pc.chon[id];
            S.pc.chon[id] = on; $(this).toggleClass("chon", on).find("input[type=checkbox]").prop("checked", on); capNhatPc();
        });
        $k.on("click", "[data-pc='gan']", ganPc);
        // 06/12/2026: so sánh DỰ TRÙ (kế hoạch chi phí: người lao động × công việc) ↔ chấm công — sb-kh-dutru.js SBKhDuTru.soSanh;
        // trong khung có nút sang so sánh theo chi phí kế hoạch (sb-khcp.js tab «Theo công việc»)
        // 07/12 (chủ dự án «Nút So với kế hoạch cũng nhúng luôn»): vẽ NHÚNG thành một vùng trong cửa sổ (thay tạm vùng đang xem), ✕ / Esc / bấm lại nút
        // để quay lại đúng tab đang nhập (số chưa lưu giữ nguyên); đổi tab / đổi dự án cũng đóng.
        $k.on("click", "[data-sln='kh']", function () {
            if (dongKh()) return;   // bấm lại = đóng
            var da = S && S.$.find("#slnDuAn").val();
            if (!da) { bao(false, "Chọn dự án trước."); return; }
            var d = duAnDangChon(), ten = d ? (d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "") : "";
            (w.SBKhDuTru ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-kh-dutru.js?v=0712lk", dataType: "script", cache: true }))
                .then(function () {
                    if (!w.SBKhDuTru || !S) return;
                    var $vung = S.$.find(".sln-p").first();
                    if (!$vung.length) return w.SBKhDuTru.soSanh(da, ten || "Dự án");   // không tìm được chỗ nhúng → hộp cũ
                    S.$.find(".sln-p").prop("hidden", true);
                    var $p = $("<div class='sln-p sln-ssk' data-p='kh' role='region' aria-label='So với kế hoạch'></div>").insertAfter(S.$.find(".sln-p").last());
                    $p.on("click", ".khdt-ssn-dong", function () { dongKh(); });
                    S.$.find("[data-sln='kh']").addClass("on").attr("aria-pressed", "true");
                    w.addEventListener("keydown", escKh, true);
                    w.SBKhDuTru.soSanh(da, ten || "Dự án", $p);
                }, function () { bao(false, "Không tải được chức năng so sánh kế hoạch."); });
        });
        $k.on("change", "#slnDuAn", function () { dongKh(); });
        $k.on("click", "[data-pc='bo']", boPc);
        $k.on("click", "[data-pc='chep']", chepPc);
        $k.on("click", "[data-pc='ls']", lsPc);
        $k.on("input", "#slnPcNcTim", function () { timNc(this.value); });
        $(document).on("keydown.sln", function (e) {
            if (!S || $k.find(".sln-hopnen").length) return;
            if (S.nhung && !$.contains(S.$[0], e.target)) return;   // nhúng trong trang: phím chỉ tác dụng khi đang thao tác trong khung
            if (e.key === "Escape") { if ($(e.target).closest("td.o").length) return; e.preventDefault(); dong(); }
            else if ((e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S") && S.tab === "sl") { e.preventDefault(); luu(); }
        });
    }

    function dong(ep) {
        if (!S) return;
        var n = S.ds ? bangSua().length : 0;
        if (n && !ep) { hoi("Đóng nhập nhanh", "Còn " + n + " ô chưa lưu. Đóng và bỏ các thay đổi?", "Đóng, bỏ thay đổi").then(function () { dong(true); }); return; }
        $(document).off(".sln").off(".slnhop");
        var cb = S.khiDong; S.$.remove(); S = null;
        document.documentElement.style.overflow = "";
        if (cb) try { cb(); } catch (e) { }
    }
    /* 07/12: khung nhúng → popup toàn màn: chuyển đúng khối DOM (giữ nguyên số đang nhập, hoàn tác, ô chọn) */
    function phongTo() {
        if (!S || !S.nhung) return;
        var cb = S.khiDong; S.khiDong = null; S.nhung = false;
        S.$.removeClass("nhung").attr({ role: "dialog", "aria-modal": "true" }).appendTo("body");
        document.documentElement.style.overflow = "hidden";
        if (cb) try { cb(); } catch (e) { }
    }

    /* tuyChon: {duAnId, ngay | tuNgay/denNgay, tab, saisot,
                 nhung: phần tử chứa → NHÚNG khung vào trang (không phủ màn; nút ⤢ mở toàn màn), khiDong: hàm gọi khi đóng / chuyển toàn màn}
       Một phiên mỗi lúc: còn ô chưa lưu thì hỏi trước khi mở phiên khác. */
    function mo(tuyChon) {
        tuyChon = tuyChon || {};
        if (S && S.ds && bangSua().length) { hoi("Mở nhập nhanh khác", "Còn " + bangSua().length + " ô chưa lưu. Bỏ các thay đổi để mở dự án khác?", "Bỏ thay đổi, mở").then(function () { dong(true); mo(tuyChon); }); return; }
        if (S) dong(true);
        napCss();
        S = { $: khung(), o: {}, cot: [], hang: [], chon: [], undo: [], truong: "AUTO", truongDaChon: false, tab: "sl", gan: {}, ganDuAn: {},
              chiPhi: !!tuyChon.chiPhi, cpThem: [], cpSet: {} };   // 07/12: chiPhi = màn Ghi nhận chi phí — thêm cột «chi phí khác» (Quy đổi CHIPHI)
        var $noi = tuyChon.nhung ? $(tuyChon.nhung).first() : $();
        S.khiDong = tuyChon.khiDong || null;   // 10/12/2026: cả cửa sổ nổi cũng gọi lại khi đóng (vd. tải lại danh sách duyệt nơi mở)
        if ($noi.length) { S.nhung = true; S.$.addClass("nhung").removeAttr("aria-modal").attr("role", "region"); $noi.empty().append(S.$); }
        else { $("body").append(S.$); document.documentElement.style.overflow = "hidden"; }
        var ng = tuyChon.ngay || homNay();
        if (ng > homNay()) ng = homNay();
        S.ngayTay = !!(tuyChon.ngay || tuyChon.tuNgay);   // 07/12: có ngày chỉ định thì không tự nhảy ngày mới nhất
        S.$.find("#slnTu").val(tuyChon.tuNgay || ng); S.$.find("#slnDen").val(tuyChon.denNgay || ng);
        S.$.find("#slnPcNgay").val(homNay()); S.$.find("#slnPcTu").val(homNay());
        ganSuKien(); capNhatChan(0);
        S.$.find("[data-sln='luu']").show();
        taiDuAn(tuyChon.duAnId).then(function () {
            if (!S) return;
            ngayMoiNhat(true);
            capNhatTab();
            demSaiSot();
            if (tuyChon.tab === "pc" && S.$.find("[data-tab='pc']").is(":visible")) chuyenTab("pc");
            else if (S.$.find("#slnDuAn").val()) tai();
            if (tuyChon.saisot) moSaiSot(!tuyChon.duAnId);
        });
    }

    w.SBSanLuongNhanh = { mo: mo, dong: dong, phongTo: phongTo,
        nhungDuAn: function () { return S && S.nhung ? lo(S.$.find("#slnDuAn").val()) : null; } };   // dự án đang mở ở khung nhúng (null nếu không nhúng)

    // link sâu: ?slnhanh=1&duAnId=&ngay=&tab=pc
    $(function () {
        try {
            var q = new URLSearchParams(location.search);
            if (q.get("slnhanh") === "1") mo({ duAnId: q.get("duAnId") || "", ngay: /^\d{4}-\d{2}-\d{2}$/.test(q.get("ngay") || "") ? q.get("ngay") : null, tab: q.get("tab") || "", saisot: q.get("saisot") === "1" });
        } catch (e) { }
    });
})(window, window.jQuery);
