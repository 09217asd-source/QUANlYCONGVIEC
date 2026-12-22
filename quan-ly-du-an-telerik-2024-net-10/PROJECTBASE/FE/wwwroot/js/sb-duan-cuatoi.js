/* sb-duan-cuatoi.js (07/12/2026) — «DỰ ÁN CỦA TÔI»: một chỗ cho người được phân công quản lý chấm công dự án.
   Chủ dự án: «người khi được phân công dự án để chấm công dễ dàng thấy dự án của mình để: theo dõi duyệt nhân sự người lao động,
   chấm công, cập nhật thông tin người lao động, chấm công tổng kết hàng ngày hoặc theo thời gian, theo dõi sản lượng theo thời gian,
   thu nhập của những người lao động tham gia dự án — làm sao dễ dàng nhất để quản lý người lao động».
   - Danh sách dự án được phân công (quyền chấm công nhanh: ceo / CEO phân công / uỷ quyền) + việc cần làm (đăng ký chờ duyệt,
     ngày công chờ duyệt, thiếu CCCD · SĐT) + số liệu kỳ.
   - Một dự án: 5 ô số, «Việc cần làm», thao tác nhanh (Điểm danh · chấm hộ, Duyệt, Nhập sản lượng, Sổ chấm công, Mã QR,
     Phân công người chấm, Đề xuất mua sắm, Báo cáo tiến độ, Kế hoạch dự trù) và 6 tab: Người lao động · Theo thời gian · Theo công việc ·
     Thu nhập · Mua sắm · thiết bị · Tiến độ · hợp đồng.
   - Mục đích (chủ dự án 07/12): người quản lý được phân công làm việc vận hành — lãnh đạo chỉ theo dõi, định hướng, phê duyệt.
   - Vị trí công trường: xem / sửa trên bản đồ (Kendo Map + OpenStreetMap như màn Vị trí bản đồ), vị trí hiện tại, dán link Google Maps,
     tìm theo địa chỉ, bán kính chấm công → dact-vitri (vị trí cũ lưu nhật ký HT_VITRI_MACDINH_LS).
   - Đề xuất mua sắm (vật tư / thiết bị / tài sản thi công) cho chính dự án: /ChamCongNhanVien/DaCuaToiMuaSam/{danh-muc|chi-tiet|luu|gui}
     (ChamCongNhanVienController.DaCuaToi.cs; duyệt / đặt hàng vẫn ở màn Đề xuất mua hàng). Thiết bị đang giao: TS_MUA_PHANBO.
   - Tiến độ: báo cáo ngày qua sp_DUAN_BaoCaoTienDo (dact-bctd) + % tiến độ dự án có lịch sử; hợp đồng dự án xem + tệp đính kèm.
   - Kế hoạch dự trù: popup Sửa / Lập kế hoạch chi phí sẵn có (lịch sử sửa + người sửa ở DUAN_KEHOACH_CHIPHI_LICHSU / _DUTRU_LS).
   - Mọi thao tác ghi dùng chức năng SẴN CÓ: SBChamNhanh (sb-chamnhanh.js), SBSanLuongNhanh, SBBm12, sbCcSuaNhanh / SBCcSua.lienHe
     (sb-cc-suanhanh.js), SBNganXem (xem hồ sơ). Màn này chỉ đọc qua /ChamCongNhanVien/ChamNhanhApi/dact-ds|dact-nld|dact-sl
     → dbo.sp_CL_DUAN_CuaToi (DOCUMENTS/ChamCong/ChamNhanh/duan_cuatoi_07-12.sql). Không quyền / controller mới.
   Mở: SBDaCuaToi.mo({ duAnId, tab: 'nld'|'tg'|'cv'|'tn' }); link sâu ?dact=1[&duAnId=]; lối vào ở màn bắt đầu «Chấm công dự án»
   (sb-bm12.js) và đầu «Chấm công nhanh». ✕ / Esc đóng. */
(function (w, d) {
    "use strict";
    if (w.SBDaCuaToi) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/", st = null;

    function api(lenh, o) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(o || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && (x.status === 200 || x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s === null || s === undefined ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    // 08/12: chuẩn hoá tìm KHÔNG DẤU (gõ «van bang» ra «văn bằng») — bỏ dấu + đ→d + gom khoảng trắng
    function kd(s) { return String(s == null ? "" : s).normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase().replace(/\s+/g, " ").trim(); }
    function so(v, tp) { v = Number(v) || 0; return v.toLocaleString("vi-VN", { maximumFractionDigits: tp === undefined ? 1 : tp }); }
    function tien(v) { v = Number(v) || 0; return v ? Math.round(v).toLocaleString("vi-VN") : "–"; }
    function tienGon(v) { v = Number(v) || 0; if (Math.abs(v) >= 1e9) return so(v / 1e9, 2) + " tỷ"; if (Math.abs(v) >= 1e6) return so(v / 1e6, 1) + " tr"; return tien(v); }
    function iso(dt) { return dt.getFullYear() + "-" + ("0" + (dt.getMonth() + 1)).slice(-2) + "-" + ("0" + dt.getDate()).slice(-2); }
    function homNay() { return iso(new Date()); }
    function ngayVN(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    function ngayNgan(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) : ""; }
    function thu(s) { var t = new Date(s + "T00:00:00").getDay(); return t === 0 ? "CN" : "T" + (t + 1); }
    function tb(m, loi) { if (w.toastr) toastr[loi ? "error" : "success"](m); else alert(m); }
    function napJs(ten, url) {
        if (w[ten]) return $.Deferred().resolve().promise();
        return $.ajax({ url: url, dataType: "script", cache: true }).then(function () { if (!w[ten]) return $.Deferred().reject(); });
    }

    /* ---------- kỳ ---------- */
    var KY = [["hn", "Hôm nay"], ["7n", "7 ngày"], ["th", "Tháng này"], ["tt", "Tháng trước"], ["tu", "Tuỳ chọn"]];
    function tinhKy(k) {
        var n = new Date(), a, b = new Date(n);
        if (k === "hn") a = new Date(n);
        else if (k === "7n") { a = new Date(n); a.setDate(a.getDate() - 6); }
        else if (k === "tt") { a = new Date(n.getFullYear(), n.getMonth() - 1, 1); b = new Date(n.getFullYear(), n.getMonth(), 0); }
        else a = new Date(n.getFullYear(), n.getMonth(), 1);
        return { tu: iso(a), den: iso(b) };
    }

    /* ---------- CSS (màu theo biến theme) ---------- */
    function css() {
        if (d.getElementById("sbDctCss")) return;
        var s = d.createElement("style"); s.id = "sbDctCss";
        s.textContent =
            ".dct{position:fixed;inset:0;z-index:1055;background:var(--bg-color,#f3f6fa);display:flex;flex-direction:column;font-size:14px;color:var(--text-color,#4c5768)}" +
            /* 08/12: mở KIỂU TRANG (nhúng trong vùng nội dung) thay vì popup toàn màn — bỏ fixed, lấp đầy khung, ẩn nút ✕ */
            ".dct.dct-nhung{position:relative;inset:auto;z-index:auto;min-height:calc(100vh - 170px);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}" +
            ".dct.dct-nhung .dct-x{display:none}" +
            ".dct *{box-sizing:border-box}" +
            ".dct-dau{display:flex;align-items:center;gap:8px;padding:8px 13px;background:var(--color-white,#fff);border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".dct-dau h3{margin:0;font-size:16px;font-weight:600;color:var(--text-title-color,#35445c);flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".dct-nut{height:41px;min-width:41px;min-width:max-content;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);padding:0 12px;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;font:inherit;font-weight:500;white-space:nowrap}" +
            ".dct-nut:hover{background:var(--bg-color,#f3f6fa);border-color:var(--primary-color,#3166b3)}" +
            ".dct-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}" +
            ".dct-x{border:0;background:transparent;color:var(--font-color,#6b7686);font-size:20px;min-width:41px}" +
            ".dct-ky{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:8px 13px;background:var(--color-white,#fff);border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".dct-gat{display:inline-flex;background:var(--bg-color,#f3f6fa);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:3px;gap:2px;overflow-x:auto;max-width:100%}" +
            ".dct-gat button{height:35px;border:0;border-radius:8px;background:transparent;padding:0 12px;font:inherit;color:var(--font-color,#6b7686);cursor:pointer;white-space:nowrap;flex:0 0 auto}" +
            ".dct-gat button.on{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-weight:600;box-shadow:0 1px 3px rgba(15,23,42,.12)}" +
            ".dct-ky .tu{display:inline-flex;gap:6px;align-items:center}.dct-ky .tu input{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;font:inherit;background:var(--color-white,#fff);color:inherit;min-width:0}" +
            ".dct-ky .nhan{color:var(--font-color,#7a869c);font-size:13px}.dct-ky [hidden]{display:none !important}" +
            "@media (max-width:1099.98px){.dct-ky>.nhan:first-child{display:none}}" +   /* 07/12: khung hẹp — chữ «Kỳ» rơi xuống một hàng riêng gây khoảng trống; nhóm nút đã có aria-label */
            ".dct-than{flex:1;min-height:0;display:grid;grid-template-columns:320px minmax(0,1fr)}" +
            ".dct-ds{border-right:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);overflow:auto;padding:10px;display:flex;flex-direction:column;gap:8px}" +
            ".dct-ds .tim{position:relative}.dct-ds .tim input{width:100%;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px 0 32px;font:inherit;color:var(--text-title-color,#1e293b);-webkit-text-fill-color:currentColor;background:var(--color-white,#fff)}" +
            ".dct-ds .tim i{position:absolute;left:11px;top:13px;color:var(--font-color,#9aa5b5)}" +
            ".dct-the{display:block;width:100%;text-align:left;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);padding:10px 12px;cursor:pointer;font:inherit;color:inherit}" +
            ".dct-the:hover{border-color:var(--primary-color,#3166b3)}.dct-the.on{border-color:var(--primary-color,#3166b3);box-shadow:inset 3px 0 0 var(--primary-color,#3166b3);background:var(--primary-color-soft,#eef3fb)}" +
            ".dct-the b{display:block;color:var(--text-title-color,#35445c)}.dct-the .ten{display:block;font-size:13px;color:var(--font-color,#6b7686);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".dct-the .hh{display:flex;flex-wrap:wrap;gap:4px;margin-top:6px}" +
            ".dct-hh{display:inline-flex;align-items:center;gap:4px;font-size:12px;line-height:20px;padding:0 7px;border-radius:10px;background:var(--bg-color,#f3f6fa);color:var(--font-color,#6b7686);white-space:nowrap}" +
            ".dct-hh.cb{background:rgba(217,130,43,.13);color:var(--color-warning-text,#b0651b)}.dct-hh.do{background:rgba(192,57,43,.1);color:var(--color-danger-text,#c0392b)}.dct-hh.xa{background:rgba(46,139,87,.12);color:var(--color-success-text,#2e8b57)}" +
            ".dct-ct{overflow:auto;padding:13px;display:flex;flex-direction:column;gap:12px;min-width:0}" +
            ".dct-ct .lui{display:none}" +
            ".dct-tieude{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.dct-tieude h4{margin:0;font-size:17px;font-weight:600;color:var(--text-title-color,#35445c);flex:1;min-width:200px}" +
            ".dct-tieude h4 small{display:block;font-size:13px;font-weight:400;color:var(--font-color,#7a869c)}" +
            ".dct-o{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px}" +
            ".dct-o>div{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;min-width:0}" +
            ".dct-o small{display:block;font-size:12px;color:var(--font-color,#7a869c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.dct-o b{display:block;font-size:20px;font-weight:600;color:var(--text-title-color,#35445c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".dct-o i{color:var(--primary-color,#3166b3);margin-right:4px}" +
            ".dct-viec{display:flex;flex-wrap:wrap;gap:8px}" +
            ".dct-viec button{height:41px;border-radius:8px;border:1px solid rgba(217,130,43,.45);background:rgba(217,130,43,.08);color:var(--color-warning-text,#b0651b);padding:0 12px;font:inherit;font-weight:500;cursor:pointer;display:inline-flex;gap:6px;align-items:center;white-space:nowrap}" +
            ".dct-viec button b{font-weight:700}.dct-viec .xong{color:var(--color-success-text,#2e8b57);font-size:13px;display:inline-flex;gap:6px;align-items:center;min-height:41px}" +
            ".dct-thao{display:grid;grid-template-columns:repeat(auto-fill,minmax(178px,1fr));gap:8px}" +
            ".dct-thao button{min-height:56px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:inherit;font:inherit;cursor:pointer;display:flex;align-items:center;gap:8px;padding:8px 10px;text-align:left}" +
            ".dct-thao button:hover{border-color:var(--primary-color,#3166b3)}.dct-thao i{font-size:18px;width:22px;text-align:center;color:var(--primary-color,#3166b3);flex:0 0 auto}" +
            ".dct-thao span{min-width:0}.dct-thao b{display:block;font-weight:600;font-size:13px}.dct-thao small{display:block;font-size:12px;color:var(--font-color,#7a869c)}" +
            ".dct-khung{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;display:flex;flex-direction:column;min-height:max(668px,calc(100dvh - 190px));flex:1 0 auto}" +
            ".dct-tab{display:flex;gap:4px;padding:0 10px;border-bottom:1px solid var(--border-color,#e2e7ee);overflow-x:auto;flex:0 0 auto}" +
            ".dct-tab button{flex:0 0 auto;border:0;background:transparent;height:44px;padding:0 12px;font:inherit;font-weight:600;color:var(--font-color,#7a869c);border-bottom:2px solid transparent;cursor:pointer;white-space:nowrap}" +
            ".dct-tab button.on{color:var(--primary-color,#3166b3);border-bottom-color:var(--primary-color,#3166b3)}" +
            ".dct-cong{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:10px}" +
            ".dct-cong .tim{position:relative;flex:1 1 220px;max-width:340px}.dct-cong .tim input{width:100%;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px 0 32px;font:inherit;color:var(--text-title-color,#1e293b);-webkit-text-fill-color:currentColor;background:var(--color-white,#fff)}" +
            ".dct-cong .tim i{position:absolute;left:11px;top:13px;color:var(--font-color,#9aa5b5)}" +
            /* 07/12: lối vào trong tab (Trang chủ / Quản lý công việc) */
            ".dlv{display:flex;flex-direction:column;gap:10px;min-height:413px}.dlv-dau{display:flex;align-items:center;gap:8px;flex-wrap:wrap}.dlv-dau .nd{flex:1 1 240px;min-width:0}" +
            ".dlv-dau b{display:block;font-size:15px;color:var(--text-title-color,#35445c)}.dlv-dau b i{color:var(--primary-color,#3166b3)}.dlv-dau small{color:var(--font-color,#7a869c);font-size:13px}.dlv-dau .do{color:var(--color-danger-text,#c0392b);font-weight:600}" +
            ".dlv-dau .dct-nut{height:41px;min-width:max-content}.dlv .dlv-dau .dct-nut.mo{background:var(--color-white,#fff)!important;color:var(--primary-color,#3166b3)!important;border:1px solid var(--primary-color,#3166b3)!important;padding:0 12px}" +
            ".dlv-luoi{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,330px),1fr));gap:10px;align-content:start}" +
            ".dlv-the{display:flex;flex-direction:column;gap:8px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px}" +
            ".dlv .dlv-ten{background:transparent!important;border:0!important;box-shadow:none!important;border-radius:6px}.dlv-ten{display:grid;grid-template-columns:auto minmax(0,1fr) auto;align-items:center;gap:8px;min-height:41px;border:0;background:none;padding:0;text-align:left;font:inherit;color:inherit;cursor:pointer}" +
            ".dlv-ten b{color:var(--primary-color,#3166b3);white-space:nowrap}.dlv-ten span{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--font-color,#7a869c);font-size:13px}.dlv-ten i{color:var(--font-color,#7a869c)}" +
            ".dlv-the .hh{display:flex;flex-wrap:wrap;gap:6px}.dlv-nut{display:flex;flex-wrap:wrap;gap:8px}" +
            ".dlv-nut button{flex:1 1 calc(33.33% - 6px);min-width:max-content;min-height:41px;display:inline-flex;align-items:center;justify-content:center;gap:6px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font:inherit;font-size:13px;cursor:pointer;padding:0 10px}" +
            ".dlv-nut button:hover{border-color:var(--primary-color,#3166b3)}.dlv-nut button b{color:var(--color-danger-text,#c0392b)}" +
            ".dlv-rong{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;text-align:center;color:var(--font-color,#7a869c);padding:20px}.dlv-rong>i{font-size:28px;color:var(--primary-color,#3166b3)}" +
            "@media (max-width:767.98px){.dlv-nut button{flex-basis:calc(50% - 4px)}}" +
            ".dct-bang{flex:1;overflow:auto;min-height:0;display:flex;flex-direction:column}.dct-bang>table{flex:none}.dct-bang>.dct-rong{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center}" +   /* 07/12: bảng ≥668px / lấp đầy, «không có dữ liệu» ở giữa */
            ".dct-cp{padding:10px}" +
            ".dct-bang table{width:100%;border-collapse:separate;border-spacing:0;font-size:13px}" +
            ".dct-bang th{position:sticky;top:0;z-index:1;background:var(--bg-color,#f3f6fa);font-weight:600;color:var(--text-title-color,#35445c);text-align:left;padding:8px 10px;border-bottom:1px solid var(--border-color,#e2e7ee);white-space:nowrap}" +
            ".dct-bang td{padding:7px 10px;border-bottom:1px solid var(--border-color,#eef1f5);vertical-align:middle}" +
            ".dct-bang .s{text-align:right;white-space:nowrap;font-variant-numeric:tabular-nums}.dct-bang tfoot td{font-weight:600;background:var(--bg-color,#f8fafc);position:sticky;bottom:0}" +
            ".dct-bang tr.bam{cursor:pointer}.dct-bang tr.bam:hover td{background:var(--primary-color-soft,#f3f7fd)}" +
            ".dct-bang .ten b{display:block;color:var(--text-title-color,#35445c);font-weight:600}.dct-bang .ten small{color:var(--font-color,#7a869c)}" +
            ".dct-bang .tt{display:inline-flex;align-items:center;gap:4px;font-size:12px;padding:0 7px;border-radius:10px;line-height:20px;white-space:nowrap}" +
            ".dct-bang .tt.cm{background:rgba(46,139,87,.12);color:var(--color-success-text,#2e8b57)}.dct-bang .tt.v{background:rgba(192,57,43,.1);color:var(--color-danger-text,#c0392b)}.dct-bang .tt.p{background:rgba(49,102,179,.1);color:var(--primary-color,#3166b3)}.dct-bang .tt.ch{background:var(--bg-color,#f3f6fa);color:var(--font-color,#7a869c)}" +
            ".dct-bang .tn{display:flex;gap:4px;justify-content:flex-end}" +
            ".dct-bang .tn button{height:36px;min-width:36px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);cursor:pointer}" +
            ".dct-bang .thanh{height:8px;border-radius:4px;background:var(--primary-color,#3166b3);opacity:.75;min-width:2px}" +
            ".dct-bang .cot-thanh{width:22%;min-width:90px}" +
            ".dct-rong{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;color:var(--font-color,#7a869c);padding:30px 16px;text-align:center;min-height:320px}" +
            ".dct-rong i{font-size:28px;color:var(--primary-color,#3166b3);opacity:.7}" +
            ".dct-loi{color:var(--color-danger-text,#c0392b)}" +
            ".dct-dk{margin:0 10px 10px;border:1px dashed rgba(217,130,43,.6);border-radius:10px;padding:8px 10px;background:rgba(217,130,43,.05)}" +
            ".dct-dk h5{margin:0 0 6px;font-size:13px;font-weight:600;color:var(--color-warning-text,#b0651b);display:flex;align-items:center;gap:6px;flex-wrap:wrap}" +
            ".dct-dk h5 .dct-nut{margin-left:auto;height:36px}" +
            ".dct-dk ul{list-style:none;margin:0;padding:0;display:flex;flex-wrap:wrap;gap:6px}.dct-dk li{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:4px 8px;font-size:13px}" +
            ".dct-dk li small{color:var(--font-color,#7a869c);margin-left:4px}" +
            ".dct-vt{display:flex;align-items:center;gap:8px;flex-wrap:wrap;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:6px 10px}" +
            ".dct-vt>i{color:var(--color-danger-text,#c0392b);font-size:18px}.dct-vt .nd{flex:1 1 220px;min-width:0;font-size:13px}.dct-vt .nd b{display:block;color:var(--text-title-color,#35445c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".dct-vt .nd small{color:var(--font-color,#7a869c)}.dct-vt.chua>i{color:var(--color-warning-text,#d9822b)}.dct-vt .dct-nut{height:38px;text-decoration:none}" +
            ".dct-hop-nen{position:fixed;inset:0;z-index:1058;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".dct-hop{background:var(--color-white,#fff);border-radius:10px;box-shadow:0 12px 40px rgba(15,23,42,.25);width:min(980px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;overflow:hidden;font-size:14px;color:var(--text-color,#4c5768)}" +
            ".dct-hop *{box-sizing:border-box}.dct-hop>.d{display:flex;align-items:center;gap:8px;padding:8px 13px;border-bottom:1px solid var(--border-color,#e2e7ee)}.dct-hop>.d b{flex:1;min-width:0;font-size:15px;color:var(--text-title-color,#35445c)}" +
            ".dct-hop>.d b small{display:block;font-weight:400;font-size:12px;color:var(--font-color,#7a869c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".dct-hop>.n{flex:1;min-height:0;overflow:auto;padding:12px 13px;display:flex;flex-direction:column;gap:10px}" +
            ".dct-hop>.c{display:flex;justify-content:flex-end;gap:8px;padding:10px 13px;border-top:1px solid var(--border-color,#e2e7ee);flex-wrap:wrap}" +
            ".dct-hop label{display:flex;flex-direction:column;gap:4px;font-size:12px;color:var(--font-color,#6b7686);min-width:0;margin:0}" +
            ".dct-hop input,.dct-hop select,.dct-hop textarea{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font:inherit;font-size:14px;color:var(--text-color,#4c5768);background:var(--color-white,#fff);min-width:0;width:100%}" +
            ".dct-hop textarea{height:72px;padding:8px 10px;resize:vertical}.dct-hop input:disabled,.dct-hop select:disabled,.dct-hop textarea:disabled{background:var(--bg-color,#f3f6fa)}" +
            ".dct-luoi{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px}.dct-luoi .rong2{grid-column:span 2}.dct-luoi .rong4{grid-column:1/-1}" +
            ".dct-map{height:min(50vh,440px);min-height:300px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden;flex:0 0 auto}" +
            ".dct-map .dct-ghim{width:22px;height:22px;border-radius:50%;background:var(--danger-color,#c0392b);border:3px solid #fff;box-shadow:0 1px 5px rgba(0,0,0,.45)}" +
            ".dct-meo{font-size:12px;color:var(--font-color,#7a869c)}.dct-hang{display:flex;flex-wrap:wrap;gap:8px}" +
            ".dct-hop table{width:100%;border-collapse:collapse;font-size:13px}.dct-hop th{background:var(--bg-color,#f3f6fa);text-align:left;padding:6px 8px;font-weight:600;white-space:nowrap}.dct-hop td{padding:4px;border-bottom:1px solid var(--border-color,#eef1f5)}" +
            ".dct-hop td input{height:38px;min-width:70px}.dct-hop .bo{height:38px;width:38px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--color-danger-text,#c0392b);cursor:pointer}" +
            ".dct-pill{display:inline-block;font-size:12px;line-height:20px;padding:0 8px;border-radius:10px;background:var(--bg-color,#f3f6fa);white-space:nowrap}.dct-pill.w{background:rgba(217,130,43,.13);color:var(--color-warning-text,#b0651b)}" +
            ".dct-pill.g{background:rgba(46,139,87,.12);color:var(--color-success-text,#2e8b57)}.dct-pill.d{background:rgba(192,57,43,.1);color:var(--color-danger-text,#c0392b)}.dct-pill.p{background:rgba(49,102,179,.1);color:var(--primary-color,#3166b3)}" +
            ".dct-bang h6{margin:12px 10px 4px;font-size:13px;font-weight:600;color:var(--text-title-color,#35445c)}.dct-cong .dct-meo{flex:1 1 240px}" +
            ".dct-chot{margin:8px 10px 0;padding:8px 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--bg-color,#f8fafc);display:flex;flex-wrap:wrap;align-items:center;gap:8px}" +
            ".dct-chot-dang{color:var(--font-color,#7a869c);font-size:13px}.dct-chot-dang.do{color:var(--color-danger-text,#c0392b)}" +
            ".dct-chot-dau{flex:1 1 220px;display:flex;flex-direction:column;gap:2px;font-size:13px}.dct-chot-dau span.khoa b{color:var(--color-danger-text,#c0392b)}.dct-chot-dau small{color:var(--font-color,#7a869c);font-size:12px}.dct-chot-dau small.cho{color:var(--color-warning-text,#b0651b)}" +
            ".dct-chot-ghi{flex:1 1 100%;color:var(--font-color,#7a869c);font-size:12px}.dct-chot-nut{display:flex;gap:6px;flex-wrap:wrap}" +
            ".dct-cnut{height:38px;min-width:max-content;padding:0 12px;border-radius:8px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);font:inherit;font-weight:600;cursor:pointer;color:var(--font-color,#35445c)}" +
            ".dct-cnut.chinh{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}.dct-cnut.do{border-color:var(--danger-color,#c0392b);color:var(--color-danger-text,#c0392b)}.dct-cnut:disabled{opacity:.5;cursor:default}" +
            "@media (max-width:767.98px){.dct-hop-nen{padding:0}.dct-hop{width:100% !important;height:100%;max-height:none;border-radius:0}.dct-luoi{grid-template-columns:1fr 1fr}.dct-luoi .rong2{grid-column:1/-1}.dct-map{height:44vh}" +
            ".dct-hop>.c button{flex:1 1 0}.dct-hop .an-dt{display:none}.dct-vt .an-dt{display:none}}" +
            "@media (max-width:1279.98px){.dct-o{grid-template-columns:repeat(auto-fit,minmax(140px,1fr))}}" +
            /* 07/12 (bản 5): 4 việc chính to, rõ + hàng «Mở thêm» theo chức năng được mở + hộp mở chức năng cho người quản lý */
            ".dct-chinh{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px}" +
            ".dct-chinh button{position:relative;min-height:84px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:inherit;font:inherit;cursor:pointer;display:flex;flex-direction:column;align-items:flex-start;justify-content:center;gap:2px;padding:10px 14px;text-align:left}" +
            ".dct-chinh button:hover{border-color:var(--primary-color,#3166b3);box-shadow:0 4px 14px rgba(49,102,179,.12)}.dct-chinh i{font-size:22px;color:var(--primary-color,#3166b3);margin-bottom:4px}" +
            ".dct-chinh b{font-size:15px;font-weight:600;color:var(--text-title-color,#35445c);display:flex;align-items:center;gap:6px}.dct-chinh small{font-size:12px;color:var(--font-color,#7a869c);line-height:1.3}" +
            ".dct-chinh em{font-style:normal;min-width:22px;height:22px;padding:0 6px;border-radius:11px;background:var(--danger-color,#c0392b);color:#fff;font-size:12px;display:inline-flex;align-items:center;justify-content:center}" +
            ".dct-them{display:flex;flex-wrap:wrap;align-items:center;gap:8px}.dct-them>span{font-size:12px;font-weight:600;color:var(--font-color,#7a869c);text-transform:uppercase;letter-spacing:.3px;margin-right:2px}" +
            ".dct-them button{min-height:41px;min-width:max-content;border:1px solid var(--border-color,#e2e7ee);border-radius:20px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font:inherit;font-size:13px;cursor:pointer;display:inline-flex;align-items:center;gap:6px;padding:0 14px}" +
            ".dct-them button:hover{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}.dct-them i{color:var(--primary-color,#3166b3)}" +
            ".dct-tieude [data-cnmo]{margin-left:auto;flex:0 0 auto}" +
            ".dcn{display:flex;flex-direction:column;gap:10px}.dcn-nguoi{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px}.dcn-nguoi.dang{opacity:.6;pointer-events:none}" +
            ".dcn-ten{display:flex;flex-wrap:wrap;align-items:baseline;gap:4px 10px;margin-bottom:8px}.dcn-ten b{font-size:15px;color:var(--text-title-color,#35445c)}.dcn-ten small{font-size:12px;color:var(--font-color,#7a869c)}" +
            ".dcn-muc{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:6px}" +
            ".dcn-muc label{display:flex;align-items:center;gap:8px;min-height:41px;margin:0;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;cursor:pointer;font-weight:400;font-size:13px}" +
            ".dcn-muc label.on{border-color:var(--primary-color,#3166b3);background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#3166b3);font-weight:600}.dcn-muc label i{width:16px;text-align:center;color:var(--primary-color,#3166b3)}" +
            ".dcn-muc label{flex-direction:row !important;justify-content:flex-start !important;text-align:left}.dcn-muc label span{display:inline;flex:1;min-width:0}" +
            ".dcn-muc input{display:inline-block !important;position:static !important;opacity:1 !important;width:16px !important;height:16px !important;margin:0 !important;flex:0 0 auto}.dcn-nhanh{display:flex;gap:8px;margin-top:8px;flex-wrap:wrap}.dcn-toan{font-size:13px;color:var(--color-success-text,#2e8b57)}" +
            ".dcn-nhom{border-color:var(--primary-color,#3b5bdb)!important;background:color-mix(in srgb,var(--primary-color,#3b5bdb) 5%,transparent)}.dcn-nhom .dcn-ten b i{color:var(--primary-color,#3b5bdb);margin-right:4px}" +
            ".dcn-tag{display:inline-block;margin-left:8px;padding:1px 8px;border-radius:10px;font-size:12px;font-weight:600;color:var(--primary-color,#3b5bdb);border:1px solid currentColor;vertical-align:middle}.dcn-tag.rieng{color:var(--color-warning-text,#b7791f)}.dcn-venhom{margin-left:8px;min-height:32px!important;padding:2px 10px!important;font-size:12.5px!important;vertical-align:middle}" +
            ".dcn-goc{font-size:12.5px;color:var(--font-color,#7a869c);margin:0 0 10px;line-height:1.45}.dcn-ls{margin-top:12px;font-size:12.5px}.dcn-ls b{display:block;margin-bottom:4px;color:var(--text-title-color,#35445c)}.dcn-ls div{padding:4px 0;border-bottom:1px dashed var(--border-color,#e2e7ee)}" +
            /* 07/12 đợt 1 — TỔNG QUAN: thanh Ca · Tổ dính trên cùng, 4 thẻ bấm để lọc, sai lệch cần xem, «Vừa xảy ra»; điện thoại: thanh việc chính ghim đáy (vùng ngón cái) */
            ".dct-loc{position:sticky;top:0;z-index:3;display:flex;gap:8px;align-items:center;flex-wrap:wrap;padding:8px 0;background:var(--color-white,#fff)}" +
            ".dct-loc select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font:inherit;background:var(--color-white,#fff);min-width:0;flex:1 1 160px;max-width:260px}" +
            ".dct-loc .gio{font-size:12px;color:var(--font-color,#7a869c);margin-left:auto}" +
            ".dct-4{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px}" +
            ".dct-4 button{min-height:84px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);font:inherit;color:inherit;cursor:pointer;text-align:left;padding:10px 14px;display:flex;flex-direction:column;gap:3px}" +
            ".dct-4 button.on{border-color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3)}" +
            ".dct-4 small{font-size:12px;color:var(--font-color,#7a869c)}.dct-4 b{font-size:24px;font-weight:700;color:var(--text-title-color,#35445c);line-height:1.1}.dct-4 b span{font-size:15px;font-weight:600;color:var(--font-color,#7a869c)}" +
            ".dct-4 .do b,.dct-4 .do small.ct{color:var(--color-danger-text,#c0392b)}.dct-4 .do{border-color:color-mix(in srgb,var(--danger-color,#c0392b) 45%,#fff);background:color-mix(in srgb,var(--danger-color,#c0392b) 5%,#fff)}" +
            ".dct-thanh{height:6px;border-radius:3px;background:var(--border-color,#e2e7ee);overflow:hidden;margin-top:2px}.dct-thanh i{display:block;height:100%;background:var(--success-color,#2e8b57)}.dct-thanh i.vuot{background:var(--warning-color,#d9822b)}" +
            ".dct-tqds{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}.dct-tqds .dau{display:flex;align-items:center;gap:8px;padding:6px 6px 6px 12px;background:var(--primary-color-soft,#eef3fb);font-weight:600}" +
            ".dct-tqds .dau span{flex:1}.dct-tqds .dau button{width:41px;height:41px;border:0;border-radius:8px;background:transparent;font-size:18px;cursor:pointer}" +
            ".dct-tqds .ng{display:flex;align-items:center;gap:8px;padding:8px 12px;border-top:1px solid var(--border-color,#e2e7ee);font-size:14px}.dct-tqds .ng b{flex:1;min-width:0;font-weight:600}.dct-tqds .ng small{color:var(--font-color,#7a869c)}" +
            ".dct-chip{font-size:12px;padding:2px 8px;border-radius:10px;background:var(--border-color,#eef1f5);white-space:nowrap}.dct-chip.do{background:color-mix(in srgb,var(--danger-color,#c0392b) 14%,#fff);color:var(--color-danger-text,#c0392b)}.dct-chip.xanh{background:color-mix(in srgb,var(--success-color,#2e8b57) 14%,#fff);color:var(--color-success-text,#2e8b57)}" +
            ".dct-lech{border:1px solid color-mix(in srgb,var(--danger-color,#c0392b) 40%,#fff);border-radius:10px;padding:8px 12px}.dct-lech>b{display:block;color:var(--color-danger-text,#c0392b);margin-bottom:4px}" +
            ".dct-lech div,.dct-sk div{display:flex;gap:8px;align-items:baseline;padding:5px 0;border-top:1px dashed var(--border-color,#e2e7ee);font-size:13.5px}.dct-lech div:first-of-type,.dct-sk div:first-of-type{border-top:0}" +
            ".dct-lech em,.dct-sk em{font-style:normal;font-size:12px;color:var(--font-color,#7a869c);white-space:nowrap}.dct-lech span,.dct-sk span{flex:1;min-width:0}" +
            ".dct-sk{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:8px 12px}.dct-sk>b{display:block;margin-bottom:4px;color:var(--text-title-color,#35445c)}.dct-sk .canh span{color:var(--color-danger-text,#c0392b)}.dct-sk a{white-space:nowrap}" +
            ".dct-lech .xem{min-height:41px;margin-top:6px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);font:inherit;padding:0 12px;cursor:pointer}" +
            "@media (max-width:767.98px){.dct-4{grid-template-columns:repeat(2,minmax(0,1fr))}.dct-4 button{min-height:76px;padding:8px 10px}.dct-4 b{font-size:21px}" +
            ".dct-loc select{max-width:none;height:48px}.dct-ct.co-day{padding-bottom:84px}" +
            ".dct-ct.co-day .dct-chinh{display:none}" +
            ".dct-day{position:fixed;left:0;right:0;bottom:0;z-index:5;display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px;padding:8px 10px calc(8px + env(safe-area-inset-bottom));background:var(--color-white,#fff);box-shadow:0 -4px 14px rgba(0,0,0,.08)}" +
            ".dct-day button{min-height:52px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);font:inherit;font-size:12px;font-weight:600;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;cursor:pointer;position:relative}" +
            ".dct-day i{font-size:18px;color:var(--primary-color,#3166b3)}.dct-day em{position:absolute;top:2px;right:4px;font-style:normal;min-width:18px;height:18px;border-radius:9px;background:var(--danger-color,#c0392b);color:#fff;font-size:11px;display:flex;align-items:center;justify-content:center;padding:0 4px}}" +
            "@media (min-width:768px){.dct-day{display:none}}" +
            "@media (max-width:767.98px){.dct-chinh{grid-template-columns:repeat(2,minmax(0,1fr))}" +
            /* điện thoại: biểu tượng cùng hàng tên việc (bớt chiều cao), nút «Chức năng» chỉ biểu tượng cạnh tên dự án, ô số lẻ cuối lấp cả hàng */
            ".dct-chinh button{min-height:64px;display:grid;grid-template-columns:auto minmax(0,1fr);align-content:center;column-gap:8px;row-gap:2px;padding:8px 10px}.dct-chinh i{margin:0;font-size:20px}.dct-chinh small{grid-column:1/-1}" +
            ".dct-tieude .an-dt{display:none}.dct-tieude h4{min-width:0}.dct-o>div:last-child:nth-child(odd){grid-column:1/-1}" +
            ".dct-them button{flex:1 1 calc(50% - 8px);justify-content:center}.dct-them>span{flex:1 1 100%}.dcn-muc{grid-template-columns:1fr 1fr}.dcn-muc label{padding:0 8px;gap:6px}.dcn-muc label i{display:none}}" +
            "@media (max-width:767.98px){.dct-dau{padding:6px 10px}.dct-ky{padding:8px 10px}.dct-than{grid-template-columns:1fr}" +
            ".dct-ds{border-right:0;padding:10px}.dct.co-da .dct-ds{display:none}.dct:not(.co-da) .dct-ct{display:none}" +
            ".dct-ct{padding:10px}.dct-ct .lui{display:inline-flex}.dct-o{grid-template-columns:repeat(2,minmax(0,1fr))}.dct-o>div{padding:8px 10px}.dct-o b{font-size:18px}" +
            ".dct-thao{grid-template-columns:repeat(2,minmax(0,1fr))}.dct-cong .tim{max-width:none}.dct-khung{min-height:max(668px,calc(100dvh - 120px))}" +
            ".dct-bang .an-dt{display:none}.dct-ky .tu{width:100%}.dct-ky .tu input{flex:1}}" +
            /* 08/12: desktop — làm gọn khối thống kê bên phải, ưu tiên thao tác bảng dữ liệu */
            "@media (min-width:768px){" +
            ".dct-ct{gap:9px}" +
            ".dct-4 button{min-height:58px;padding:8px 12px}.dct-4 b{font-size:20px}.dct-4 b span{font-size:13px}.dct-4 small{font-size:11px}" +
            ".dct-chinh{gap:8px}.dct-chinh button{min-height:48px;flex-direction:row;align-items:center;justify-content:flex-start;gap:10px;padding:7px 12px}" +
            ".dct-chinh i{font-size:18px;margin:0}.dct-chinh b{font-size:14px}.dct-chinh small{display:none}" +
            ".dct-o>div{padding:8px 11px}.dct-o b{font-size:17px}" +
            ".dct-tqds .ng{padding:6px 12px;font-size:13px}.dct-lech,.dct-sk{padding:6px 12px}" +
            ".dct-khung{min-height:max(443px,calc(100dvh - 240px))}" +
            "}";
        d.head.appendChild(s);
    }

    /* ---------- khung ---------- */
    function mo(opt) {
        opt = opt || {};
        css();
        if (st) dong();
        var host = opt.host && opt.host.nodeType === 1 ? opt.host : null;   // 08/12: có host → mở kiểu trang (nhúng), không phải popup
        var el = d.createElement("div"); el.className = "dct" + (host ? " dct-nhung" : ""); el.setAttribute("role", host ? "region" : "dialog"); el.setAttribute("aria-label", "Dự án của tôi");
        var kyLuu = ""; try { kyLuu = localStorage.getItem("sbDctKy") || ""; } catch (z) { }
        el.innerHTML =
            "<div class='dct-dau'><h3><i class='fa fa-hard-hat' style='color:var(--primary-color,#3166b3)' aria-hidden='true'></i> Dự án của tôi <small style='font-weight:400;color:var(--font-color,#7a869c);font-size:13px'>— quản lý người lao động</small></h3>" +
            "<button type='button' class='dct-nut' data-tai title='Tải lại số liệu' aria-label='Tải lại'><i class='fa fa-sync-alt' aria-hidden='true'></i></button>" +
            "<button type='button' class='dct-nut dct-x' data-dong title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='dct-ky'><span class='nhan'>Kỳ</span><div class='dct-gat' role='group' aria-label='Kỳ số liệu'>" +
            KY.map(function (k) { return "<button type='button' data-ky='" + k[0] + "'>" + k[1] + "</button>"; }).join("") + "</div>" +
            "<span class='tu' hidden><input type='date' data-tu aria-label='Từ ngày'><span>→</span><input type='date' data-den aria-label='Đến ngày'></span>" +
            "<span class='nhan' data-kychu></span></div>" +
            "<div class='dct-than'><div class='dct-ds'><label class='tim'><i class='fa fa-search' aria-hidden='true'></i><input type='search' data-timda placeholder='Tìm dự án…' aria-label='Tìm dự án'></label><div data-dsda><div class='dct-rong'>Đang tải…</div></div></div>" +
            "<div class='dct-ct'><div class='dct-rong'><i class='fa fa-hand-pointer' aria-hidden='true'></i>Chọn một dự án bên trái.</div></div></div>";
        if (host) { host.innerHTML = ""; host.appendChild(el); } else d.body.appendChild(el);
        st = { el: el, host: host, ky: /^(hn|7n|th|tt)$/.test(kyLuu) ? kyLuu : "th", ds: [], da: opt.duAnId ? String(opt.duAnId).toLowerCase() : "", tab: opt.tab || "nld", nld: null, sl: null, nhom: "ngay", loc: "tat", tim: "", timDa: "" };
        var r = tinhKy(st.ky); st.tu = r.tu; st.den = r.den;
        if (!host) d.documentElement.style.overflow = "hidden";
        el.querySelector("[data-dong]").onclick = dong;
        el.querySelector("[data-tai]").onclick = function () { taiDs(); };
        // Esc: chỉ đóng khi không có cửa sổ khác nổi trên màn này (sửa công, bổ sung CCCD, nhập sản lượng, chấm công nhanh, sổ mở từ đây)
        var treTren = function () { return !!d.querySelector(".ccs-nen,.ccs-hoi-nen,.sln-nen,.cn:not(.cn-nhung),.k-window,.sbnk-nen,.dct-hop-nen") || (st && st.el.style.zIndex === "1045"); };
        if (!host) {   // 08/12: mở kiểu trang (nhúng) thì không đóng bằng Esc (trang không biến mất)
            el.addEventListener("keydown", function (e) { if (e.key === "Escape" && !treTren()) { e.preventDefault(); e.stopPropagation(); dong(); } });
            d.addEventListener("keydown", st.phim = function (e) { if (e.key === "Escape" && st && (d.activeElement === d.body || !d.activeElement) && !treTren()) dong(); });
        }
        el.querySelectorAll("[data-ky]").forEach(function (b) {
            b.onclick = function () {
                st.ky = b.getAttribute("data-ky");
                if (st.ky !== "tu") { var k = tinhKy(st.ky); st.tu = k.tu; st.den = k.den; try { localStorage.setItem("sbDctKy", st.ky); } catch (z) { } }
                veKy(); taiDs();
            };
        });
        var oTu = el.querySelector("[data-tu]"), oDen = el.querySelector("[data-den]");
        oTu.max = oDen.max = homNay();
        oTu.onchange = oDen.onchange = function () { if (oTu.value && oDen.value) { st.tu = oTu.value <= oDen.value ? oTu.value : oDen.value; st.den = oTu.value <= oDen.value ? oDen.value : oTu.value; veKy(); taiDs(); } };
        el.querySelector("[data-timda]").oninput = function () { st.timDa = kd(this.value); veDs(); };
        veKy(); taiDs();
    }
    function dong() {
        if (!st) return;
        if (st.phim) d.removeEventListener("keydown", st.phim);
        if (st.tqHen) clearInterval(st.tqHen);
        st.el.remove(); st = null; d.documentElement.style.overflow = "";
        w.sbDactId = null;   // 07/12: hết ngữ cảnh dự án → AJAX thôi mang X-SB-DACT
    }
    function veKy() {
        var el = st.el;
        el.querySelectorAll("[data-ky]").forEach(function (b) { b.classList.toggle("on", b.getAttribute("data-ky") === st.ky); });
        el.querySelector(".dct-ky .tu").hidden = st.ky !== "tu";
        el.querySelector("[data-tu]").value = st.tu; el.querySelector("[data-den]").value = st.den;
        var kc = el.querySelector("[data-kychu]");
        kc.textContent = st.tu === st.den ? ngayVN(st.tu) : ngayVN(st.tu) + " – " + ngayVN(st.den);
        kc.hidden = st.ky === "tu";   // 07/12: «Tuỳ chọn» đã có 2 ô ngày — không lặp dòng khoảng ngày (bỏ khoảng trống)
    }

    /* ---------- danh sách dự án ---------- */
    function taiDs() {
        var hop = st.el.querySelector("[data-dsda]"), ky = st.tu + st.den;
        hop.innerHTML = "<div class='dct-rong'>Đang tải…</div>";
        api("dact-ds", { TuNgay: st.tu, DenNgay: st.den }).then(function (r) {
            if (!st || st.tu + st.den !== ky) return;
            st.ds = (r && r.DuAn) || [];
            sapDa(st.ds);   // 08/12: xếp dự án theo sự kiện người lao động mới nhất (việc cần xử lý trước, rồi chấm gần nhất)
            if (!st.da || !st.ds.some(function (x) { return x.Id.toLowerCase() === st.da; })) {
                var nho = ""; try { nho = localStorage.getItem("sbDctDuAn") || ""; } catch (z) { }
                var x = st.ds.filter(function (a) { return a.Id.toLowerCase() === nho; })[0] || (w.innerWidth >= 768 ? st.ds[0] : null);
                st.da = x ? x.Id.toLowerCase() : "";
            }
            veDs(); if (st.da) chonDa(st.da, true); else veCt();
        }, function (m) { if (st) hop.innerHTML = "<div class='dct-rong dct-loi'><i class='fa fa-exclamation-triangle'></i>" + esc(m) + "</div>"; });
    }
    function viecCan(x) { return (x.DangKyCho || 0) + (x.NgayChoDuyet || 0) + (x.ThieuLienHe || 0); }
    // 08/12: sự kiện người lao động mới nhất = ngày muộn hơn giữa chấm gần nhất / đăng ký / tự chấm chờ duyệt (SuKienCuoi nếu BE có)
    function skCuoi(x) { var a = [x.SuKienCuoi, x.NgayChamCuoi, x.NgayDangKyCuoi, x.NgayChoDuyetCuoi]; var m = ""; a.forEach(function (s) { if (s && String(s) > m) m = String(s); }); return m; }
    function sapDa(ds) {
        ds.sort(function (a, b) {
            var va = viecCan(a), vb = viecCan(b);                 // 1) dự án đang có việc cần xử lý lên trước
            if ((va > 0) !== (vb > 0)) return va > 0 ? -1 : 1;
            var sa = skCuoi(a), sb = skCuoi(b);                   // 2) sự kiện người lao động mới nhất
            if (sa !== sb) return sa > sb ? -1 : 1;
            if (vb !== va) return vb - va;                        // 3) nhiều việc cần hơn lên trước
            return String(a.MaDuAn || "").localeCompare(String(b.MaDuAn || ""));
        });
    }
    function veDs() {
        var hop = st.el.querySelector("[data-dsda]"), q = st.timDa;
        var l = st.ds.filter(function (x) { return !q || kd((x.MaDuAn || "") + " " + (x.TenDuAn || "") + " " + (x.MoTa || x.GhiChu || "")).indexOf(q) >= 0; });
        if (!st.ds.length) { hop.innerHTML = "<div class='dct-rong'><i class='fa fa-folder-open' aria-hidden='true'></i>Bạn chưa được phân công quản lý chấm công dự án nào.<small>CEO phân công ở «Chấm công nhanh › Phân quyền» hoặc người quản lý uỷ quyền cho bạn.</small></div>"; return; }
        hop.innerHTML = l.length ? l.map(function (x) {
            var hh = [];
            hh.push("<span class='dct-hh'><i class='fa fa-users' aria-hidden='true'></i>" + (x.SoNguoi || 0) + " người</span>");
            if (x.CoMatHomNay) hh.push("<span class='dct-hh xa' title='Có mặt / đã chấm hôm nay'><i class='fa fa-user-check' aria-hidden='true'></i>" + x.CoMatHomNay + " hôm nay</span>");
            if (x.DangKyCho) hh.push("<span class='dct-hh cb' title='Người lao động đăng ký qua QR chờ duyệt'><i class='fa fa-user-plus' aria-hidden='true'></i>" + x.DangKyCho + " đăng ký</span>");
            if (x.NgayChoDuyet) hh.push("<span class='dct-hh cb' title='Ngày công tự chấm chờ duyệt'><i class='fa fa-clipboard-check' aria-hidden='true'></i>" + x.NgayChoDuyet + " chờ duyệt</span>");
            if (x.ThieuLienHe) hh.push("<span class='dct-hh do' title='Người lao động thiếu CCCD hoặc số điện thoại'><i class='fa fa-id-card' aria-hidden='true'></i>" + x.ThieuLienHe + " thiếu TT</span>");
            if (x.Tien) hh.push("<span class='dct-hh' title='Tiền công chấm công trong kỳ'><i class='fa fa-coins' aria-hidden='true'></i>" + tienGon(x.Tien) + "</span>");
            var qrT = w.SBChamNhanh && w.SBChamNhanh.qrNho ? w.SBChamNhanh.qrNho(x.Id) : "";   // 07/12: QR dự án luôn hiện cạnh tên (nút anh em, không lồng trong nút thẻ)
            return "<div style='position:relative'><button type='button' class='dct-the" + (x.Id.toLowerCase() === st.da ? " on" : "") + "' data-da='" + esc(x.Id.toLowerCase()) + "' title='" + esc(x.MaDuAn + " — " + x.TenDuAn) + "'" + (qrT ? " style='padding-right:70px'" : "") + ">" +
                "<b>" + (w.SBDuAnAnh ? w.SBDuAnAnh.html(x.Id, x.MaDuAn, { kieu: "phu", ten: x.TenDuAn }) : "") + esc(x.MaDuAn || "") + "</b><span class='ten'>" + esc(x.TenDuAn || "") + "</span><span class='hh'>" + hh.join("") + "</span></button>" +
                (qrT ? "<span style='position:absolute;top:8px;right:8px;line-height:0'>" + qrT + "</span>" : "") + "</div>";
        }).join("") : "<div class='dct-rong'>Không có dự án khớp «" + esc(q) + "».</div>";
        hop.querySelectorAll("[data-da]").forEach(function (b) { b.onclick = function () { chonDa(b.getAttribute("data-da")); }; });
    }
    function daHienTai() { return st.ds.filter(function (x) { return x.Id.toLowerCase() === st.da; })[0]; }
    function chonDa(id, giuTab) {
        st.da = id; st.nld = null; st.sl = null; st.ms = null; st.td = null; if (!giuTab) st.tim = "";
        w.sbDactId = id || null;   // 07/12: popup kế hoạch / hồ sơ mở từ đây mang X-SB-DACT (_Layout) → BE mở ngoại lệ theo đúng dự án này (DaCuaToiQuyen.cs)
        try { localStorage.setItem("sbDctDuAn", id); } catch (z) { }
        st.el.classList.add("co-da");
        st.el.querySelectorAll(".dct-the").forEach(function (b) { b.classList.toggle("on", b.getAttribute("data-da") === id); });
        var xx = daHienTai(); st.cnVe = xx && xx.ChucNang;
        veCt(); taiNld(); taiSl();
    }

    /* ---------- chi tiết dự án ---------- */
    /* 07/12 (bản 5): CHỨC NĂNG MỞ THÊM — người quản lý chấm công mặc định chỉ có VIỆC CHÍNH (điểm danh · duyệt · sản lượng · mã QR ·
       người lao động); ceo / người quản lý toàn quyền mở thêm từng mục cho từng người (dact-cn-luu). x.ChucNang: '*' = mọi chức năng. */
    var CN_MUC = [["so", "fa-table", "Sổ chấm công", "Sổ tháng của dự án"], ["pc", "fa-user-tag", "Phân công", "Người chấm · việc của người lao động"],
        ["bt", "fa-th", "Bố trí công việc", "Giao / đổi việc, mức công"], ["tg", "fa-chart-bar", "Tổng hợp", "Theo thời gian · theo công việc"],
        ["tn", "fa-coins", "Thu nhập", "Thu nhập người lao động"], ["cp", "fa-file-invoice-dollar", "Chi phí", "Chi phí dự án theo nguồn"],
        ["ms", "fa-shopping-cart", "Mua sắm · thiết bị", "Đề xuất vật tư, thiết bị thi công"], ["td", "fa-chart-line", "Tiến độ · hợp đồng", "Báo cáo % · hợp đồng dự án"],
        ["kh", "fa-clipboard-list", "Kế hoạch dự trù", "Lập / sửa kế hoạch · có lịch sử"], ["vt", "fa-map-marked-alt", "Vị trí công trường", "Đặt / sửa vị trí, bán kính"]];
    function moCN(m, x) { x = x || daHienTai(); var c = (x && x.ChucNang) || ""; return c === "*" || c.indexOf("," + m + ",") >= 0; }
    function veCt() {
        var ct = st.el.querySelector(".dct-ct"), x = daHienTai();
        if (!x) { st.el.classList.remove("co-da"); ct.innerHTML = "<div class='dct-rong'><i class='fa fa-hand-pointer' aria-hidden='true'></i>Chọn một dự án.</div>"; return; }
        var q = x.Quyen || 0, coCham = (q & 2) === 2, coDuyet = (q & 4) === 4, mo = function (m) { return moCN(m, x); };
        var choDuyet = (x.DangKyCho || 0) + (x.NgayChoDuyet || 0);
        var chinh = function (k, ic, t, m, an, so) { return an ? "" : "<button type='button' data-tk='" + k + "'" + ({ duyet: " data-sb-cung='tk'", sl: " data-sb-cung='sl'" }[k] || "") + "><i class='fa " + ic + "' aria-hidden='true'></i><b>" + t + (so ? "<em>" + so + "</em>" : "") + "</b><small>" + m + "</small></button>"; };
        var them = CN_MUC.filter(function (m) { return m[0] !== "tg" && m[0] !== "tn" && m[0] !== "cp" && m[0] !== "vt" && mo(m[0]) && (m[0] === "so" || m[0] === "kh" || coCham); });
        var tabs = [["nld", "Người lao động", 1], ["tg", "Theo thời gian", mo("tg")], ["cv", "Theo công việc", mo("tg")], ["tn", "Thu nhập", mo("tn")], ["cp", "Chi phí", mo("cp")], ["ms", "Mua sắm · thiết bị", mo("ms")], ["td", "Tiến độ · hợp đồng", mo("td")]].filter(function (t) { return t[2]; });
        if (!tabs.some(function (t) { return t[0] === st.tab; })) st.tab = "nld";
        ct.innerHTML =
            "<div class='dct-tieude'><button type='button' class='dct-nut lui' data-lui aria-label='Về danh sách dự án'><i class='fa fa-chevron-left' aria-hidden='true'></i> Dự án</button>" +
            (w.SBDuAnAnh ? w.SBDuAnAnh.html(x.Id, x.MaDuAn, { sua: true, ten: x.TenDuAn }) : "") +   // 13/12: ảnh đại diện dự án — bấm để đổi (quyền Cập nhật dự án / chủ trì)
            "<h4>" + esc(x.MaDuAn || "") + "<small>" + esc(x.TenDuAn || "") + (x.NgayChamCuoi ? " · chấm gần nhất " + ngayVN(x.NgayChamCuoi) : "") + "</small></h4>" +
            (w.SBChamNhanh && w.SBChamNhanh.qrNho ? w.SBChamNhanh.qrNho(x.Id) : "") +   // 07/12: QR dự án cạnh tên
            ((q & 8) === 8 ? "<button type='button' class='dct-nut' data-cnmo title='Mở thêm chức năng cho người quản lý chấm công dự án này'><i class='fa fa-user-cog' aria-hidden='true'></i><span class='an-dt'> Chức năng người quản lý</span></button>" : "") + "</div>" +
            "<div data-tq><div class='dct-loc'><select data-tqca aria-label='Ca làm việc'><option value=''>Mọi ca</option></select><select data-tqto aria-label='Tổ đội'><option value=''>Mọi tổ</option></select><span class='gio' data-tqgio></span></div>" +
            "<div class='dct-4' data-tq4><div class='dct-rong' style='grid-column:1/-1'>Đang tải tổng quan hôm nay…</div></div><div data-tqds></div><div data-tqlech></div><div data-tqsk></div></div>" +
            "<div class='dct-day' data-day>" + [["dd", "fa-user-check", "Điểm danh", !coCham], ["duyet", "fa-clipboard-check", "Duyệt", !coDuyet], ["sl", "fa-bolt", "Sản lượng", !coCham], ["qr", "fa-qrcode", "Mã QR", !coCham]].filter(function (a) { return !a[3]; })
                .map(function (a) { return "<button type='button' data-tk='" + a[0] + "'><i class='fa " + a[1] + "' aria-hidden='true'></i>" + a[2] + (a[0] === "duyet" && choDuyet ? "<em>" + choDuyet + "</em>" : "") + "</button>"; }).join("") + "</div>" +
            "<div class='dct-chinh'>" +
            chinh("dd", "fa-user-check", "Điểm danh", "Cả tổ có mặt · chấm hộ", !coCham) +
            chinh("duyet", "fa-clipboard-check", "Duyệt", choDuyet ? "Đăng ký · ngày công chờ duyệt" : "Không có gì chờ duyệt", !coDuyet, choDuyet) +
            chinh("sl", "fa-bolt", "Sản lượng", "Nhập nhanh người × việc", !coCham) +
            chinh("qr", "fa-qrcode", "Mã QR", "Mã chung · thẻ người lao động", !coCham) + "</div>" +
            "<div class='dct-viec' data-viec>" + veViec(x) + "</div>" +
            "<div class='dct-o'>" +
            "<div><small><i class='fa fa-users' aria-hidden='true'></i>Người lao động</small><b data-o='nguoi'>" + (x.SoNguoi || 0) + "</b></div>" +
            "<div><small><i class='fa fa-calendar-check' aria-hidden='true'></i>Ngày công trong kỳ</small><b data-o='ngay'>…</b></div>" +
            "<div><small><i class='fa fa-cubes' aria-hidden='true'></i>Sản lượng trong kỳ</small><b data-o='kl'>…</b></div>" +
            (mo("tn") ? "<div><small><i class='fa fa-coins' aria-hidden='true'></i>Thu nhập trong kỳ</small><b data-o='tien'>" + tien(x.Tien) + "</b></div>" : "") + "</div>" +
            "<div class='dct-vt' data-vt></div>" +
            (coCham ? "<div class='dct-chot' data-chot></div>" : "") +
            (them.length ? "<div class='dct-them'><span>Mở thêm</span>" + them.map(function (m) { return "<button type='button' data-tk='" + (m[0] === "td" ? "bc" : m[0]) + "' title='" + esc(m[3]) + "'><i class='fa " + m[1] + "' aria-hidden='true'></i>" + m[2] + "</button>"; }).join("") + "</div>" : "") +
            "<div class='dct-khung'><div class='dct-tab' role='tablist'" + (tabs.length < 2 ? " hidden" : "") + ">" +
            tabs.map(function (t) { return "<button type='button' data-tab='" + t[0] + "' class='" + (st.tab === t[0] ? "on" : "") + "'>" + t[1] + "</button>"; }).join("") +
            "</div><div class='dct-cong' data-cong></div><div data-dk></div><div class='dct-bang' data-bang><div class='dct-rong'>Đang tải…</div></div></div>";
        ct.querySelector("[data-lui]").onclick = function () { st.el.classList.remove("co-da"); };
        var bcn = ct.querySelector("[data-cnmo]"); if (bcn) bcn.onclick = function () { chucNang(x.Id, function () { lamMoi(); }); };
        ct.querySelectorAll("[data-tk]").forEach(function (b) { b.onclick = function () { thaoTac(b.getAttribute("data-tk")); }; });
        ct.querySelectorAll("[data-tab]").forEach(function (b) {
            b.onclick = function () { st.tab = b.getAttribute("data-tab"); ct.querySelectorAll("[data-tab]").forEach(function (o) { o.classList.toggle("on", o === b); }); veTab(); };
        });
        ganViec(); veViTri(); veChot(); veTab();
        var day = ct.querySelector("[data-day]"); ct.classList.toggle("co-day", !!(day && day.children.length)); if (day && !day.children.length) day.remove();
        moTq();
    }
    /* ---------- 08/12: CHỐT / KHOÁ SỔ TẠI CHỖ (duyệt cuối tháng) — dùng lệnh sẵn có chot-ds / chot-duyet / chot-huy, không SQL mới.
       Hiện trạng thái sổ tháng (theo kỳ đang xem); chỉ người được CEO uỷ quyền duyệt cuối (DuocChot) mới thấy nút khoá / mở. */
    function xacNhan(msg, ok) { if (w.SBChamNhanh && w.SBChamNhanh.hoi) return w.SBChamNhanh.hoi(msg, ok); return $.Deferred().resolve(w.confirm(msg)).promise(); }
    function ngayGio(s) { return s ? (s.slice(8, 10) + "/" + s.slice(5, 7) + " " + s.slice(11, 16)) : ""; }
    function veChot() {
        var box = st.el.querySelector("[data-chot]"); if (!box) return;
        var thang = (st.den || "").slice(0, 7), thg = thang.slice(5, 7) + "/" + thang.slice(0, 4);
        box.innerHTML = "<div class='dct-chot-dang'><i class='fa fa-lock' aria-hidden='true'></i> Đang tải sổ tháng " + thg + "…</div>";
        api("chot-ds", { DuAnId: st.da, Ngay: thang + "-01" }).then(function (d) {
            if (!st || !box.isConnected) return;
            var c = d && d.Chot, daChot = !!(c && c.TrangThai === 1);
            var h = "<div class='dct-chot-dau'><span class='" + (daChot ? "khoa" : "") + "'><i class='fa " + (daChot ? "fa-lock" : "fa-lock-open") + "' aria-hidden='true'></i> Sổ tháng " + thg + " · <b>" + (daChot ? "ĐÃ DUYỆT CUỐI (khoá)" : "chưa duyệt cuối") + "</b></span>";
            if (daChot && c) h += "<small>" + tien(c.SoTien) + " đ · " + (c.SoNguoi || 0) + " người · " + so(c.GioCong) + " giờ" + (c.NguoiChot ? " · " + esc(c.NguoiChot) : "") + (c.NgayChot ? " " + ngayGio(c.NgayChot) : "") + "</small>";
            if (d && d.SoCho) h += "<small class='cho'><i class='fa fa-hourglass-half' aria-hidden='true'></i> còn " + d.SoCho + " ngày công chờ duyệt</small>";
            h += "</div>";
            if (d && d.DuocChot) {
                h += "<div class='dct-chot-nut'>" +
                    (daChot ? "<button type='button' class='dct-cnut do' data-huychot><i class='fa fa-rotate-left' aria-hidden='true'></i> Mở khoá</button>" : "") +
                    "<button type='button' class='dct-cnut chinh' data-chotduyet><i class='fa fa-check-double' aria-hidden='true'></i> " + (daChot ? "Duyệt cuối lại" : "Duyệt cuối · khoá sổ") + "</button></div>";
            } else h += "<small class='dct-chot-ghi'>Chỉ người được CEO uỷ quyền duyệt cuối mới khoá / mở sổ.</small>";
            box.innerHTML = h;
            var bd = box.querySelector("[data-chotduyet]"), bh = box.querySelector("[data-huychot]");
            if (bd) bd.onclick = function () {
                var cho = d.SoCho || 0;
                xacNhan((cho ? "Còn " + cho + " ngày công chờ duyệt (không tính vào chi phí). " : "") + "Duyệt cuối & khoá sổ tháng " + thg + " (ghi chi phí)?", "Duyệt cuối").then(function (co) {
                    if (!co) return; bd.disabled = true;
                    api("chot-duyet", { DuAnId: st.da, Ngay: thang + "-01", BoQuaCho: cho > 0 ? 1 : 0 }).then(function () { tb("Đã duyệt cuối tháng " + thg + " — chi phí đã ghi."); if (window.SBHieuUng) SBHieuUng.rung("ok"); veChot(); lamMoi(); }, function (m) { bd.disabled = false; tb(m, true); });
                });
            };
            if (bh) bh.onclick = function () {
                xacNhan("Mở khoá (hủy duyệt cuối) sổ tháng " + thg + "?", "Mở khoá").then(function (co) {
                    if (!co) return; bh.disabled = true;
                    api("chot-huy", { DuAnId: st.da, Ngay: thang + "-01" }).then(function () { tb("Đã mở khoá sổ tháng " + thg + "."); veChot(); lamMoi(); }, function (m) { bh.disabled = false; tb(m, true); });
                });
            };
        }, function (m) { if (st && box.isConnected) box.innerHTML = "<div class='dct-chot-dang do'>" + esc(m) + "</div>"; });
    }

    /* ---------- 07/12 đợt 1 — MÀN 1 TỔNG QUAN & CẢNH BÁO (dact-tongquan, chỉ đọc, ~75 ms) ----------
       Ca · Tổ nhớ theo máy; 4 thẻ: Quân số hiện diện · Bất thường (muộn / chưa chấm / vắng, tô đỏ) · Sản lượng / định mức ngày · Chờ duyệt;
       bấm thẻ lọc danh sách người; sai lệch (GPS / vượt 150% định mức / sai sót) lên đầu; «Vừa xảy ra» tự làm mới 30 giây khi màn đang hiện. */
    function moTq() {
        if (!st) return;
        try { st.tqCa = st.tqCa != null ? st.tqCa : (localStorage.getItem("sbDctCa") || ""); } catch (z) { st.tqCa = ""; }
        st.tqTo = ""; st.tqLoc = null; st.tq = null; st.tqTos = null;
        var ct = st.el.querySelector(".dct-ct"), sca = ct.querySelector("[data-tqca]"), sto = ct.querySelector("[data-tqto]");
        sca.onchange = function () { st.tqCa = sca.value; try { localStorage.setItem("sbDctCa", st.tqCa); } catch (z) { } taiTq(); };
        sto.onchange = function () { st.tqTo = sto.value; taiTq(); };
        if (st.tqHen) clearInterval(st.tqHen);
        st.tqHen = setInterval(function () { if (st && st.el.isConnected && d.visibilityState === "visible" && !d.querySelector(".cn:not(.cn-nhung),.sln-nen,.pb-nen,.b12")) taiTq(true); }, 30000);
        taiTq();
    }
    function taiTq(im) {
        var id = st.da, ct = st.el.querySelector(".dct-ct");
        api("dact-tongquan", { DuAnId: id, CaId: st.tqCa || null, ToId: st.tqTo || null }).then(function (r) {
            if (!st || st.da !== id || !ct.isConnected) return;
            st.tq = r || {}; if (!st.tqTo) st.tqTos = st.tq.Tos || []; veTq();
        }, function (m) { if (!im && st && st.da === id) { var o = ct.querySelector("[data-tq4]"); if (o) o.innerHTML = "<div class='dct-rong' style='grid-column:1/-1'>" + esc(m) + "</div>"; } });
    }
    function soVN(v) { return (+v || 0).toLocaleString("vi-VN", { maximumFractionDigits: 1 }); }
    function veTq() {
        var r = st.tq, ct = st.el.querySelector(".dct-ct"), x = daHienTai() || {};
        var sca = ct.querySelector("[data-tqca]"), sto = ct.querySelector("[data-tqto]");
        sca.innerHTML = "<option value=''>Mọi ca</option>" + (r.Cas || []).map(function (c) { return "<option value='" + esc(c.Id) + "'>" + esc(c.Ten) + " " + esc(c.Tu || "") + "–" + esc(c.Den || "") + "</option>"; }).join("");
        sca.value = (r.Cas || []).some(function (c) { return c.Id === st.tqCa; }) ? st.tqCa : "";
        var tos = st.tqTos || [];
        sto.innerHTML = "<option value=''>Mọi tổ (" + (tos.length || 0) + ")</option>" + tos.map(function (t) { return "<option value='" + esc(t.Id || "") + "'>" + esc(t.Ten) + "</option>"; }).join("");
        sto.value = st.tqTo || ""; sto.hidden = tos.length < 2 && !st.tqTo;
        ct.querySelector("[data-tqgio]").textContent = "Hôm nay " + ngayVN(r.Ngay) + " · cập nhật " + new Date().toTimeString().slice(0, 5);
        var bt = (r.Muon || 0) + (r.ChuaCham || 0) + (r.Vang || 0), cho = (r.ChoTuCham || 0) + (r.ChoDangKy || 0);
        var pt = r.DinhMuc > 0 ? Math.round((r.SanLuong || 0) / r.DinhMuc * 100) : null;
        var the = function (k, nhan, so, ct2, lop, them) { return "<button type='button' data-tql='" + k + "' class='" + (lop || "") + (st.tqLoc === k ? " on" : "") + "'><small>" + nhan + "</small><b>" + so + "</b>" + (ct2 ? "<small class='ct'>" + ct2 + "</small>" : "") + (them || "") + "</button>"; };
        ct.querySelector("[data-tq4]").innerHTML =
            the("hd", "<i class='fa fa-users'></i> Quân số hiện diện", (r.HienDien || 0) + " <span>/ " + (r.NhanLuc || 0) + "</span>", (r.Phep ? r.Phep + " phép · " : "") + (r.GioOT ? soVN(r.GioOT) + " giờ tăng ca" : "bấm để xem ai có mặt")) +
            the("bt", "<i class='fa fa-exclamation-triangle'></i> Bất thường", bt, bt ? [r.Muon ? r.Muon + " muộn" : "", r.ChuaCham ? r.ChuaCham + " chưa chấm" : "", r.Vang ? r.Vang + " vắng" : ""].filter(Boolean).join(" · ") : "không có", bt ? "do" : "") +
            the("sl", "<i class='fa fa-cubes'></i> Sản lượng hôm nay", soVN(r.SanLuong) + (r.DinhMuc > 0 ? " <span>/ " + soVN(r.DinhMuc) + "</span>" : ""), pt != null ? pt + "% định mức ngày" : "chưa đặt định mức khối lượng", "",
                pt != null ? "<div class='dct-thanh'><i class='" + (pt > 150 ? "vuot" : "") + "' style='width:" + Math.min(100, pt) + "%'></i></div>" : "") +
            the("cd", "<i class='fa fa-clipboard-check'></i> Chờ duyệt", cho, cho ? [r.ChoTuCham ? r.ChoTuCham + " ngày công" : "", r.ChoDangKy ? r.ChoDangKy + " người mới" : ""].filter(Boolean).join(" · ") : "không có gì chờ", cho ? "do" : "");
        ct.querySelectorAll("[data-tql]").forEach(function (b) { b.onclick = function () {
            var k = b.getAttribute("data-tql");
            if (k === "cd") { if (((x.Quyen || 0) & 4) === 4) thaoTac("duyet"); else tb("Bạn không có quyền duyệt ở dự án này.", true); return; }
            st.tqLoc = st.tqLoc === k ? null : k; veTq();
        }; });
        // danh sách người theo thẻ đang chọn
        var o = ct.querySelector("[data-tqds]"), ds = r.Ds || [], loc = st.tqLoc;
        if (!loc) o.innerHTML = "";
        else {
            var l = ds.filter(function (n) {
                if (loc === "hd") return n.GhiNhan && n.TT !== "V" && n.TT !== "P";
                if (loc === "bt") return (n.GhiNhan && n.Muon) || (!n.GhiNhan && !n.TT) || n.TT === "V";
                return n.KL > 0 || n.DinhMuc > 0;
            });
            if (loc === "bt") l.sort(function (a, b) { var m = function (n) { return n.TT === "V" ? 0 : !n.GhiNhan ? 1 : 2; }; return m(a) - m(b); });
            o.innerHTML = "<div class='dct-tqds'><div class='dau'><span>" + { hd: "Đang hiện diện", bt: "Bất thường", sl: "Sản lượng theo người" }[loc] + " · " + l.length + " người</span><button type='button' data-tqx aria-label='Đóng danh sách'>✕</button></div>" +
                (l.length ? l.map(function (n) {
                    var chip = n.TT === "V" ? "<span class='dct-chip do'>Vắng</span>" : n.TT === "P" ? "<span class='dct-chip'>Phép</span>" : !n.GhiNhan ? "<span class='dct-chip do'>Chưa chấm</span>"
                        : n.Muon ? "<span class='dct-chip do'>Muộn" + (n.GioVao ? " " + esc(n.GioVao) : "") + "</span>" : "<span class='dct-chip xanh'>" + (n.TT === "NN" ? "½ ngày" : "Có mặt") + (n.GioVao ? " " + esc(n.GioVao) : "") + "</span>";
                    var sl = loc === "sl" ? "<small>" + soVN(n.KL) + (n.DinhMuc > 0 ? " / " + soVN(n.DinhMuc) + " (" + Math.round(n.KL / n.DinhMuc * 100) + "%)" : "") + "</small>" : (n.OT ? "<small>+" + soVN(n.OT) + "h OT</small>" : "");
                    return "<div class='ng'><b>" + esc(n.HoTen) + (n.TenTo && !st.tqTo ? " <small>· " + esc(n.TenTo) + "</small>" : "") + "</b>" + sl + chip + (n.ChoDuyet ? "<span class='dct-chip'>chờ duyệt</span>" : "") + "</div>";
                }).join("") : "<div class='ng'><small>Không có ai.</small></div>") + "</div>";
            o.querySelector("[data-tqx]").onclick = function () { st.tqLoc = null; veTq(); };
        }
        // sai lệch cần xem trước (ưu tiên 1)
        var lech = (r.NgoaiLe || []).filter(function (n) { return n.UuTien === 1; }), oL = ct.querySelector("[data-tqlech]");
        var TEN_L = { GPS: "GPS", VUOTDM: "Vượt định mức", SAISOT: "Sai sót" };
        oL.innerHTML = lech.length ? "<div class='dct-lech'><b><i class='fa fa-exclamation-triangle'></i> Sai lệch cần xem trước (" + lech.length + ")</b>" +
            lech.slice(0, 6).map(function (n) { return "<div><span class='dct-chip do'>" + (TEN_L[n.Loai] || esc(n.Loai)) + "</span><span>" + (n.HoTen ? "<b>" + esc(n.HoTen) + "</b> — " : "") + esc(n.MoTa) + "</span><em>" + esc((n.Luc || "").slice(11, 16)) + "</em></div>"; }).join("") +
            (((x.Quyen || 0) & 4) === 4 ? "<button type='button' class='xem' data-tk2='duyet'><i class='fa fa-clipboard-check'></i> Mở Duyệt (sai lệch xếp đầu)</button>" : "") + "</div>" : "";
        var bx = oL.querySelector("[data-tk2]"); if (bx) bx.onclick = function () { thaoTac("duyet"); };
        // vừa xảy ra
        var sk = r.SuKien || [], oS = ct.querySelector("[data-tqsk]"), TEN_S = { VAO: "vào ca", RA: "ra ca", CHAN: "bị chặn", SL: "khai sản lượng" };
        oS.innerHTML = sk.length ? "<div class='dct-sk'><b><i class='fa fa-stream'></i> Vừa xảy ra</b>" + sk.slice(0, 10).map(function (e) {
            return "<div class='" + (e.Canh ? "canh" : "") + "'><em>" + esc((e.Luc || "").slice(11, 16)) + "</em><span><b>" + esc(e.HoTen) + "</b> " + (TEN_S[e.Loai] || esc(e.Loai)) + (e.ChiTiet ? " · " + esc(e.ChiTiet) : "") + (e.CoAnh ? " <i class='fa fa-camera' title='Có ảnh'></i>" : "") + "</span>" +
                (e.Lat != null ? "<a target='_blank' rel='noopener' href='https://www.google.com/maps?q=" + e.Lat + "," + e.Lon + "' title='Vị trí trên bản đồ'><i class='fa fa-map-marker-alt'></i></a>" : "") + "</div>";
        }).join("") + "</div>" : "";
    }
    function veViec(x) {
        var v = [];
        if (x.DangKyCho) v.push("<button type='button' data-viec='duyet'><i class='fa fa-user-plus' aria-hidden='true'></i>Duyệt <b>" + x.DangKyCho + "</b> người đăng ký mới</button>");
        if (x.NgayChoDuyet) v.push("<button type='button' data-viec='duyet'><i class='fa fa-clipboard-check' aria-hidden='true'></i>Duyệt <b>" + x.NgayChoDuyet + "</b> ngày công tự chấm</button>");
        if (x.MuaSamDangXuLy && moCN("ms", x)) v.push("<button type='button' data-viec='ms'><i class='fa fa-shopping-cart' aria-hidden='true'></i><b>" + x.MuaSamDangXuLy + "</b> đề xuất mua sắm đang xử lý</button>");
        if (x.ThieuLienHe) v.push("<button type='button' data-viec='thieu'><i class='fa fa-id-card' aria-hidden='true'></i>Bổ sung CCCD · SĐT cho <b>" + x.ThieuLienHe + "</b> người</button>");
        if (x.SoNguoi && (x.CoMatHomNay || 0) < x.SoNguoi && new Date().getHours() >= 9) v.push("<button type='button' data-viec='chua'><i class='fa fa-user-clock' aria-hidden='true'></i><b>" + (x.SoNguoi - (x.CoMatHomNay || 0)) + "</b> người chưa chấm hôm nay</button>");
        return v.length ? v.join("") : "<span class='xong'><i class='fa fa-check-circle' aria-hidden='true'></i>Không có việc chờ — mọi đăng ký và ngày công đã duyệt.</span>";
    }
    function ganViec() {
        st.el.querySelectorAll("[data-viec] button[data-viec]").forEach(function (b) {
            b.onclick = function () {
                var k = b.getAttribute("data-viec");
                if (k === "duyet") thaoTac("duyet");
                else if (k === "ms") { st.tab = "ms"; st.el.querySelectorAll(".dct-tab [data-tab]").forEach(function (o) { o.classList.toggle("on", o.getAttribute("data-tab") === "ms"); }); veTab(); }
                else { st.tab = "nld"; st.loc = k === "thieu" ? "thieu" : "chua"; st.el.querySelectorAll(".dct-tab [data-tab]").forEach(function (o) { o.classList.toggle("on", o.getAttribute("data-tab") === "nld"); }); veTab(); }
            };
        });
    }
    function sauKhiDong(chon, cb) {   // module khác đóng → tải lại số liệu
        var t = setInterval(function () { if (!st) { clearInterval(t); return; } if (!d.querySelector(chon)) { clearInterval(t); cb(); } }, 800);
    }
    function lamMoi() { if (!st) return; var da = st.da; api("dact-ds", { TuNgay: st.tu, DenNgay: st.den }).then(function (r) { if (!st) return; st.ds = (r && r.DuAn) || st.ds; sapDa(st.ds); veDs(); if (st.da === da) { var x = daHienTai(); if (x && x.ChucNang !== st.cnVe) { st.cnVe = x.ChucNang; veCt(); taiNld(); taiSl(); return; } if (x) { st.el.querySelector("[data-viec]").innerHTML = veViec(x); ganViec(); veViTri(); } taiTq(true); st.ms = null; st.td = null; if (st.tab === "ms" || st.tab === "td") veTab(); taiNld(); taiSl(); } }); }
    function thaoTac(k) {
        var id = st.da, x = daHienTai();
        if (k === "ms") { moPhieu(null); return x; }
        if (k === "bc") { moBaoCao(); return x; }
        if (k === "kh") { moKeHoach(); return x; }
        if (k === "dd" || k === "duyet" || k === "qr") {
            if (!w.SBChamNhanh) { tb("Chưa nạp chức năng Chấm công nhanh.", true); return; }
            w.SBChamNhanh.mo({ duAnId: id, tab: k === "qr" ? "the" : k }); sauKhiDong(".cn:not(.cn-nhung)", lamMoi);
        } else if (k === "sl" || k === "pc") {
            napJs("SBSanLuongNhanh", "/js/sb-sanluong-nhanh.js?v=1313av").then(function () { w.SBSanLuongNhanh.mo({ duAnId: id, tab: k === "pc" ? "pc" : undefined }); sauKhiDong(".sln-nen", lamMoi); }, function () { tb("Không tải được chức năng nhập nhanh sản lượng.", true); });
        } else if (k === "bt") {   // 07/12: bố trí công việc như «Cấu hình nhân sự dự án» (Phân bổ nhanh) — BE mở theo dự án được phân công
            w.sbDactId = id;
            napJs("SBPhanBo", "/js/sb-phanbo.js?v=1313av").then(function () { w.SBPhanBo.mo({ duAnId: id }); sauKhiDong(".pb-nen", lamMoi); }, function () { tb("Không tải được chức năng bố trí công việc.", true); });
        } else if (k === "so") {
            if (!w.SBBm12) { tb("Chưa nạp Sổ chấm công dự án.", true); return; }
            st.el.style.zIndex = "1045";   // Sổ (.b12 1050) nổi trên màn này, đóng sổ thì trả lại
            w.SBBm12.mo({ duAnId: id, thang: st.den.slice(0, 7) }); sauKhiDong(".b12", function () { if (st) st.el.style.zIndex = ""; lamMoi(); });
        }
        return x;
    }

    /* ---------- tải dữ liệu ---------- */
    function taiNld() {
        var id = st.da, ky = st.tu + st.den;
        api("dact-nld", { DuAnId: id, TuNgay: st.tu, DenNgay: st.den }).then(function (r) {
            if (!st || st.da !== id || st.tu + st.den !== ky) return;
            st.nld = r || { NguoiLaoDong: [], DangKyCho: [] }; veO(); if (st.tab === "nld" || st.tab === "tn") veTab();
        }, function (m) { if (st && st.da === id) { st.nld = { loi: m }; if (st.tab === "nld" || st.tab === "tn") veTab(); } });
    }
    function taiSl() {
        var id = st.da, ky = st.tu + st.den + st.nhom;
        api("dact-sl", { DuAnId: id, TuNgay: st.tu, DenNgay: st.den, Nhom: st.nhom }).then(function (r) {
            if (!st || st.da !== id || st.tu + st.den + st.nhom !== ky) return;
            st.sl = r || {}; veO(); if (st.tab === "tg" || st.tab === "cv") veTab();
        }, function (m) { if (st && st.da === id) { st.sl = { loi: m }; if (st.tab === "tg" || st.tab === "cv") veTab(); } });
    }
    function veO() {
        var ct = st.el.querySelector(".dct-ct"), s = st.sl, n = st.nld;
        var o = function (k, v) { var e = ct.querySelector("[data-o='" + k + "']"); if (e) e.textContent = v; };
        if (s && !s.loi) { o("ngay", so(s.SoNgay, 0) + " ngày"); var en = ct.querySelector("[data-o='ngay']"); if (en) en.title = so(s.SoNgay, 0) + " ngày có chấm công · " + so(s.SoNguoi, 0) + " người"; o("kl", s.KL ? so(s.KL) : "–"); o("tien", tien(s.Tien)); }
        if (n && !n.loi) o("nguoi", (n.NguoiLaoDong || []).filter(function (r) { return r.TrongDuAn; }).length);
    }

    /* ---------- tab ---------- */
    function veTab() {
        var ct = st.el.querySelector(".dct-ct"), cong = ct.querySelector("[data-cong]"), bang = ct.querySelector("[data-bang]"), dk = ct.querySelector("[data-dk]");
        if (!cong) return;
        dk.innerHTML = "";
        if (st.tab === "ms") { veMuaSam(); return; }
        if (st.tab === "td") { veTienDo(); return; }
        if (st.tab === "cp") { veChiPhi(); return; }
        if (st.tab === "nld" || st.tab === "tn") {
            var n = st.nld;
            cong.innerHTML = "<label class='tim'><i class='fa fa-search' aria-hidden='true'></i><input type='search' data-tim placeholder='Tìm tên, mã, CCCD, SĐT…' aria-label='Tìm người lao động' value='" + esc(st.tim) + "'></label>" +
                (st.tab === "nld" ? "<div class='dct-gat' role='group' aria-label='Lọc người lao động'>" +
                    [["tat", "Tất cả"], ["chua", "Chưa chấm hôm nay"], ["thieu", "Thiếu CCCD · SĐT"], ["ngoai", "Ngoài danh sách"]].map(function (l) { return "<button type='button' data-loc='" + l[0] + "' class='" + (st.loc === l[0] ? "on" : "") + "'>" + l[1] + "</button>"; }).join("") + "</div>" : "") +
                (st.tab === "nld" && coQuyen(2) ? "<button type='button' class='dct-nut chinh' data-themnld data-sb-cung='nl' title='Thêm người lao động vào dự án (chưa có hồ sơ thì tạo mới)'><i class='fa fa-user-plus' aria-hidden='true'></i> Thêm người lao động</button>" : "");
            var btn = cong.querySelector("[data-themnld]"); if (btn) btn.onclick = moThemNld;
            cong.querySelector("[data-tim]").oninput = function () { st.tim = this.value; veBangNld(); };
            cong.querySelectorAll("[data-loc]").forEach(function (b) { b.onclick = function () { st.loc = b.getAttribute("data-loc"); cong.querySelectorAll("[data-loc]").forEach(function (o) { o.classList.toggle("on", o === b); }); veBangNld(); }; });
            if (!n) { bang.innerHTML = "<div class='dct-rong'>Đang tải…</div>"; return; }
            if (n.loi) { bang.innerHTML = "<div class='dct-rong dct-loi'><i class='fa fa-exclamation-triangle'></i>" + esc(n.loi) + "</div>"; return; }
            if (st.tab === "nld" && (n.DangKyCho || []).length) {
                var x = daHienTai(), coDuyet = x && (x.Quyen & 4) === 4;
                dk.innerHTML = "<div class='dct-dk'><h5><i class='fa fa-user-plus' aria-hidden='true'></i>" + n.DangKyCho.length + " người đăng ký qua QR chờ duyệt" +
                    (coDuyet ? "<button type='button' class='dct-nut' data-dkduyet><i class='fa fa-clipboard-check' aria-hidden='true'></i> Duyệt</button>" : "") + "</h5><ul>" +
                    n.DangKyCho.slice(0, 12).map(function (r) {
                        var chip = w.SBCcSua ? w.SBCcSua.chipThieu(st.da, { Id: r.DangKyId, HoTen: r.HoTen, ThieuCCCD: !r.CCCD, ThieuSDT: !r.SDT }, "DK") : "";
                        return "<li>" + esc(r.HoTen || "") + "<small>" + esc(r.SDT || "") + (r.NgayDangKy ? " · " + ngayNgan(r.NgayDangKy.slice(0, 10)) : "") + "</small> " + chip + "</li>";
                    }).join("") + (n.DangKyCho.length > 12 ? "<li>… và " + (n.DangKyCho.length - 12) + " người</li>" : "") + "</ul></div>";
                var bd = dk.querySelector("[data-dkduyet]"); if (bd) bd.onclick = function () { thaoTac("duyet"); };
            }
            veBangNld();
        } else {
            cong.innerHTML = st.tab === "tg" ? "<div class='dct-gat' role='group' aria-label='Gom theo'>" +
                [["ngay", "Theo ngày"], ["tuan", "Theo tuần"], ["thang", "Theo tháng"]].map(function (l) { return "<button type='button' data-nhom='" + l[0] + "' class='" + (st.nhom === l[0] ? "on" : "") + "'>" + l[1] + "</button>"; }).join("") + "</div>" +
                "<button type='button' class='dct-nut' data-tqcc title='Bảng điểm danh tháng: có mặt / vắng / phép / chưa chấm từng ngày'><i class='fa fa-calendar-alt' aria-hidden='true'></i> Tổng hợp điểm danh</button>" : "";
            cong.querySelectorAll("[data-nhom]").forEach(function (b) { b.onclick = function () { st.nhom = b.getAttribute("data-nhom"); st.sl = null; veTab(); taiSl(); }; });
            var tq = cong.querySelector("[data-tqcc]"); if (tq) tq.onclick = function () { if (w.SBChamNhanh) { w.SBChamNhanh.mo({ duAnId: st.da, tab: "tq" }); sauKhiDong(".cn:not(.cn-nhung)", lamMoi); } };
            var s = st.sl;
            if (!s) { bang.innerHTML = "<div class='dct-rong'>Đang tải…</div>"; return; }
            if (s.loi) { bang.innerHTML = "<div class='dct-rong dct-loi'><i class='fa fa-exclamation-triangle'></i>" + esc(s.loi) + "</div>"; return; }
            if (st.tab === "tg") veBangTg(); else veBangCv();
        }
    }
    function locNld() {
        var q = (st.tim || "").trim().toLowerCase(), l = (st.nld && st.nld.NguoiLaoDong) || [];
        return l.filter(function (r) {
            if (q && !sbCo(((r.HoTen || "") + " " + (r.Ma || "") + " " + (r.CCCD || "") + " " + (r.SDT || "")), q)) return false;
            if (st.tab !== "nld") return true;
            if (st.loc === "thieu") return r.ThieuCCCD || r.ThieuSDT;
            if (st.loc === "chua") return r.TrongDuAn && !r.VaoHomNay && !r.DiemDanhHomNay;
            if (st.loc === "ngoai") return !r.TrongDuAn;
            return true;
        });
    }
    function ttHomNay(r) {
        var m = { CM: ["cm", "Có mặt"], NN: ["cm", "Nửa ngày"], V: ["v", "Vắng"], P: ["p", "Phép"] }[r.DiemDanhHomNay || ""];
        if (r.VaoHomNay) return "<span class='tt cm'><i class='fa fa-sign-in-alt' aria-hidden='true'></i>" + esc(r.VaoHomNay) + (r.RaHomNay ? " → " + esc(r.RaHomNay) : "") + "</span>";
        if (m) return "<span class='tt " + m[0] + "'>" + m[1] + "</span>";
        return r.TrongDuAn ? "<span class='tt ch'>Chưa chấm</span>" : "";
    }
    function veBangNld() {
        var bang = st.el.querySelector("[data-bang]"), l = locNld(), x = daHienTai(), coCham = x && (x.Quyen & 2) === 2;
        if (!l.length) { bang.innerHTML = "<div class='dct-rong'><i class='fa fa-users' aria-hidden='true'></i>" + ((st.nld.NguoiLaoDong || []).length ? "Không có người lao động khớp bộ lọc." : "Dự án chưa có người lao động — phân công hoặc cho người lao động quét mã QR để đăng ký.") + "</div>"; return; }
        var tong = { ngay: 0, gio: 0, kl: 0, tien: 0, chi: 0 };
        l.forEach(function (r) { tong.ngay += r.SoNgay || 0; tong.gio += (r.Gio || 0) + (r.GioOT || 0); tong.kl += r.KL || 0; tong.tien += r.Tien || 0; tong.chi += r.DaChiTra || 0; });
        var chip = function (r) { return w.SBCcSua && (r.ThieuCCCD || r.ThieuSDT) ? w.SBCcSua.chipThieu(st.da, { Id: r.NhanSuId, HoTen: r.HoTen, ThieuCCCD: r.ThieuCCCD, ThieuSDT: r.ThieuSDT }, "NS") : ""; };
        var nut = function (r) {
            return "<div class='tn'>" + (coCham ? "<button type='button' data-sua='" + esc(r.NhanSuId) + "' title='Sửa công " + esc(r.HoTen) + "' aria-label='Sửa công'><i class='fa fa-pen' aria-hidden='true'></i></button>" : "") +
                (coCham ? "<button type='button' data-giao='" + esc(r.NhanSuId) + "' title='Giao / đổi việc cho " + esc(r.HoTen) + "' aria-label='Giao việc'><i class='fa fa-briefcase' aria-hidden='true'></i></button>" : "") +
                (coCham ? "<button type='button' data-gio='" + esc(r.NhanSuId) + "' title='Sửa giờ vào / ra (có lịch sử)' aria-label='Sửa giờ vào, ra'><i class='fa fa-user-clock' aria-hidden='true'></i></button>" : "") +
                (!r.ThieuCCCD && !r.ThieuSDT && coCham ? "<button type='button' data-lh='" + esc(r.NhanSuId) + "' title='Cập nhật CCCD · SĐT' aria-label='Cập nhật CCCD, SĐT'><i class='fa fa-id-card' aria-hidden='true'></i></button>" : "") +
                "<button type='button' data-hs='" + esc(r.NhanSuId) + "' title='Xem hồ sơ' aria-label='Xem hồ sơ'><i class='fa fa-user' aria-hidden='true'></i></button></div>";
        };
        var h;
        if (st.tab === "tn") {
            l = l.slice().sort(function (a, b) { return (b.Tien || 0) - (a.Tien || 0); });
            var max = Math.max.apply(null, l.map(function (r) { return r.Tien || 0; }).concat([1]));
            h = "<table><thead><tr><th>#</th><th>Người lao động</th><th class='s'>Ngày công</th><th class='s an-dt'>Sản lượng</th><th class='s'>Thu nhập kỳ</th><th class='cot-thanh an-dt'></th><th class='s'>Đã chi trả</th><th class='s an-dt'>Bình quân/ngày</th></tr></thead><tbody>" +
                l.map(function (r, i) {
                    return "<tr><td>" + (i + 1) + "</td><td class='ten'><div style='display:flex;gap:8px;align-items:center;min-width:180px'>" + (w.SBChamNhanh && w.SBChamNhanh.qrNguoi && r.NhanSuId ? w.SBChamNhanh.qrNguoi(r.NhanSuId, st.da) : "") + "<div><b>" + esc(r.HoTen) + "</b><small>" + esc(r.Ma || "") + (r.TrongDuAn ? "" : " · ngoài danh sách") + "</small></div></div></td>" +
                        "<td class='s'>" + (r.SoNgay || "–") + "</td><td class='s an-dt'>" + (r.KL ? so(r.KL) : "–") + "</td><td class='s'><b>" + tien(r.Tien) + "</b></td>" +
                        "<td class='cot-thanh an-dt'><div class='thanh' style='width:" + Math.round(100 * (r.Tien || 0) / max) + "%'></div></td>" +
                        "<td class='s'>" + tien(r.DaChiTra) + "</td><td class='s an-dt'>" + (r.SoNgay ? tien((r.Tien || 0) / r.SoNgay) : "–") + "</td></tr>";
                }).join("") + "</tbody><tfoot><tr><td></td><td>Tổng " + l.length + " người</td><td class='s'>" + so(tong.ngay, 0) + "</td><td class='s an-dt'>" + so(tong.kl) + "</td><td class='s'>" + tien(tong.tien) + "</td><td class='an-dt'></td><td class='s'>" + tien(tong.chi) + "</td><td class='an-dt'></td></tr></tfoot></table>" +
                "<div style='padding:8px 10px;font-size:12px;color:var(--font-color,#7a869c)'>Thu nhập kỳ = tiền công chấm công sản lượng trong kỳ (tháng đã chi giữ số chốt). «Đã chi trả» = danh sách chi trả thời vụ các tháng trong kỳ.</div>";
        } else {
            h = "<table><thead><tr><th>Người lao động</th><th class='an-dt'>CCCD · SĐT</th><th>Hôm nay</th><th class='s'>Ngày</th><th class='s an-dt'>Giờ (OT)</th><th class='s an-dt'>Sản lượng</th><th class='s'>Thu nhập</th><th class='s'></th></tr></thead><tbody>" +
                l.map(function (r) {
                    return "<tr><td class='ten'><div style='display:flex;gap:8px;align-items:center;min-width:180px'>" + (w.SBChamNhanh && w.SBChamNhanh.qrNguoi && r.NhanSuId ? w.SBChamNhanh.qrNguoi(r.NhanSuId, st.da) : "") + "<div><b>" + esc(r.HoTen) + "</b><small>" + esc(r.Ma || "") + (r.TrongDuAn ? "" : " · ngoài danh sách") + (r.NgayCuoi ? " · công cuối " + ngayNgan(r.NgayCuoi) : "") + "</small>" + chip(r) + "</div></div></td>" +
                        "<td class='an-dt'>" + (r.CCCD ? esc(r.CCCD) : "<span style='color:var(--color-danger-text,#c0392b)'>— CCCD</span>") + "<br><small>" + (r.SDT ? esc(r.SDT) : "<span style='color:var(--color-danger-text,#c0392b)'>— SĐT</span>") + "</small></td>" +
                        "<td>" + ttHomNay(r) + "</td><td class='s'>" + (r.SoNgay || "–") + "</td>" +
                        "<td class='s an-dt'>" + (r.Gio ? so(r.Gio) + (r.GioOT ? " <small>(+" + so(r.GioOT) + ")</small>" : "") : "–") + "</td>" +
                        "<td class='s an-dt'>" + (r.KL ? so(r.KL) : "–") + "</td><td class='s'>" + tien(r.Tien) + "</td><td>" + nut(r) + "</td></tr>";
                }).join("") + "</tbody><tfoot><tr><td>" + l.length + " người</td><td class='an-dt'></td><td></td><td class='s'>" + so(tong.ngay, 0) + "</td><td class='s an-dt'>" + so(tong.gio) + "</td><td class='s an-dt'>" + so(tong.kl) + "</td><td class='s'>" + tien(tong.tien) + "</td><td></td></tr></tfoot></table>";
        }
        bang.innerHTML = h;
        var tim = function (id) { return l.filter(function (r) { return r.NhanSuId === id; })[0] || {}; };
        bang.querySelectorAll("[data-sua]").forEach(function (b) {
            b.onclick = function () {
                var r = tim(b.getAttribute("data-sua"));
                if (!w.sbCcSuaNhanh) { tb("Chưa nạp chức năng sửa công.", true); return; }
                var ng = r.NgayCuoi && r.NgayCuoi >= st.tu ? r.NgayCuoi : (st.den < homNay() ? st.den : homNay());
                w.sbCcSuaNhanh({ duAnId: st.da, nhanSuId: r.NhanSuId, hoTen: r.HoTen, tenDuAn: (daHienTai() || {}).TenDuAn, ngay: ng, xong: lamMoi });
            };
        });
        bang.querySelectorAll("[data-giao]").forEach(function (b) {
            b.onclick = function () {
                var r = tim(b.getAttribute("data-giao"));   // 08/12: giao / đổi việc cho đúng 1 người — mở bố trí công việc (SBPhanBo) lọc sẵn tên
                w.sbDactId = st.da;   // ngoại lệ quyền theo dự án được phân công (DaCuaToiQuyen.cs)
                napJs("SBPhanBo", "/js/sb-phanbo.js?v=1313av").then(function () { w.SBPhanBo.mo({ duAnId: st.da, tim: r.HoTen || r.Ma || "" }); sauKhiDong(".pb-nen", lamMoi); }, function () { tb("Không tải được chức năng bố trí công việc.", true); });
            };
        });
        bang.querySelectorAll("[data-gio]").forEach(function (b) { b.onclick = function () { moSuaGio(tim(b.getAttribute("data-gio"))); }; });
        bang.querySelectorAll("[data-lh]").forEach(function (b) {
            b.onclick = function () { var r = tim(b.getAttribute("data-lh")); if (w.SBCcSua) w.SBCcSua.lienHe({ duAnId: st.da, nhanSuId: r.NhanSuId, hoTen: r.HoTen, cccd: r.CCCD, sdt: r.SDT, xong: lamMoi }); };
        });
        bang.querySelectorAll("[data-hs]").forEach(function (b) {
            b.onclick = function () {
                var r = tim(b.getAttribute("data-hs"));
                napJs("SBNganXem", "/js/sb-nganxem.js?v=0712c").then(function () { w.SBNganXem.hoSo(r.NhanSuId, { ten: r.HoTen, dact: st.da }); }, function () { tb("Không mở được hồ sơ.", true); });
            };
        });
    }
    function veBangTg() {
        var bang = st.el.querySelector("[data-bang]"), s = st.sl, l = s.ThoiGian || [];
        if (!l.length) { bang.innerHTML = "<div class='dct-rong'><i class='fa fa-calendar' aria-hidden='true'></i>Chưa có chấm công trong kỳ " + esc(st.el.querySelector("[data-kychu]").textContent) + ".</div>"; return; }
        var max = Math.max.apply(null, l.map(function (r) { return r.Tien || 0; }).concat([1]));
        var nhan = function (k) {
            if (st.nhom === "thang") return "Tháng " + k.slice(5, 7) + "/" + k.slice(0, 4);
            if (st.nhom === "tuan") { var e = new Date(k + "T00:00:00"); e.setDate(e.getDate() + 6); return "Tuần " + ngayNgan(k) + " – " + ngayNgan(iso(e)); }
            return thu(k) + ", " + ngayVN(k);
        };
        bang.innerHTML = "<table><thead><tr><th>" + (st.nhom === "ngay" ? "Ngày" : st.nhom === "tuan" ? "Tuần" : "Tháng") + "</th><th class='s'>Số người</th>" + (st.nhom === "ngay" ? "" : "<th class='s an-dt'>Ngày</th>") +
            "<th class='s an-dt'>Giờ</th><th class='s an-dt'>OT</th><th class='s'>Sản lượng</th><th class='s'>Tiền công</th><th class='cot-thanh an-dt'></th></tr></thead><tbody>" +
            l.map(function (r) {
                return "<tr class='" + (st.nhom === "ngay" ? "bam" : "") + "' data-ky='" + esc(r.Ky) + "'" + (st.nhom === "ngay" ? " title='Bấm để xem / sửa công ngày này'" : "") + "><td>" + nhan(r.Ky) + "</td><td class='s'>" + so(r.SoNguoi, 0) + "</td>" +
                    (st.nhom === "ngay" ? "" : "<td class='s an-dt'>" + so(r.SoNgay, 0) + "</td>") + "<td class='s an-dt'>" + so(r.Gio) + "</td><td class='s an-dt'>" + (r.GioOT ? so(r.GioOT) : "–") + "</td>" +
                    "<td class='s'>" + (r.KL ? so(r.KL) : "–") + "</td><td class='s'>" + tien(r.Tien) + "</td><td class='cot-thanh an-dt'><div class='thanh' style='width:" + Math.round(100 * (r.Tien || 0) / max) + "%'></div></td></tr>";
            }).join("") + "</tbody><tfoot><tr><td>Tổng kỳ</td><td class='s'>" + so(s.SoNguoi, 0) + "</td>" + (st.nhom === "ngay" ? "" : "<td class='s an-dt'>" + so(s.SoNgay, 0) + "</td>") +
            "<td class='s an-dt'>" + so(s.Gio) + "</td><td class='s an-dt'>" + so(s.GioOT) + "</td><td class='s'>" + so(s.KL) + "</td><td class='s'>" + tien(s.Tien) + "</td><td class='an-dt'></td></tr></tfoot></table>";
        if (st.nhom === "ngay") bang.querySelectorAll("tr.bam").forEach(function (tr) {
            tr.onclick = function () {
                var x = daHienTai(); if (!w.sbCcSuaNhanh || !x) return;
                if ((x.Quyen & 2) !== 2) { tb("Bạn chỉ có quyền xem dự án này.", true); return; }
                w.sbCcSuaNhanh({ duAnId: st.da, tenDuAn: x.TenDuAn, ngay: tr.getAttribute("data-ky"), xong: lamMoi });
            };
        });
    }
    function veBangCv() {
        var bang = st.el.querySelector("[data-bang]"), s = st.sl, l = s.CongViec || [];
        if (!l.length) { bang.innerHTML = "<div class='dct-rong'><i class='fa fa-tasks' aria-hidden='true'></i>Chưa có sản lượng trong kỳ.</div>"; return; }
        var max = Math.max.apply(null, l.map(function (r) { return r.Tien || 0; }).concat([1]));
        bang.innerHTML = "<table><thead><tr><th>Công việc</th><th class='s'>Số người</th><th class='s an-dt'>Giờ</th><th class='s'>Sản lượng</th><th class='s'>Tiền công</th><th class='cot-thanh an-dt'></th></tr></thead><tbody>" +
            l.map(function (r) {
                return "<tr><td>" + esc(r.CongViec) + "</td><td class='s'>" + so(r.SoNguoi, 0) + "</td><td class='s an-dt'>" + so(r.Gio) + "</td><td class='s'>" + (r.KL ? so(r.KL) : "–") + "</td>" +
                    "<td class='s'>" + tien(r.Tien) + "</td><td class='cot-thanh an-dt'><div class='thanh' style='width:" + Math.round(100 * (r.Tien || 0) / max) + "%'></div></td></tr>";
            }).join("") + "</tbody><tfoot><tr><td>Tổng " + l.length + " công việc</td><td class='s'>" + so(s.SoNguoi, 0) + "</td><td class='s an-dt'>" + so(s.Gio) + "</td><td class='s'>" + so(s.KL) + "</td><td class='s'>" + tien(s.Tien) + "</td><td class='an-dt'></td></tr></tfoot></table>";
    }


    /* ---------- hộp nổi dùng chung (✕ / Esc / bấm nền đóng) ---------- */
    function hop(tieuDe, phu, than, chan, rong) {
        var nen = d.createElement("div"); nen.className = "dct-hop-nen";
        nen.innerHTML = "<div class='dct-hop' role='dialog' aria-modal='true' aria-label='" + esc(tieuDe) + "'" + (rong ? " style='width:min(" + rong + "px,100%)'" : "") + ">" +
            "<div class='d'><b>" + esc(tieuDe) + (phu ? "<small>" + esc(phu) + "</small>" : "") + "</b><button type='button' class='dct-nut dct-x' data-x title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='n'>" + than + "</div><div class='c'>" + (chan || "") + "<button type='button' class='dct-nut' data-x>Đóng</button></div></div>";
        d.body.appendChild(nen);
        var phim = function (e) { if (e.key === "Escape" && !d.querySelector(".ccs-hoi-nen,.k-window")) { e.preventDefault(); e.stopPropagation(); dong(); } };
        function dong() { d.removeEventListener("keydown", phim, true); nen.remove(); }
        d.addEventListener("keydown", phim, true);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        nen.querySelectorAll("[data-x]").forEach(function (b) { b.onclick = dong; });
        return { el: nen, dong: dong, q: function (s) { return nen.querySelector(s); } };
    }
    /* 07/12 (bản 5): hộp «Chức năng người quản lý» — ceo / toàn quyền tick mở thêm từng mục cho từng người, lưu ngay (có nhật ký) */
    function tenMuc(cn) { if (cn === "(theo nhóm)") return "theo nhóm mặc định"; if (!cn) return "chỉ việc chính"; return CN_MUC.filter(function (m) { return cn.indexOf("," + m[0] + ",") >= 0; }).map(function (m) { return m[2]; }).join(", ") || "chỉ việc chính"; }
    function chucNang(duAnId, xong) {
        css();
        var doi = false;
        var h = hop("Chức năng người quản lý chấm công", "Người chưa cấu hình riêng theo nhóm mặc định — tick ở từng người để cấu hình riêng", "<div class='dct-rong'>Đang tải…</div>", "", 820);
        var tenQ = function (q) { return (q & 8) ? "Toàn quyền" : (q & 4) ? "Chấm hộ + Duyệt" : "Chấm hộ"; };
        var ve = function (r) {
            var ds = (r && r.NguoiQuanLy) || [], n = h.q(".n");
            n.innerHTML = "<div class='dcn-goc'><b>Việc chính (luôn có):</b> Điểm danh · chấm hộ, Duyệt (nếu được quyền duyệt), Nhập sản lượng, Mã QR, danh sách Người lao động (thêm người, bổ sung CCCD · SĐT, sửa giờ). " +
                "Mục nào chưa mở thì người đó không thấy nút / tab và máy chủ cũng chặn.</div>" +
                // 07/12 Đợt 3: NHÓM MẶC ĐỊNH — người chưa cấu hình riêng (ở mọi dự án) dùng nhóm này; ceo / quản trị sửa
                "<div class='dcn-nguoi dcn-nhom' data-nhom='1'><div class='dcn-ten'><b><i class='fa fa-users-cog' aria-hidden='true'></i> Nhóm mặc định — Người quản lý chấm công dự án</b><small>Áp cho mọi người quản lý chấm công chưa cấu hình riêng, ở mọi dự án" +
                (r && r.NhomNgaySua ? " · sửa " + esc(r.NhomNgaySua.slice(8, 10) + "/" + r.NhomNgaySua.slice(5, 7) + " " + r.NhomNgaySua.slice(11)) + " bởi " + esc(r.NhomNguoiSua || "") : "") +
                (r && r.SuaNhom ? "" : " · chỉ ceo / quản trị sửa được nhóm") + "</small></div><div class='dcn-muc'>" + CN_MUC.map(function (m) {
                    var on = ((r && r.NhomMacDinh) || "").indexOf("," + m[0] + ",") >= 0;
                    return "<label class='" + (on ? "on" : "") + "' title='" + esc(m[3]) + "'><input type='checkbox' value='" + m[0] + "'" + (on ? " checked" : "") + (r && r.SuaNhom ? "" : " disabled") + "><i class='fa " + m[1] + "' aria-hidden='true'></i><span>" + m[2] + "</span></label>";
                }).join("") + "</div></div>" +
                (ds.length ? "<div class='dcn'>" + ds.map(function (p) {
                    var toan = (p.Quyen & 8) === 8 && !!p.TaiKhoan, cn = p.ChucNang || "";
                    var nhan = toan ? "" : p.TheoNhom ? "<span class='dcn-tag'>Theo nhóm</span>" : "<span class='dcn-tag rieng'>Riêng</span><button type='button' class='dct-nut dcn-venhom' data-venhom title='Bỏ cấu hình riêng, dùng lại nhóm mặc định'><i class='fa fa-undo' aria-hidden='true'></i> Theo nhóm</button>";
                    return "<div class='dcn-nguoi' data-ql='" + esc(p.QuanLyId) + "'><div class='dcn-ten'><b>" + esc(p.HoTen) + nhan + "</b><small>" + (p.TatCaDuAn ? "Mọi dự án · " : "") + tenQ(p.TaiKhoan ? p.Quyen : p.Quyen & 7) +
                        (p.TaiKhoan ? " · TK " + esc(p.TaiKhoan) : " · không tài khoản (quét mã chung)") + (p.NgaySua ? " · sửa " + esc(p.NgaySua.slice(8, 10) + "/" + p.NgaySua.slice(5, 7) + " " + p.NgaySua.slice(11)) + " bởi " + esc(p.NguoiSua || "") : "") + "</small></div>" +
                        (toan ? "<div class='dcn-toan'><i class='fa fa-check-circle' aria-hidden='true'></i> Toàn quyền — dùng được mọi chức năng.</div>" :
                            "<div class='dcn-muc'>" + CN_MUC.map(function (m) {
                                var on = cn.indexOf("," + m[0] + ",") >= 0;
                                return "<label class='" + (on ? "on" : "") + "' title='" + esc(m[3]) + "'><input type='checkbox' value='" + m[0] + "'" + (on ? " checked" : "") + "><i class='fa " + m[1] + "' aria-hidden='true'></i><span>" + m[2] + "</span></label>";
                            }).join("") + "</div><div class='dcn-nhanh'><button type='button' class='dct-nut' data-tat>Mở tất cả</button><button type='button' class='dct-nut' data-bo>Chỉ việc chính</button></div>") + "</div>";
                }).join("") + "</div>" : "<div class='dct-rong'>Dự án chưa phân công người quản lý chấm công — giao người ở Chấm công nhanh › Phân công.</div>") +
                ((r && r.LichSu && r.LichSu.length) ? "<div class='dcn-ls'><b>Lịch sử thay đổi</b>" + r.LichSu.map(function (l) {
                    return "<div>" + esc(l.ThoiGian ? l.ThoiGian.slice(8, 10) + "/" + l.ThoiGian.slice(5, 7) + " " + l.ThoiGian.slice(11) : "") + " · " + esc(l.Nguoi || "") + " · <b style='display:inline'>" + esc(l.HoTen || "") + "</b>: " + esc(tenMuc(l.Cu)) + " → " + esc(tenMuc(l.Moi)) + "</div>";
                }).join("") + "</div>" : "");
            n.querySelectorAll(".dcn-nguoi").forEach(function (box) {
                var laNhom = box.hasAttribute("data-nhom");
                var vn = box.querySelector("[data-venhom]");
                if (vn) vn.onclick = function () { box.classList.add("dang"); api("dact-cn-theonhom", { DuAnId: duAnId, QuanLyId: box.getAttribute("data-ql") }).then(function (r2) { doi = true; tb("Đã cho dùng lại nhóm mặc định."); ve(r2); }, function (m) { tb(m, true); ve(r); }); };
                var luu = function () {
                    var v = [].map.call(box.querySelectorAll("input:checked"), function (c) { return c.value; }).join(",");
                    box.classList.add("dang");
                    (laNhom ? api("dact-cn-nhom", { DuAnId: duAnId, ChucNang: v }) : api("dact-cn-luu", { DuAnId: duAnId, QuanLyId: box.getAttribute("data-ql"), ChucNang: v })).then(function (r2) { doi = true; tb("Đã lưu chức năng."); ve(r2); }, function (m) { tb(m, true); ve(r); });
                };
                box.querySelectorAll("input").forEach(function (c) { c.onchange = luu; });
                var bt = box.querySelector("[data-tat]"), bb = box.querySelector("[data-bo]");
                if (bt) bt.onclick = function () { box.querySelectorAll("input").forEach(function (c) { c.checked = true; }); luu(); };
                if (bb) bb.onclick = function () { box.querySelectorAll("input").forEach(function (c) { c.checked = false; }); luu(); };
            });
        };
        api("dact-cn-ds", { DuAnId: duAnId }).then(ve, function (m) { h.q(".n").innerHTML = "<div class='dct-rong dct-loi'><i class='fa fa-exclamation-triangle'></i>" + esc(m) + "</div>"; });
        var t = setInterval(function () { if (!h.el.isConnected) { clearInterval(t); if (doi && xong) xong(); } }, 500);
        return h;
    }
    function coQuyen(bit) { var x = daHienTai(); return !!x && ((x.Quyen || 0) & bit) === bit; }

    /* ---------- vị trí công trường ---------- */
    // 17/12: link / toạ độ / tìm địa chỉ / GPS / vòng bán kính qua thành phần bản đồ chung SBBanDo (site.js)
    function gmLink(la, lo) { return w.SBBanDo.linkGoogle(la, lo); }
    function veViTri() {
        var o = st.el.querySelector("[data-vt]"), x = daHienTai(); if (!o || !x) return;
        var co = x.Lat != null && x.Lon != null, sua = coQuyen(2) && moCN("vt", x);
        o.className = "dct-vt" + (co ? "" : " chua");
        // 07/12: mã QR chung chấm công của dự án hiện luôn ở đầu dải (sb-chamnhanh.js tự vẽ + bấm = xem lớn · gửi Zalo · in; chưa có mã / không quyền thì tự ẩn)
        var qr = "";   // 07/12: QR dự án đã ở đầu chi tiết cạnh tên — không gắn ô thứ hai cùng dự án (nguyên tắc không trùng)
        o.innerHTML = qr + "<i class='fa fa-map-marker-alt' aria-hidden='true'></i><div class='nd'><b>" + (co ? esc(x.DiaChi || ("Toạ độ " + Number(x.Lat).toFixed(5) + ", " + Number(x.Lon).toFixed(5))) : "Chưa đặt vị trí công trường") + "</b><small>" +
            (co ? "Bán kính chấm công " + (x.BanKinhM || 300) + " m — chấm ngoài bán kính có cảnh báo «xa công trường»" : "Đặt vị trí để chấm công QR / điểm danh cảnh báo được người ở xa công trường") + "</small></div>" +
            (co ? "<a class='dct-nut' target='_blank' rel='noopener' href='" + gmLink(x.Lat, x.Lon) + "' title='Mở Google Maps'><i class='fab fa-google' aria-hidden='true'></i><span class='an-dt'> Google Maps</span></a>" : "") +
            "<button type='button' class='dct-nut" + (co ? "" : " chinh") + "' data-vtmo><i class='fa fa-map-marked-alt' aria-hidden='true'></i> " + (sua ? (co ? "Sửa vị trí" : "Đặt vị trí") : "Xem bản đồ") + "</button>";
        if (!co && !sua) o.querySelector("[data-vtmo]").remove();
        var b = o.querySelector("[data-vtmo]"); if (b) b.onclick = moViTri;
        if (qr && w.SBChamNhanh.qrQuet) w.SBChamNhanh.qrQuet();
    }
    function moViTri() {
        var x = daHienTai(); if (!x) return;
        var sua = coQuyen(2) && moCN("vt", x), la = x.Lat != null ? Number(x.Lat) : null, lo = x.Lon != null ? Number(x.Lon) : null, bk = x.BanKinhM || 300, map = null;
        // 17/12/2026 P1 «một lối đặt vị trí dự án»: người được sửa dùng cửa sổ chung (site.js SBBanDo.moViTriDuAn — điểm chính + địa chỉ + bán kính + điểm thi công phụ); xem thì giữ khung bản đồ chỉ đọc dưới đây
        if (sua && w.SBBanDo && w.SBBanDo.moViTriDuAn)
            return w.SBBanDo.moViTriDuAn(x.Id || st.da, { ten: x.MaDuAn + " — " + x.TenDuAn, gpsNgay: la == null, xong: function (r) {
                x.Lat = r.Lat; x.Lon = r.Lon; x.BanKinhM = r.BanKinhM; if (r.DiaChi) x.DiaChi = r.DiaChi; veViTri();
            } });
        var h = hop(sua ? "Vị trí công trường" : "Bản đồ công trường", x.MaDuAn + " — " + x.TenDuAn,
            "<div class='dct-luoi'><label class='rong2'>Địa chỉ công trường<input data-v='DiaChi' maxlength='500' placeholder='Số nhà, đường, xã / phường, tỉnh' value='" + esc(x.DiaChi || "") + "'" + (sua ? "" : " disabled") + "></label>" +
            "<label>Vĩ độ (lat)<input data-v='Lat' inputmode='decimal' value='" + (la != null ? la : "") + "'" + (sua ? "" : " disabled") + "></label>" +
            "<label>Kinh độ (lon)<input data-v='Lon' inputmode='decimal' value='" + (lo != null ? lo : "") + "'" + (sua ? "" : " disabled") + "></label>" +
            "<label>Bán kính chấm công (m)<input data-v='BanKinhM' type='number' min='50' max='5000' step='10' value='" + bk + "'" + (sua ? "" : " disabled") + "></label></div>" +
            (sua ? "<div class='dct-hang'><button type='button' class='dct-nut' data-gps><i class='fa fa-location-arrow' aria-hidden='true'></i> Vị trí hiện tại</button>" +
                "<button type='button' class='dct-nut' data-link><i class='fab fa-google' aria-hidden='true'></i> Dán link Google Maps</button>" +
                "<button type='button' class='dct-nut' data-tim><i class='fa fa-search-location' aria-hidden='true'></i> Tìm theo địa chỉ</button></div>" +
                "<div class='dct-meo'>Bấm lên bản đồ để đặt ghim. Vòng tròn là phạm vi chấm công. Vị trí cũ được lưu vào nhật ký trước khi đổi.</div>" : "") +
            "<div class='dct-map' data-map></div>",
            sua ? "<button type='button' class='dct-nut chinh' data-luu><i class='fa fa-save' aria-hidden='true'></i> Lưu vị trí</button>" : "", 900);
        var v = function (k) { return h.q("[data-v='" + k + "']"); };
        function ve(giuKhung) {
            var el = h.q("[data-map]"); if (!w.kendo || !$.fn.kendoMap || !w.SBBanDo) { el.innerHTML = "<div class='dct-rong'>Không nạp được bản đồ — vẫn nhập toạ độ / dán link được.</div>"; return; }
            var tam = la != null ? [la, lo] : [10.95, 106.82], z = la != null ? 16 : 9;
            if (map && giuKhung) { var c = map.center(); tam = [c.lat, c.lng]; z = map.zoom(); }
            var lop = [];
            if (la != null) lop.push(w.SBBanDo.vong(la, lo, Number(v("BanKinhM").value) || bk), w.SBBanDo.lopGhim([{ vt: [la, lo], t: x.TenDuAn }], { titleField: "t" }));
            map = w.SBBanDo.tao(el, { tam: tam, z: z, minZoom: 3, maxZoom: 19, zoom: true, lop: lop,
                markerActivate: function (e) { w.SBBanDo.ghim(e.marker, "dct-ghim"); },
                click: function (e) { if (sua) dat(e.location.lat, e.location.lng, true); } });
        }
        function dat(a, b, giu) { la = Math.round(a * 1e7) / 1e7; lo = Math.round(b * 1e7) / 1e7; v("Lat").value = la; v("Lon").value = lo; ve(giu); }
        ve(false);
        if (!sua) return;
        v("Lat").onchange = v("Lon").onchange = function () { var a = Number(String(v("Lat").value).replace(",", ".")), b = Number(String(v("Lon").value).replace(",", ".")); if (isFinite(a) && isFinite(b) && Math.abs(a) <= 90 && Math.abs(b) <= 180 && v("Lat").value !== "" && v("Lon").value !== "") dat(a, b, false); };
        v("BanKinhM").onchange = function () { if (la != null) ve(true); };
        h.q("[data-gps]").onclick = function () {
            tb("Đang lấy vị trí hiện tại…");
            w.SBBanDo.gps().done(function (g) { dat(g.lat, g.lon, false); tb("Đã lấy vị trí hiện tại (±" + Math.round(g.acc) + " m) — bấm Lưu để ghi."); }).fail(function (m) { tb(m, true); });
        };
        h.q("[data-link]").onclick = function () {
            w.SBBanDo.hoiLink("Vị trí công trường «" + x.TenDuAn + "» theo link Google Maps").done(function (r) { dat(r.lat, r.lon, false); tb("Đã đọc toạ độ từ link — bấm Lưu để ghi."); }).fail(function (m) { if (m) tb(m, true); });
        };
        h.q("[data-tim]").onclick = function () {
            var q0 = (v("DiaChi").value || "").trim(); if (!q0) { tb("Nhập địa chỉ công trường trước.", true); v("DiaChi").focus(); return; }
            w.SBBanDo.timDiaChi(q0).done(function (t) { dat(t.lat, t.lon, false); tb("Đã tìm thấy — kiểm tra ghim rồi bấm Lưu."); }).fail(function (m) { tb(m, true); });
        };
        h.q("[data-luu]").onclick = function () {
            if (la == null || lo == null) { tb("Chưa chọn vị trí trên bản đồ.", true); return; }
            var nut = this; nut.disabled = true;
            api("dact-vitri", { DuAnId: st.da, Lat: la, Lon: lo, BanKinhM: Number(v("BanKinhM").value) || 300, DiaChi: v("DiaChi").value }).then(function (r) {
                x.Lat = r.Lat; x.Lon = r.Lon; x.BanKinhM = r.BanKinhM; x.DiaChi = r.DiaChi || x.DiaChi; h.dong(); veViTri(); tb("Đã lưu vị trí công trường (bán kính " + r.BanKinhM + " m).");
            }, function (m) { nut.disabled = false; tb(m, true); });
        };
    }

    /* ---------- mua sắm · thiết bị ---------- */
    var TTMS = { 0: ["Nháp", ""], 1: ["Chờ duyệt", "w"], 2: ["Đã duyệt", "g"], 3: ["Trả về", "d"], 4: ["Đã đặt hàng", "p"], 5: ["Đã nhận hàng", "g"], 6: ["Huỷ", ""] }, UTMS = { 1: "Gấp", 2: "Thường", 3: "Không gấp" };
    function msApi(lenh, o) {
        return $.ajax({ url: "/ChamCongNhanVien/DaCuaToiMuaSam/" + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify($.extend({ DuAnId: st.da }, o || {})), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; }, function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function veMuaSam() {
        var ct = st.el.querySelector(".dct-ct"), cong = ct.querySelector("[data-cong]"), bang = ct.querySelector("[data-bang]");
        cong.innerHTML = (coQuyen(2) ? "<button type='button' class='dct-nut chinh' data-msmoi><i class='fa fa-plus' aria-hidden='true'></i> Đề xuất mua sắm</button>" : "") +
            "<span class='dct-meo'>Người quản lý lập / gửi đề xuất cho dự án; lãnh đạo, kế toán duyệt và đặt hàng ở màn Đề xuất mua hàng.</span>";
        var b = cong.querySelector("[data-msmoi]"); if (b) b.onclick = function () { moPhieu(null); };
        if (!st.ms) {
            bang.innerHTML = "<div class='dct-rong'>Đang tải…</div>"; var id = st.da;
            api("dact-ms", { DuAnId: id }).then(function (r) { if (!st || st.da !== id) return; st.ms = r || {}; if (st.tab === "ms") veMuaSam(); },
                function (m) { if (st && st.da === id) bang.innerHTML = "<div class='dct-rong dct-loi'>" + esc(m) + "</div>"; });
            return;
        }
        var dx = st.ms.DeXuat || [], tbi = st.ms.ThietBi || [];
        bang.innerHTML = "<h6>Đề xuất mua sắm (" + dx.length + ")</h6>" + (dx.length ? "<table><thead><tr><th>Số</th><th>Tiêu đề</th><th class='an-dt'>Người đề nghị</th><th class='an-dt'>Cần ngày</th><th class='s'>Tổng tiền</th><th>Trạng thái</th></tr></thead><tbody>" +
            dx.map(function (r) { var t = TTMS[r.TrangThaiId] || TTMS[0]; return "<tr class='bam' data-ms='" + esc(r.Id) + "' title='Bấm để xem / sửa'><td><b>" + esc(r.SoDeXuat) + "</b><br><small>" + ngayVN(r.NgayDeXuat) + "</small></td><td>" + esc(r.TieuDe) + (r.DoUuTien === 1 ? " <span class='dct-pill d'>Gấp</span>" : "") + "<br><small>" + (r.SoDong || 0) + " dòng hàng</small></td>" +
                "<td class='an-dt'>" + esc(r.NguoiDeNghi || "") + "</td><td class='an-dt'>" + ngayVN(r.NgayCanHang) + "</td><td class='s'>" + tien(r.TongTien) + "</td><td><span class='dct-pill " + t[1] + "'>" + t[0] + "</span></td></tr>"; }).join("") + "</tbody></table>"
            : "<div class='dct-rong' style='min-height:120px'><i class='fa fa-shopping-cart' aria-hidden='true'></i>Chưa có đề xuất mua sắm cho dự án.</div>") +
            "<h6>Thiết bị · tài sản đang giao cho dự án (" + tbi.filter(function (r) { return !r.NgayThuHoi; }).length + ")</h6>" + (tbi.length ? "<table><thead><tr><th>Thiết bị</th><th class='s'>SL</th><th>Người nhận</th><th class='an-dt'>Điểm thi công</th><th class='an-dt'>Ngày giao</th></tr></thead><tbody>" +
            tbi.map(function (r) { return "<tr" + (r.NgayThuHoi ? " style='opacity:.55'" : "") + "><td><b>" + esc(r.TenThietBi || "") + "</b><br><small>" + esc([r.NhomThietBi, r.SoSerial].filter(Boolean).join(" · ")) + "</small></td><td class='s'>" + so(r.SoLuong) + "</td><td>" + esc(r.NguoiNhan || "") + "</td><td class='an-dt'>" + esc(r.DiemThiCong || "") + "</td><td class='an-dt'>" + ngayVN(r.NgayGiao) + (r.NgayThuHoi ? "<br><small>thu hồi " + ngayVN(r.NgayThuHoi) + "</small>" : "") + "</td></tr>"; }).join("") + "</tbody></table>"
            : "<div class='dct-rong' style='min-height:120px'><i class='fa fa-tools' aria-hidden='true'></i>Chưa có thiết bị giao cho dự án.</div>");
        bang.querySelectorAll("[data-ms]").forEach(function (tr) { tr.onclick = function () { moPhieu(tr.getAttribute("data-ms")); }; });
    }
    function moPhieu(id) {
        var x = daHienTai(); if (!x) return;
        $.when(msApi("danh-muc"), id ? msApi("chi-tiet", { Id: id }) : null).then(function (dm, p) {
            p = p || { TrangThaiId: 0, DoUuTien: 2, ChiTiet: [{}, {}, {}], LichSu: [] };
            var tt = Number(p.TrangThaiId) || 0, sua = coQuyen(2) && (tt === 0 || tt === 3), dis = sua ? "" : " disabled", t = TTMS[tt] || TTMS[0];
            var dong = function (r) { r = r || {}; return "<tr><td><input data-f='TenHang' maxlength='500' value='" + esc(r.TenHang || "") + "' placeholder='Tên vật tư / thiết bị'" + dis + "></td><td class='an-dt'><input data-f='QuyCach' maxlength='500' value='" + esc(r.QuyCach || "") + "'" + dis + "></td>" +
                "<td style='width:80px'><input data-f='DonViTinh' maxlength='50' value='" + esc(r.DonViTinh || "") + "'" + dis + "></td><td style='width:90px'><input data-f='SoLuong' inputmode='decimal' value='" + (r.SoLuong != null ? r.SoLuong : "") + "'" + dis + "></td>" +
                "<td style='width:130px'><input data-f='DonGia' inputmode='numeric' value='" + (r.DonGia ? Math.round(r.DonGia) : "") + "' placeholder='ước tính'" + dis + "></td>" + (sua ? "<td style='width:44px'><button type='button' class='bo' aria-label='Bỏ dòng' title='Bỏ dòng'>✕</button></td>" : "") + "</tr>"; };
            var h = hop(id ? "Đề xuất " + (p.SoDeXuat || "") : "Đề xuất mua sắm mới", x.MaDuAn + " — " + x.TenDuAn + (id ? " · " + t[0] : ""),
                "<div class='dct-luoi'><label class='rong2'>Tiêu đề *<input data-h='TieuDe' maxlength='500' value='" + esc(p.TieuDe || "") + "' placeholder='VD: Mua vật tư thi công tuần 2'" + dis + "></label>" +
                "<label>Ngày cần hàng<input type='date' data-h='NgayCanHang' value='" + esc(String(p.NgayCanHang || "").slice(0, 10)) + "'" + dis + "></label>" +
                "<label>Ưu tiên<select data-h='DoUuTien'" + dis + ">" + [1, 2, 3].map(function (k) { return "<option value='" + k + "'" + (Number(p.DoUuTien) === k ? " selected" : "") + ">" + UTMS[k] + "</option>"; }).join("") + "</select></label>" +
                "<label class='rong2'>Nhà cung cấp dự kiến<select data-h='NhaCungCapId'" + dis + "><option value=''>(chưa chọn)</option>" + ((dm && dm.NhaCungCap) || []).map(function (n) { return "<option value='" + esc(n.Id) + "'" + (String(n.Id) === String(p.NhaCungCapId || "") ? " selected" : "") + ">" + esc(n.TenGoi || n.Ten || "") + "</option>"; }).join("") + "</select></label>" +
                "<label class='rong2'>Lý do / mục đích<input data-h='LyDo' maxlength='4000' value='" + esc(p.LyDo || "") + "' placeholder='Phục vụ hạng mục…'" + dis + "></label></div>" +
                "<div style='overflow:auto'><table><thead><tr><th>Tên hàng *</th><th class='an-dt'>Quy cách</th><th>ĐVT</th><th>Số lượng</th><th>Đơn giá (đ)</th>" + (sua ? "<th></th>" : "") + "</tr></thead><tbody data-dong>" +
                (p.ChiTiet && p.ChiTiet.length ? p.ChiTiet : [{}]).map(dong).join("") + "</tbody></table></div>" +
                "<div class='dct-hang' style='align-items:center'>" + (sua ? "<button type='button' class='dct-nut' data-them><i class='fa fa-plus' aria-hidden='true'></i> Thêm dòng</button>" : "") + "<span style='margin-left:auto'>Tổng ước tính: <b data-tong>0</b> đ</span></div>" +
                (p.LichSu && p.LichSu.length ? "<details><summary class='dct-meo' style='cursor:pointer'>Lịch sử xử lý (" + p.LichSu.length + ")</summary><ul class='dct-meo'>" + p.LichSu.map(function (l) { return "<li>" + esc(String(l.NgayTao || "").replace("T", " ").slice(0, 16)) + " · <b>" + esc(l.NguoiThaoTac || "") + "</b> · " + esc(l.HanhDong || "") + (l.YKien ? " — " + esc(l.YKien) : "") + "</li>"; }).join("") + "</ul></details>" : "") +
                (!coQuyen(2) ? "<div class='dct-meo'>Bạn chỉ có quyền xem dự án này.</div>" : !sua ? "<div class='dct-meo'>Phiếu đã gửi — lãnh đạo / kế toán xử lý ở màn Đề xuất mua hàng.</div>" : ""),
                sua ? "<button type='button' class='dct-nut' data-luu='0'><i class='fa fa-save' aria-hidden='true'></i> Lưu nháp</button><button type='button' class='dct-nut chinh' data-luu='1'><i class='fa fa-paper-plane' aria-hidden='true'></i> Gửi duyệt</button>" : "", 980);
            var soN = function (s0) { s0 = String(s0 || "").replace(/\s/g, ""); if (s0.indexOf(",") >= 0) s0 = s0.replace(/\./g, "").replace(",", "."); else if (/^\d{1,3}(\.\d{3})+$/.test(s0)) s0 = s0.replace(/\./g, ""); return Number(s0) || 0; };
            function tinh() { var t0 = 0; h.el.querySelectorAll("[data-dong] tr").forEach(function (tr) { t0 += soN(tr.querySelector("[data-f=SoLuong]").value) * soN(tr.querySelector("[data-f=DonGia]").value); }); h.q("[data-tong]").textContent = tien(t0) === "–" ? "0" : tien(t0); }
            tinh();
            h.el.addEventListener("input", tinh);
            h.el.addEventListener("click", function (e) { var b = e.target.closest(".bo"); if (b) { var tr = b.closest("tr"); if (h.el.querySelectorAll("[data-dong] tr").length > 1) tr.remove(); else tr.querySelectorAll("input").forEach(function (i) { i.value = ""; }); tinh(); } });
            if (!sua) return;
            h.q("[data-them]").onclick = function () { h.q("[data-dong]").insertAdjacentHTML("beforeend", dong({})); h.q("[data-dong] tr:last-child input").focus(); };
            h.el.querySelectorAll("[data-luu]").forEach(function (nut) {
                nut.onclick = function () {
                    var g = function (k) { return h.q("[data-h='" + k + "']").value; }, ct = [];
                    h.el.querySelectorAll("[data-dong] tr").forEach(function (tr) {
                        var f = function (k) { return tr.querySelector("[data-f='" + k + "']").value.trim(); };
                        if (f("TenHang")) ct.push({ TenHang: f("TenHang"), QuyCach: f("QuyCach"), DonViTinh: f("DonViTinh"), SoLuong: soN(f("SoLuong")), DonGia: soN(f("DonGia")), ThueVAT: 0 });
                    });
                    if (!g("TieuDe").trim()) { tb("Nhập tiêu đề đề xuất.", true); h.q("[data-h=TieuDe]").focus(); return; }
                    if (!ct.length) { tb("Nhập ít nhất một dòng hàng.", true); return; }
                    var gui = nut.getAttribute("data-luu") === "1";
                    h.el.querySelectorAll("[data-luu]").forEach(function (b2) { b2.disabled = true; });
                    msApi("luu", { Id: id || null, TieuDe: g("TieuDe").trim(), NgayCanHang: g("NgayCanHang") || null, DoUuTien: Number(g("DoUuTien")) || 2, NhaCungCapId: g("NhaCungCapId") || null, LyDo: g("LyDo"), ChiTiet: ct, GuiLuon: gui })
                        .then(function () { h.dong(); st.ms = null; tb(gui ? "Đã gửi đề xuất mua sắm — chờ lãnh đạo duyệt." : "Đã lưu nháp đề xuất."); lamMoi(); if (st && st.tab !== "ms") { st.tab = "ms"; veCt(); } },
                            function (m) { h.el.querySelectorAll("[data-luu]").forEach(function (b2) { b2.disabled = false; }); tb(m, true); });
                };
            });
        }, function (m) { tb(m, true); });
    }

    /* ---------- tiến độ · hợp đồng ---------- */
    var DG = { DUNG: ["Đúng tiến độ", "g"], CHAM: ["Chậm", "w"], RUIRO: ["Rủi ro", "d"] };
    function veTienDo() {
        var ct = st.el.querySelector(".dct-ct"), cong = ct.querySelector("[data-cong]"), bang = ct.querySelector("[data-bang]");
        cong.innerHTML = (coQuyen(2) ? "<button type='button' class='dct-nut chinh' data-bcmoi><i class='fa fa-chart-line' aria-hidden='true'></i> Báo cáo tiến độ hôm nay</button>" : "") +
            "<span class='dct-meo'>Người quản lý báo cáo; lãnh đạo xem và cho ý kiến chỉ đạo ở màn Tiến độ dự án.</span>";
        var b = cong.querySelector("[data-bcmoi]"); if (b) b.onclick = moBaoCao;
        if (!st.td) {
            bang.innerHTML = "<div class='dct-rong'>Đang tải…</div>"; var id = st.da;
            api("dact-tdhd", { DuAnId: id }).then(function (r) { if (!st || st.da !== id) return; st.td = r || {}; if (st.tab === "td") veTienDo(); },
                function (m) { if (st && st.da === id) bang.innerHTML = "<div class='dct-rong dct-loi'>" + esc(m) + "</div>"; });
            return;
        }
        var t = st.td, bc = t.BaoCao || [], hd = t.HopDong || [], ls = t.LichSuTienDo || [];
        var pt = Math.max(0, Math.min(100, Number(t.TienDo) || 0));
        bang.innerHTML = "<div style='padding:10px'><div style='display:flex;align-items:center;gap:10px;flex-wrap:wrap'><b style='font-size:22px;color:var(--text-title-color,#35445c)'>" + so(pt) + "%</b>" +
            "<div style='flex:1 1 200px;height:10px;border-radius:5px;background:var(--bg-color,#eef1f5);overflow:hidden'><div style='height:100%;width:" + pt + "%;background:var(--primary-color,#3166b3)'></div></div>" +
            "<span class='dct-meo'>" + (t.BatDau ? ngayVN(t.BatDau) : "?") + " → " + (t.KetThuc ? ngayVN(t.KetThuc) : "?") + "</span></div>" +
            (ls.length ? "<div class='dct-meo' style='margin-top:6px'>Lịch sử tiến độ: " + ls.map(function (l) { return so(l.TienDoCu) + "% → <b>" + so(l.TienDoMoi) + "%</b> (" + esc(l.Nguoi || "") + ", " + esc(String(l.ThoiGian || "").slice(8, 10) + "/" + String(l.ThoiGian || "").slice(5, 7) + " " + String(l.ThoiGian || "").slice(11, 16)) + ")"; }).join(" · ") + "</div>" : "") + "</div>" +
            "<h6>Báo cáo tiến độ gần đây (" + bc.length + ")</h6>" + (bc.length ? "<table><thead><tr><th>Ngày</th><th class='s'>%</th><th>Nội dung</th><th class='an-dt'>Khó khăn · kế hoạch tiếp</th><th>Lãnh đạo</th></tr></thead><tbody>" +
            bc.map(function (r) { var g = DG[r.DanhGia]; return "<tr><td>" + ngayVN(r.DenNgay || String(r.NgayTao).slice(0, 10)) + "<br><small>" + esc(r.NguoiBaoCao || "") + "</small></td><td class='s'>" + (r.TienDo != null ? so(r.TienDo) : "–") + "</td>" +
                "<td>" + esc(r.NoiDung || "") + (g ? " <span class='dct-pill " + g[1] + "'>" + g[0] + "</span>" : "") + (r.TrangThai === 0 ? " <span class='dct-pill'>Nháp</span>" : "") + "</td>" +
                "<td class='an-dt'>" + esc(r.KhoKhan || "") + (r.KeHoachTiep ? "<br><small>Tiếp: " + esc(r.KeHoachTiep) + "</small>" : "") + "</td><td>" + (r.NgayXem ? "<span class='dct-pill g'>Đã xem</span><br><small>" + esc(r.NguoiXem || "") + "</small>" : "<span class='dct-pill w'>Chưa xem</span>") + "</td></tr>"; }).join("") + "</tbody></table>"
            : "<div class='dct-rong' style='min-height:120px'><i class='fa fa-chart-line' aria-hidden='true'></i>Chưa có báo cáo tiến độ.</div>") +
            "<h6>Hợp đồng dự án (" + hd.length + ")</h6>" + (hd.length ? "<table><thead><tr><th>Số / tên hợp đồng</th><th class='an-dt'>Đối tác</th><th class='s'>Giá trị</th><th>Hiệu lực</th><th></th></tr></thead><tbody>" +
            hd.map(function (r) { return "<tr><td><b>" + esc(r.SoHopDong || "") + "</b><br><small>" + esc(r.TenHopDong || "") + (r.NgayKy ? " · ký " + ngayVN(r.NgayKy) : "") + "</small></td><td class='an-dt'>" + esc(r.NhaThau || "") + "</td><td class='s'>" + tien(r.GiaTriHopDong) + "</td>" +
                "<td>" + (r.HieuLucTu ? ngayNgan(r.HieuLucTu) : "") + (r.HieuLucDen ? " → " + ngayVN(r.HieuLucDen) : "") + "</td><td><div class='tn'><button type='button' data-hdtep='" + esc(r.Id) + "' title='Tệp đính kèm hợp đồng' aria-label='Tệp đính kèm'><i class='fa fa-paperclip' aria-hidden='true'></i></button></div></td></tr>"; }).join("") + "</tbody></table>"
            : "<div class='dct-rong' style='min-height:120px'><i class='fa fa-file-contract' aria-hidden='true'></i>Dự án chưa nhập hợp đồng.</div>");
        bang.querySelectorAll("[data-hdtep]").forEach(function (b2) {
            b2.onclick = function () {
                var id = b2.getAttribute("data-hdtep"), r = hd.filter(function (o) { return o.Id === id; })[0] || {};
                napJs("SBKT", "/js/sb-kt-congcu.js?v=1112m6").then(function () { w.SBKT.dinhKem("HDDA", id, r.SoHopDong || r.TenHopDong || "", null, "/QuanLyDuAn/HdDinhKem/"); }, function () { tb("Không mở được tệp đính kèm.", true); });
            };
        });
    }
    /* ---------- 07/12: THÊM NGƯỜI LAO ĐỘNG (thiết kế đơn giản: họ tên + SĐT + CCCD; chưa có hồ sơ thì tạo như duyệt đăng ký QR) ---------- */
    function moThemNld() {
        var x = daHienTai(); if (!x) return;
        var h = hop("Thêm người lao động", x.MaDuAn + " — " + x.TenDuAn,
            "<div class='dct-luoi'><label class='rong4'>Họ và tên *<input data-b='HoTen' maxlength='200' autocomplete='off' placeholder='Nguyễn Văn A'></label>" +
            "<label class='rong2'>Số điện thoại *<input data-b='SDT' inputmode='tel' maxlength='15' autocomplete='off' placeholder='09xx xxx xxx'></label>" +
            "<label class='rong2'>Số CCCD *<input data-b='CCCD' inputmode='numeric' maxlength='15' autocomplete='off' placeholder='12 số'></label></div>" +
            "<div class='dct-meo'>CCCD đã có hồ sơ → chỉ đưa người đó vào dự án. Chưa có → tạo hồ sơ người lao động thời vụ (mã CTV-số CCCD). " +
            "Sau khi thêm: bố trí công việc ở «Bố trí công việc», bổ sung ảnh / thông tin khác ở hồ sơ.</div>",
            "<button type='button' class='dct-nut chinh' data-luu><i class='fa fa-user-plus' aria-hidden='true'></i> Thêm vào dự án</button>", 560);
        var g = function (k) { return h.q("[data-b='" + k + "']").value.trim(); };
        setTimeout(function () { var o = h.q("[data-b=HoTen]"); if (o) o.focus(); }, 50);
        h.q("[data-luu]").onclick = function () {
            if (!g("HoTen") || g("HoTen").indexOf(" ") < 0) { tb("Nhập đầy đủ họ và tên.", true); h.q("[data-b=HoTen]").focus(); return; }
            if (!g("SDT")) { tb("Nhập số điện thoại.", true); h.q("[data-b=SDT]").focus(); return; }
            if (!g("CCCD")) { tb("Nhập số CCCD.", true); h.q("[data-b=CCCD]").focus(); return; }
            var nut = this; nut.disabled = true;
            api("dact-themnld", { DuAnId: st.da, HoTen: g("HoTen"), SDT: g("SDT"), CCCD: g("CCCD") }).then(function (r) {
                h.dong(); r = r || {};
                tb(r.DaTrongDuAn ? (r.HoTen || "Người này") + " đã có trong dự án." : r.HoSoMoi ? "Đã tạo hồ sơ và thêm " + (r.HoTen || "") + " vào dự án." : "Đã thêm " + (r.HoTen || "") + " (hồ sơ sẵn có) vào dự án.");
                lamMoi();
            }, function (m) { nut.disabled = false; tb(m, true); });
        };
    }

    /* ---------- 07/12: SỬA GIỜ VÀO / RA người lao động đã chấm công (dact-gio / dact-suagio — lý do bắt buộc, lịch sử giờ cũ / mới,
       không đổi giờ công / tiền: sửa ở «Sửa công») ---------- */
    function moSuaGio(r) {
        if (!r || !r.NhanSuId) return;
        var ng0 = r.VaoHomNay ? homNay() : (r.NgayCuoi || homNay());
        var h = hop("Sửa giờ vào / ra", r.HoTen + (r.Ma ? " · " + r.Ma : ""),
            "<div class='dct-luoi'><label>Ngày chấm công<input type='date' data-g='Ngay' max='" + homNay() + "' value='" + esc(ng0) + "'></label>" +
            "<label>Giờ vào *<input type='time' data-g='GioVao'></label><label>Giờ ra<input type='time' data-g='GioRa'></label>" +
            "<label class='rong4'>Lý do sửa *<input data-g='LyDo' maxlength='300' placeholder='Vd: quên chấm ra, tổ trưởng xác nhận 17:00'></label></div>" +
            "<div class='dct-meo' data-ght>Đang tải giờ đã chấm…</div><div data-gls></div>",
            "<button type='button' class='dct-nut chinh' data-luu disabled><i class='fa fa-save' aria-hidden='true'></i> Lưu giờ</button>", 620);
        var o = function (k) { return h.q("[data-g='" + k + "']"); };
        var veLs = function (d) {
            var ls = (d && d.LichSu) || [];
            h.q("[data-gls]").innerHTML = ls.length ? "<div class='dct-meo'><b>Lịch sử sửa giờ</b><br>" + ls.map(function (x) {
                return ngayNgan(x.Ngay) + ": " + esc(x.VaoCu || "—") + "–" + esc(x.RaCu || "—") + " → <b>" + esc(x.VaoMoi || "—") + "–" + esc(x.RaMoi || "—") + "</b> · " + esc(x.Nguoi) + " " + esc((x.ThoiGian || "").slice(11, 16)) + " " + ngayNgan((x.ThoiGian || "").slice(0, 10)) + (x.LyDo ? " — " + esc(x.LyDo) : "");
            }).join("<br>") + "</div>" : "";
        };
        var tai = function () {
            var ng = o("Ngay").value; if (!ng) return;
            h.q("[data-luu]").disabled = true; h.q("[data-ght]").textContent = "Đang tải giờ đã chấm…";
            api("dact-gio", { DuAnId: st.da, NhanSuId: r.NhanSuId, Ngay: ng }).then(function (d) {
                d = d || {}; o("GioVao").value = d.GioVao || ""; o("GioRa").value = d.GioRa || "";
                h.q("[data-ght]").textContent = "Giờ đang ghi nhận: vào " + (d.GioVao || "—") + " · ra " + (d.GioRa || "chưa có") + ". Sửa chỉ đổi giờ vào / ra (lưu lịch sử); giờ công và tiền sửa ở «Sửa công».";
                h.q("[data-luu]").disabled = false; veLs(d);
            }, function (m) { h.q("[data-ght]").textContent = m; o("GioVao").value = ""; o("GioRa").value = ""; veLs(null); });
        };
        o("Ngay").addEventListener("change", tai);
        tai();
        h.q("[data-luu]").onclick = function () {
            if (!o("GioVao").value) { tb("Nhập giờ vào.", true); return; }
            if (!o("LyDo").value.trim()) { tb("Nhập lý do sửa giờ.", true); o("LyDo").focus(); return; }
            var nut = this; nut.disabled = true;
            api("dact-suagio", { DuAnId: st.da, NhanSuId: r.NhanSuId, Ngay: o("Ngay").value, GioVao: o("GioVao").value, GioRa: o("GioRa").value, LyDo: o("LyDo").value.trim() }).then(function (d) {
                tb("Đã sửa giờ " + (d && d.GioVao || "") + (d && d.GioRa ? " – " + d.GioRa : "") + " cho " + r.HoTen + ".");
                h.dong(); lamMoi();
            }, function (m) { nut.disabled = false; tb(m, true); });
        };
    }

    /* ---------- 07/12: CHI PHÍ dự án — cùng nguồn «Nhóm chi» (sb-nhomchi.js → sp_DUAN_KHCP_NhomChi): chi từ sản lượng chấm công,
       lương nội suy (chỉ ai có quyền xem lương), chi khác; theo nguồn và theo tháng. BE mở theo dự án được phân công (X-SB-DACT). ---------- */
    function veChiPhi() {
        var ct = st.el.querySelector(".dct-ct"), cong = ct.querySelector("[data-cong]"), bang = ct.querySelector("[data-bang]"), x = daHienTai();
        cong.innerHTML = "<button type='button' class='dct-nut' data-cpkh><i class='fa fa-clipboard-list' aria-hidden='true'></i> " + (x && x.KeHoachId ? "Kế hoạch dự trù" : "Lập kế hoạch dự trù") + "</button>" +
            "<button type='button' class='dct-nut' data-cpsl><i class='fa fa-bolt' aria-hidden='true'></i> Nhập sản lượng</button>" +
            "<button type='button' class='dct-nut' data-cptn><i class='fa fa-coins' aria-hidden='true'></i> Thu nhập người lao động</button>";
        cong.querySelector("[data-cpkh]").onclick = moKeHoach;
        cong.querySelector("[data-cpsl]").onclick = function () { thaoTac("sl"); };
        cong.querySelector("[data-cptn]").onclick = function () { st.tab = "tn"; st.el.querySelectorAll(".dct-tab [data-tab]").forEach(function (o) { o.classList.toggle("on", o.getAttribute("data-tab") === "tn"); }); veTab(); };
        bang.innerHTML = "<div class='dct-cp' data-cpct></div>";
        w.sbDactId = st.da;
        napJs("SBNhomChi", "/js/sb-nhomchi.js?v=1212gn").then(function () {
            if (st && st.tab === "cp") w.SBNhomChi.ct($(bang.querySelector("[data-cpct]")), st.da, { sanLuong: false });
        }, function () { bang.innerHTML = "<div class='dct-rong dct-loi'><i class='fa fa-exclamation-triangle'></i>Không tải được chi phí dự án.</div>"; });
    }

    function moBaoCao() {
        var x = daHienTai(); if (!x) return;
        var cu = st.td && st.td.TienDo != null ? st.td.TienDo : (x.TienDo || 0);
        var h = hop("Báo cáo tiến độ hôm nay", x.MaDuAn + " — " + x.TenDuAn,
            "<div class='dct-luoi'><label>Tiến độ dự án (%)<input data-b='TienDo' type='number' min='0' max='100' step='0.5' value='" + (cu || 0) + "'></label>" +
            "<label>Đánh giá<select data-b='DanhGia'><option value='DUNG'>Đúng tiến độ</option><option value='CHAM'>Chậm</option><option value='RUIRO'>Rủi ro</option></select></label>" +
            "<label class='rong4'>Công việc đã làm *<textarea data-b='NoiDung' maxlength='4000' placeholder='Hôm nay tổ làm được…'></textarea></label>" +
            "<label class='rong2'>Khó khăn / kiến nghị<textarea data-b='KhoKhan' maxlength='4000'></textarea></label>" +
            "<label class='rong2'>Kế hoạch tiếp theo<textarea data-b='KeHoachTiep' maxlength='4000'></textarea></label></div>" +
            "<div class='dct-meo'>Tiến độ hiện tại " + so(cu) + "%. Lưu sẽ ghi báo cáo (người lập, lúc lập) và cập nhật % tiến độ dự án — % cũ lưu lịch sử. Lãnh đạo xem / chỉ đạo ở màn Tiến độ dự án.</div>",
            "<button type='button' class='dct-nut chinh' data-gui><i class='fa fa-paper-plane' aria-hidden='true'></i> Gửi báo cáo</button>", 760);
        var g = function (k) { return h.q("[data-b='" + k + "']").value; };
        h.q("[data-gui]").onclick = function () {
            if (!g("NoiDung").trim()) { tb("Nhập công việc đã làm.", true); h.q("[data-b=NoiDung]").focus(); return; }
            var nut = this; nut.disabled = true;
            api("dact-bctd", { DuAnId: st.da, TienDo: g("TienDo") === "" ? null : Number(g("TienDo")), DanhGia: g("DanhGia"), NoiDung: g("NoiDung").trim(), KhoKhan: g("KhoKhan").trim(), KeHoachTiep: g("KeHoachTiep").trim() })
                .then(function (r) { h.dong(); if (r && r.TienDo != null) x.TienDo = r.TienDo; st.td = null; tb("Đã gửi báo cáo tiến độ."); if (st.tab === "td") veTienDo(); },
                    function (m) { nut.disabled = false; tb(m, true); });
        };
    }

    /* ---------- kế hoạch dự trù (popup sẵn có của Kế hoạch chi phí — đã lưu lịch sử sửa + người sửa) ---------- */
    function moKeHoach() {
        var x = daHienTai(); if (!x) return;
        w.sbDactId = st.da;
        if (typeof w.showModal !== "function") { w.open("/KeHoachChiPhi/Index" + (x.KeHoachId ? "" : "?lap=" + st.da), "_blank"); return; }
        if (x.KeHoachId) { w.showModal("/KeHoachChiPhi/ShowUpdatePopup?id=" + x.KeHoachId, "full"); return; }
        w.showModal("/KeHoachChiPhi/ShowInsertPopup", "full");
        var lan = 0, t = setInterval(function () {
            var ddl = $("#DuAnId").data("kendoDropDownList");
            if (++lan > 40) return clearInterval(t);
            if (!ddl || !ddl.dataSource || !ddl.dataSource.data().length) return;
            clearInterval(t);
            var f = ddl.options.dataValueField || "Id", hit = ddl.dataSource.data().filter(function (r) { return String(r[f] || "").toLowerCase() === st.da; })[0];
            if (hit) { ddl.value(hit[f]); ddl.trigger("change"); }
        }, 250);
    }

    /* ---------- 07/12: LỐI VÀO nhúng trong TAB (Trang chủ › «Dự án của tôi», Quản lý công việc › «Dự án của tôi») ----------
       Chủ dự án: «đưa các chức năng này vào thêm chỗ quản lý công việc hoặc màn hình trang chủ để có nhiều lối vào» + «để tránh nhảy
       các phần tử, hãy đưa tab lên đầu» → là TAB (không chèn khối vào giữa trang). Số liệu HÔM NAY từ dact-ds (chỉ khi mở tab);
       mỗi dự án: việc chờ + nút nhanh mở thẳng chức năng sẵn có (Chấm công nhanh / Nhập sản lượng / Bố trí công việc), thẻ dự án → màn đầy đủ. */
    function loiVao(el) {
        if (!el) return;
        css();
        var dsLv = [];
        function veLv() {
            if (!dsLv.length) {
                el.innerHTML = "<div class='dlv'><div class='dlv-rong'><i class='fa fa-hard-hat' aria-hidden='true'></i><b>Bạn chưa được phân công quản lý chấm công dự án nào.</b><small>CEO phân công ở «Phân công dự án › Chấm công» hoặc «Chấm công nhanh › Phân quyền».</small></div></div>";
                return;
            }
            var l = dsLv.slice().sort(function (a, b) { return viecCan(b) - viecCan(a) || (b.CoMatHomNay || 0) - (a.CoMatHomNay || 0); });
            var tongViec = l.reduce(function (t, x) { return t + viecCan(x); }, 0), coMat = l.reduce(function (t, x) { return t + (x.CoMatHomNay || 0); }, 0), nguoi = l.reduce(function (t, x) { return t + (x.SoNguoi || 0); }, 0);
            el.innerHTML = "<div class='dlv'><div class='dlv-dau'><div class='nd'><b><i class='fa fa-hard-hat' aria-hidden='true'></i> Dự án của tôi · hôm nay</b><small>" + l.length + " dự án · " + coMat + "/" + nguoi + " người có mặt" +
                (tongViec ? " · <span class='do'>" + tongViec + " việc chờ</span>" : " · không có việc chờ") + "</small></div>" +
                "<button type='button' class='dct-nut' data-lvtai title='Tải lại' aria-label='Tải lại'><i class='fa fa-sync-alt' aria-hidden='true'></i></button>" +
                "<button type='button' class='dct-nut mo' data-lvmo><i class='fa fa-external-link-alt' aria-hidden='true'></i> Mở màn quản lý</button></div>" +
                "<div class='dlv-luoi'>" + l.map(function (x) {
                    var q = x.Quyen || 0, cham = (q & 2) === 2, duyet = (q & 4) === 4, cho = (x.DangKyCho || 0) + (x.NgayChoDuyet || 0), id = esc(x.Id.toLowerCase());
                    var hh = ["<span class='dct-hh'><i class='fa fa-users' aria-hidden='true'></i>" + (x.SoNguoi || 0) + " người</span>",
                        "<span class='dct-hh" + (x.CoMatHomNay ? " xa" : "") + "'><i class='fa fa-user-check' aria-hidden='true'></i>" + (x.CoMatHomNay || 0) + " có mặt</span>"];
                    if (x.DangKyCho) hh.push("<span class='dct-hh cb'><i class='fa fa-user-plus' aria-hidden='true'></i>" + x.DangKyCho + " đăng ký</span>");
                    if (x.NgayChoDuyet) hh.push("<span class='dct-hh cb'><i class='fa fa-clipboard-check' aria-hidden='true'></i>" + x.NgayChoDuyet + " chờ duyệt</span>");
                    if (x.ThieuLienHe) hh.push("<span class='dct-hh do'><i class='fa fa-id-card' aria-hidden='true'></i>" + x.ThieuLienHe + " thiếu TT</span>");
                    var nut = function (k, ic, t, an, so) { return an ? "" : "<button type='button' data-lvtt='" + k + "' data-lvda='" + id + "'><i class='fa " + ic + "' aria-hidden='true'></i><span>" + t + (so ? " <b>" + so + "</b>" : "") + "</span></button>"; };
                    return "<div class='dlv-the'><button type='button' class='dlv-ten' data-lvda='" + id + "' title='Mở «Dự án của tôi» — " + esc(x.MaDuAn + " · " + x.TenDuAn) + "'>" +
                        "<b>" + esc(x.MaDuAn || "") + "</b><span>" + esc(x.TenDuAn || "") + "</span><i class='fa fa-chevron-right' aria-hidden='true'></i></button>" +
                        "<div class='hh'>" + hh.join("") + "</div><div class='dlv-nut'>" +
                        nut("dd", "fa-user-check", "Điểm danh", !cham) + nut("duyet", "fa-clipboard-check", "Duyệt", !duyet, cho) + nut("sl", "fa-bolt", "Sản lượng", !cham) +
                        nut("qr", "fa-qrcode", "Mã QR", !cham) + nut("bt", "fa-th", "Bố trí việc", !cham || !moCN("bt", x)) + "</div></div>";
                }).join("") + "</div></div>";
            el.querySelector("[data-lvtai]").onclick = tai;
            el.querySelector("[data-lvmo]").onclick = function () { mo({}); };
            el.querySelectorAll(".dlv-ten[data-lvda]").forEach(function (b) { b.onclick = function () { mo({ duAnId: b.getAttribute("data-lvda") }); }; });
            el.querySelectorAll("[data-lvtt]").forEach(function (b) { b.onclick = function () { lvThaoTac(b.getAttribute("data-lvtt"), b.getAttribute("data-lvda")); }; });
        }
        function choDong(chon) { var t = setInterval(function () { if (!d.body.contains(el)) return clearInterval(t); if (!d.querySelector(chon)) { clearInterval(t); tai(); } }, 800); }
        function lvThaoTac(k, id) {
            if (k === "dd" || k === "duyet" || k === "qr") {
                if (!w.SBChamNhanh) { tb("Chưa nạp chức năng Chấm công nhanh.", true); return; }
                w.SBChamNhanh.mo({ duAnId: id, tab: k === "qr" ? "the" : k }); setTimeout(function () { choDong(".cn:not(.cn-nhung)"); }, 600);
            } else if (k === "sl") {
                napJs("SBSanLuongNhanh", "/js/sb-sanluong-nhanh.js?v=1313av").then(function () { w.SBSanLuongNhanh.mo({ duAnId: id }); setTimeout(function () { choDong(".sln-nen"); }, 600); }, function () { tb("Không tải được Nhập sản lượng.", true); });
            } else if (k === "bt") {   // bố trí công việc mang X-SB-DACT như trong màn (ngoại lệ quyền theo dự án)
                w.sbDactId = id;
                napJs("SBPhanBo", "/js/sb-phanbo.js?v=1313av").then(function () { w.SBPhanBo.mo({ duAnId: id }); setTimeout(function () { choDong(".pb-nen"); var t = setInterval(function () { if (!d.querySelector(".pb-nen")) { clearInterval(t); if (!st) w.sbDactId = null; } }, 800); }, 600); }, function () { tb("Không tải được Bố trí công việc.", true); });
            }
        }
        function tai() {
            if (!el.querySelector(".dlv-luoi")) el.innerHTML = "<div class='dlv'><div class='dlv-rong'><i class='fa fa-circle-notch fa-spin' aria-hidden='true'></i>Đang tải dự án của bạn…</div></div>";
            var h = homNay();
            api("dact-ds", { TuNgay: h, DenNgay: h }).then(function (r) { dsLv = (r && r.DuAn) || []; veLv(); },
                function (m) { el.innerHTML = "<div class='dlv'><div class='dlv-rong dct-loi'><i class='fa fa-exclamation-triangle' aria-hidden='true'></i>" + esc(m) + "</div></div>"; });
        }
        tai();
        return { taiLai: tai };
    }

    function nhung(host, opt) { opt = opt || {}; opt.host = host; return mo(opt); }   // 08/12: mở «Dự án của tôi» kiểu trang trong vùng nội dung
    w.SBDaCuaToi = { mo: mo, nhung: nhung, dong: dong, loiVao: loiVao, chucNang: chucNang };
    try { var q0 = new URLSearchParams(location.search); if (q0.get("dact")) setTimeout(function () {   // 08/12: ?dact=1 mở KIỂU TRANG (nhúng trong vùng nội dung) thay vì popup toàn màn
        var o = { duAnId: q0.get("duAnId"), tab: q0.get("tab") };
        var hostDa = d.querySelector(".content-wrapper .content, main .content, main, .content-wrapper");
        if (hostDa) nhung(hostDa, o); else mo(o);
    }, 600); } catch (z) { }
})(window, document);
