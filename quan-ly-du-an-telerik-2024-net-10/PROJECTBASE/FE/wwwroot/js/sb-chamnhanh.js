/* sb-chamnhanh.js (04/12/2026) — CHẤM CÔNG NHANH trên điện thoại cho nhân sự THỜI VỤ dự án SỐ HOÁ – CHỈNH LÝ.
   POPUP toàn màn hình mở từ chức năng sẵn có (không thêm màn hình / controller): window.SBChamNhanh.mo({ duAnId, tab: 'dd'|'ho'|'duyet'|'the'|'log'|'toi' }).
   - Điểm danh nhanh (hơn 200 người / ngày): mặc định cả tổ «có mặt», chỉ chạm người vắng / nghỉ / nửa ngày, chọn nhiều người hoặc cả tổ, 1 nút lưu → bảng công.
   - Duyệt: bản tự chấm + tự khai sản lượng «chờ kiểm tra» (sửa giờ / sản lượng rồi duyệt), nhân sự mới đăng ký qua QR điểm (đối chiếu ảnh CCCD).
   - Của tôi: bảng chấm công của chính mình + tự chấm + tự khai sản lượng (trang /ChamCongNhanVien/Qr?toi=1).
   - Chấm HỘ: quản lý / chỉ huy dự án / ceo chạm 1 lần mỗi người (vào → ra), hoặc chọn nhiều người → Vào ca / Ra ca; chọn ngày, ca; kèm GPS + người chấm hộ.
   - Thẻ QR: phát hàng loạt, in thẻ (A4), lưu / gửi ảnh thẻ, cấp lại, thu hồi. Quét thẻ mở trang công khai /ChamCongNhanVien/Qr?t=… (không cần tài khoản).
   - Nhật ký: mọi lần chấm / bị từ chối (GPS, khoảng cách, IP, thiết bị, người chấm hộ) để kiểm soát gian lận.
   Dữ liệu ghi vào «Dữ liệu chấm công lao động» (/ChamCongNhanVien) → Chấm công NS dự án → Sổ SHSL. API: /ChamCongNhanVien/ChamNhanhApi/{lệnh}.
   Lối vào: nút «Chấm công nhanh» trên các màn chỉnh lý, nút trong popup Chấm công tại hiện trường (#frmChamCongMobile), link sâu ?chamnhanh=1&duAnId=&tab=. */
(function () {
    "use strict";
    if (window.SBChamNhanh) return;
    var API = "/ChamCongNhanVien/ChamNhanhApi/", QR_URL = "/ChamCongNhanVien/Qr?t=";
    // trang quét mã công khai (người quản lý KHÔNG tài khoản): API riêng ql-*, kèm mã chung + điện thoại đã khoá ở mọi lệnh
    var CFG = window.SBChamNhanhCfg || null; if (CFG && CFG.api) API = CFG.api;
    var st = null, _duan = null, _duanP = null;

    /* 13/12/2026 hiệu năng: mở trang có 2–3 chỗ cùng cần «duan» (coQuyen, nhắc đăng nhập, «Dự án của tôi»…) — trước đây mỗi chỗ tự gọi
       khi chưa có kết quả → nhiều lệnh chạy song song cùng lúc; nay dùng chung MỘT lệnh đang chạy. */
    function layDuan() {
        if (_duan) return $.Deferred().resolve(_duan).promise();
        if (!_duanP) _duanP = api("duan").then(function (d) { _duanP = null; _duan = d; return d; }, function (m) { _duanP = null; return $.Deferred().reject(m); });
        return _duanP;
    }

    function api(lenh, d) {
        if (CFG && CFG.them) d = $.extend({}, d || {}, CFG.them());
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) {
                    var het = x && (x.status === 200 || x.status === 401 || x.status === 403);
                    // 16/12 MODUYET-1612b: hết phiên (người có tài khoản) → màn khoá đăng nhập lại tại chỗ (sb-khoaphien), xong tự nạp lại popup — không để tab trống chỉ báo chữ
                    if (het && !CFG && x.status !== 403 && window.sbHetPhien) try { window.sbHetPhien(); } catch (z) { }
                    return $.Deferred().reject(het ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ.");
                });
    }
    window.addEventListener("sb:dangNhapLai", function () {
        _duan = null; if (!st || !st.el || !st.el.isConnected || !st.opt) return;
        var s0 = st.el.querySelector(".da");
        mo($.extend({}, st.opt, { duAnId: (s0 && s0.value) || st.opt.duAnId, tab: st.tab }));   // dựng lại popup / bản nhúng với đúng dự án + tab đang xem
    });
    // 04/12: tên dự án dài làm tràn danh sách chọn (bảng chọn gốc của trình duyệt rộng theo chữ) → rút gọn, đủ tên ở title
    function ngan(s, n) { s = String(s || "").replace(/\s+/g, " ").trim(); n = n || 42; return s.length > n ? s.slice(0, n - 1).trim() + "…" : s; }
    // 04/12: dòng phụ dưới tên người duyệt / kiểm tra — thông tin chốt lúc duyệt (người quản lý có thể bị thay sau này)
    function luc(t) { return t ? " · " + String(t).slice(11, 16) + " " + String(t).slice(8, 10) + "/" + String(t).slice(5, 7) : ""; }
    function dongDuyet(nhan, tt, t, lop) { return tt ? "<div class='cn-nguoiduyet" + (lop ? " " + lop : "") + "'><i class='fa fa-user-check' aria-hidden='true'></i><span><b>" + esc(nhan) + ":</b> " + esc(tt) + esc(luc(t)) + "</span></div>" : ""; }
    function optDa(x, them) { return "<option value='" + esc(x.Id) + "' title='" + esc(x.MaDuAn + " — " + x.TenDuAn) + "'>" + esc(ngan(x.MaDuAn, 22)) + " — " + esc(ngan(x.TenDuAn, 36)) + (them || "") + "</option>"; }
    function esc(s) { return String(s === null || s === undefined ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function thongBao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else if (typeof showErrorNotify === "function" && loi) showErrorNotify(m); else if (typeof showSuccessNotify === "function" && !loi) showSuccessNotify(m); else alert(m); }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function ngayVN(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }

    /* ---------- CSS (màu theo theme: biến :root của theme-*) ---------- */
    function css() {
        if (document.getElementById("sbChamNhanhCss")) return;
        var s = document.createElement("style"); s.id = "sbChamNhanhCss";
        s.textContent =
            /* 07/12 Đợt 3: đề xuất tăng ca / nghỉ / chuyển tổ + giọng nói */
            ".cn-dxchip{display:inline-flex!important;max-width:100%;box-sizing:border-box;overflow:hidden;gap:4px;align-items:center;margin-top:3px;padding:2px 8px;border-radius:8px;background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#2563eb)!important;font-size:12px}" +
            ".cn-gn-hop{background:var(--color-white,#fff);border-radius:10px;width:100%;max-width:560px;max-height:92vh;display:flex;flex-direction:column}.cn-gn-hop .dau{display:flex;align-items:center;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-gn-hop .dau b{flex:1}.cn-gn-hop .dau button{min-width:44px;min-height:44px;border:0;background:none;font-size:18px;cursor:pointer}.cn-gn-hop .than{overflow:auto;padding:10px 14px;display:flex;flex-direction:column;gap:8px}" +
            ".cn-gn-hop .goi{font-size:13px;color:var(--text-muted,#64748b)}.cn-gn-hop textarea{width:100%;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:8px 10px;font:inherit;font-size:16px}" +
            ".cn-gn-hop .hang,.cn-gn-hop .chan{display:flex;gap:8px}.cn-gn-hop .hang .cn-nut,.cn-gn-hop .chan .cn-nut{flex:1;min-height:48px}.cn-gn-hop .chan{padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-gn-hop .gn-mic.dang{color:#fff;background:var(--danger-color,#c0392b);border-color:var(--danger-color,#c0392b)}" +
            ".cn-gn-bang{width:100%;border-collapse:collapse;font-size:14px}.cn-gn-bang th,.cn-gn-bang td{border-bottom:1px solid var(--border-color,#e2e7ee);padding:8px 6px;text-align:left;vertical-align:middle}" +
            ".cn-gn-bang tr.loi td{color:var(--color-danger-text,#c0392b)}.cn-gn-bang select{min-height:41px;width:100%;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;font:inherit}" +
            "@media (max-width:767.98px){.cn-gn{padding:0!important}.cn-gn-hop{max-width:none;height:100%;max-height:none;border-radius:0}.cn-gn-hop .chan{margin-top:auto}}" +
            ".cn-dxchip span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;min-width:0}.cn-dxxong{margin:6px 0 10px}.cn-dxxong>summary{min-height:44px;display:flex;align-items:center;cursor:pointer;font-weight:600;color:var(--primary-color,#2563eb)}.cn-dxxong .cn-the{opacity:.85}" +
            ".cn-bao.cn-dxbao{display:flex;align-items:center;gap:8px;flex-wrap:wrap;background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#2563eb)}.cn-bao .dx-het{min-height:41px;flex:0 0 auto}.cn-dx .dau2 .nhan{margin-left:auto}" +
            ".cn-nguoiduyet{display:flex;gap:6px;align-items:flex-start;margin-top:4px;padding:4px 8px;border-radius:8px;background:var(--primary-color-soft,#eef3fb);color:var(--text-color,#4c5768);font-size:12px;line-height:1.4}" +
            ".cn-nguoiduyet i{color:var(--color-success-text,#2e8b57);margin-top:2px}.cn-nguoiduyet b{font-weight:600}.cn-nguoiduyet.tc i{color:var(--color-danger-text,#c0392b)}" +
            /* 04/12: bản NHÚNG trong tab (Quản lý công việc › Chấm công): không phủ màn, cao theo khung, không nút đóng */
            ".cn.cn-nhung{position:relative;inset:auto;z-index:auto;height:max(560px,calc(100vh - 230px));border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}.cn.cn-nhung .cn-dau{display:none}" +
            ".cn.cn-nhung .cn-tim{display:flex;gap:8px}.cn.cn-nhung .cn-tim input{flex:1 1 0;min-width:0}.cn.cn-nhung .cn-tailai{flex:0 0 auto;justify-self:start}" +   // 16/12: bản nhúng ẩn đầu khung → nút Tải lại nằm cạnh ô Tìm (tab không có ô Tìm: cạnh ô Dự án)
            "@media (max-width:767.98px){.cn.cn-nhung{height:max(520px,calc(100vh - 170px));border-radius:8px}.cn.cn-nhung .cn-chan{padding-bottom:10px}}" +
            /* 13/12/2026: «div.cn» thay «.cn» — lớp «cn» (Chủ nhật) ở màn khác (Chấm công sản lượng, Duyệt giờ công, Đối tác xem) bị phủ kín màn, không bấm được */
            "div.cn{position:fixed;inset:0;z-index:1060;background:var(--bg-color,#f3f6fa);display:flex;flex-direction:column;font-size:14px;color:var(--text-color,#4c5768)}" +
            ".cn-dau{display:flex;align-items:center;gap:8px;padding:8px 13px;background:var(--color-white,#fff);border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-dau h3{margin:0;font-size:16px;font-weight:600;color:var(--text-title-color,#35445c);flex:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".cn-nut{height:41px;min-width:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);color:var(--primary-color,#3166b3);padding:0 12px;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;font:inherit;font-weight:600}" +
            ".cn-nut:hover{background:var(--bg-color,#f3f6fa)}.cn-nut[disabled]{opacity:.45;cursor:default}" +
            ".cn-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff}" +
            ".cn-nut.ra{background:var(--warning-color,#d9822b);border-color:var(--warning-color,#d9822b);color:#fff}" +
            ".cn-nut.do{color:var(--color-danger-text,#c0392b)}" +
            ".cn-dong{border:0;background:transparent;color:var(--font-color,#6b7686);font-size:22px}" +
            "@media (max-width:767.98px){.cn-dact-chu{display:none}}" +
            ".cn-loc{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:8px 13px;background:var(--color-white,#fff)}" +
            ".cn-loc select,.cn-loc input{height:41px;width:100%;min-width:0;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font:inherit;background:var(--color-white,#fff);color:inherit}" +
            ".cn-loc .da{grid-column:1/-1}" +
            "@media (min-width:768px){.cn-loc{grid-template-columns:minmax(260px,2fr) 1fr 1fr}.cn-loc .da{grid-column:auto}}" +
            ".cn-tab{display:flex;gap:4px;padding:0 13px;background:var(--color-white,#fff);border-bottom:1px solid var(--border-color,#e2e7ee);overflow-x:auto}" +
            ".cn .cn-anq{display:none!important}" +
            ".cn-tab button{flex:0 0 auto;border:0;background:transparent;height:41px;padding:0 12px;font:inherit;font-weight:600;color:var(--font-color,#7a869c);border-bottom:2px solid transparent;cursor:pointer}" +
            ".cn-tab button.on{color:var(--primary-color,#3166b3);border-bottom-color:var(--primary-color,#3166b3)}" +
            ".cn-gps{display:flex;align-items:center;gap:8px;flex-wrap:wrap;padding:8px 13px;font-size:13px;color:var(--font-color,#7a869c)}" +
            ".cn-gps .chip{display:inline-flex;align-items:center;gap:6px;padding:4px 10px;border-radius:20px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-gps .chip.ok i{color:var(--color-success-text,#1f9d55)}.cn-gps .chip.loi i{color:var(--color-danger-text,#c0392b)}" +
            ".cn-gps .cn-nut{height:32px;min-width:0;font-size:13px;padding:0 10px}" +
            ".cn-tientrinh .tt-the{background:var(--color-white,#fff);color:var(--text-main,inherit);border-radius:10px;padding:18px;max-width:420px;width:100%;box-shadow:0 12px 36px rgba(0,0,0,.18)}.cn-tientrinh .tt-dau{display:flex;align-items:center;gap:10px;font-size:16px;line-height:1.35}.cn-tientrinh .tt-dau i{flex:0 0 auto;font-size:25px;color:var(--primary-color)}" +
            ".cn-tientrinh .tt-thanh{height:8px;border-radius:99px;background:color-mix(in srgb,var(--primary-color) 14%,transparent);overflow:hidden;margin:16px 0 8px}.cn-tientrinh .tt-thanh i{display:block;height:100%;border-radius:99px;background:var(--primary-color);transition:width .25s ease}.cn-tientrinh .tt-thanh.chay i{animation:cnTienTrinh 1.1s ease-in-out infinite alternate}@keyframes cnTienTrinh{from{opacity:1}to{opacity:.45}}" +
            ".cn-tientrinh .tt-chu{display:flex;justify-content:space-between;gap:12px;min-height:20px;font-size:14px;color:var(--text-muted,#64748b)}.cn-tientrinh .tt-chu .viec{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.cn-tientrinh .tt-chu .so{flex:0 0 auto;font-variant-numeric:tabular-nums}.cn-tientrinh .tt-dong{width:100%;margin-top:12px}" +
            ".cn-tientrinh .tt-loi{max-height:38vh;overflow:auto;margin-top:8px;font-size:14px;line-height:1.45;color:var(--color-danger-text,#c0392b)}.cn-tientrinh .tt-loi div+div{margin-top:6px}.cn-tientrinh.ok .tt-dau i{color:var(--color-success,#15803d)}.cn-tientrinh.loi .tt-dau i{color:var(--color-warning,#d97706)}@media (prefers-reduced-motion:reduce){.cn-tientrinh .tt-thanh i{animation:none!important;transition:none}}" +
            ".cn-tim{padding:0 13px 8px}.cn-tim input{height:41px;width:100%;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 12px;font:inherit;background:var(--color-white,#fff);color:inherit}" +
            ".cn-than{flex:1;overflow:auto;padding:0 13px 13px;-webkit-overflow-scrolling:touch}" +
            /* 09/12: nhúng (Chấm công sản lượng) — ưu tiên danh sách điểm danh: widget lấp đầy màn, thân danh sách ≥413px, gọn 3 hàng header */
            "@media(min-width:768px){.cn.cn-nhung{height:max(700px,calc(100vh - 140px))}.cn.cn-nhung .cn-than{min-height:413px}.cn.cn-nhung .cn-loc,.cn.cn-nhung .cn-gps,.cn.cn-nhung .cn-tim{padding-top:6px;padding-bottom:6px}}" +
            ".cn-ng{display:flex;align-items:center;gap:10px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:12px;padding:8px 8px 8px 12px;margin-bottom:8px;cursor:pointer;min-height:58px}" +
            ".cn-ng.chon{border-color:var(--primary-color,#3166b3);box-shadow:0 0 0 1px var(--primary-color,#3166b3) inset}" +
            ".cn-ng input[type=checkbox]{width:20px;height:20px;flex:0 0 auto;accent-color:var(--primary-color,#3166b3)}" +
            ".cn-ng .t{flex:1;min-width:0}.cn-ng .t b{display:block;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--text-title-color,#35445c)}" +
            ".cn-ng .t small{display:block;color:var(--font-color,#7a869c);font-size:13px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
            ".cn-ng .t small.canh{color:var(--color-danger-text,#c0392b)}" +
            ".cn-1{flex:0 0 auto;width:76px;height:44px;border-radius:10px;border:0;font:inherit;font-weight:700;color:#fff;background:var(--primary-color,#3166b3);cursor:pointer}" +
            ".cn-1.cn-vr{width:auto;min-width:52px;height:41px;padding:0 10px;border-radius:8px}" +
            ".cn-1.ra{background:var(--warning-color,#d9822b)}.cn-1.xong{background:transparent;color:var(--color-success-text,#1f9d55);border:1px solid var(--border-color,#e2e7ee)}.cn-1[disabled]{opacity:.5}" +
            ".cn-chan{display:flex;gap:8px;align-items:center;padding:10px 13px calc(26px + env(safe-area-inset-bottom,0px));background:var(--color-white,#fff);border-top:1px solid var(--border-color,#e2e7ee);overflow-x:auto}" +
            ".cn-chan .dem{color:var(--font-color,#7a869c);font-size:13px;white-space:normal;line-height:1.3;min-width:0;flex:1 1 auto;margin-right:auto}" +
            ".cn-rong{text-align:center;color:var(--font-color,#7a869c);padding:40px 10px}" +
            ".cn-log{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:8px 12px;margin-bottom:6px;font-size:13px}" +
            ".cn-log.tc{border-left:3px solid var(--danger-color,#c0392b)}.cn-log.ok{border-left:3px solid var(--success-color,#1f9d55)}" +
            ".cn-log small{display:block;color:var(--font-color,#7a869c);font-size:13px;word-break:break-word}" +
            ".cn-mo{margin-left:8px}" +
            ".cn-tab .so{display:inline-block;min-width:18px;height:18px;line-height:18px;border-radius:9px;padding:0 5px;margin-left:4px;font-size:13px;background:var(--danger-color,#c0392b);color:#fff}" +
            ".cn-chan.deu.ba .cn-nut{flex:0 0 calc((100% - 16px) / 3)}" +
            ".cn-chan.deu .cn-nut{white-space:normal;line-height:1.2;height:auto;min-height:41px;padding:4px 6px;text-align:center}" +
            "@media (max-width:767.98px){.cn-chan.ma{flex-wrap:wrap;overflow-x:visible}.cn-chan.ma .dem{flex:1 0 100%;margin:0}.cn-chan.ma .cn-nut{flex:1 1 100%;white-space:normal;height:auto;min-height:41px;line-height:1.25;padding:6px 10px}}" +
            ".cn-chan.deu{flex-wrap:wrap}.cn-chan.deu .cn-nut{flex:1 1 0;min-width:0;padding:0 6px}.cn-chan.deu .dem{flex:1 0 100%;margin:0;white-space:normal}" +
            "@media (max-width:767.98px){.cn-chan.deu.nam .cn-nut{flex:1 1 calc((100% - 16px) / 3);white-space:nowrap;min-height:48px}}" +
            ".cn-to{display:flex;gap:6px;overflow-x:auto;padding:0 0 8px;position:sticky;top:0;background:var(--bg-color,#f3f6fa);z-index:1}" +
            ".cn-to button{flex:0 0 auto;height:34px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);padding:0 10px;font:inherit;font-size:13px;cursor:pointer}" +
            ".cn-to button.on{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}" +
            // 10/12/2026 (chủ dự án): mỗi dòng điểm danh hiện luôn dữ liệu đã điểm danh (trạng thái đã lưu · ai · lúc nào · nguồn) + lọc Đã / Chưa
            ".cn-ng .t small.cn-dadd{color:var(--color-success-text,#1f9d55);font-size:12.5px;white-space:normal;overflow:visible}.cn-ng .t small.cn-dadd.chua{color:var(--font-color,#7a869c);opacity:.8}.cn-ng .t small.cn-dadd.qr{color:var(--primary-color,#3166b3)}" +
            ".cn-ddloc{display:flex;gap:6px;overflow-x:auto;padding:0 0 8px}.cn-ddloc button{flex:0 0 auto;min-height:34px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);padding:0 10px;font:inherit;font-size:13px;cursor:pointer;white-space:nowrap}" +
            ".cn-ddloc button.on{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}" +
            ".cn-tong{display:flex;gap:6px;flex-wrap:wrap;font-size:13px;margin-bottom:8px}.cn-tong span{padding:2px 8px;border-radius:8px;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-tt{flex:0 0 auto;width:86px;height:41px;border-radius:8px;border:1px solid transparent;font:inherit;font-weight:700;cursor:pointer;position:relative}" +
            ".cn-tt.CM{background:color-mix(in srgb,var(--success-color,#1f9d55) 14%,#fff);color:var(--color-success-text,#1f9d55)}" +
            ".cn-tt.V{background:color-mix(in srgb,var(--danger-color,#c0392b) 12%,#fff);color:var(--color-danger-text,#c0392b)}" +
            ".cn-tt.P{background:color-mix(in srgb,var(--warning-color,#d9822b) 14%,#fff);color:var(--color-warning-text,#d9822b)}" +
            ".cn-tt.NN{background:color-mix(in srgb,var(--primary-color,#3166b3) 12%,#fff);color:var(--primary-color,#3166b3)}" +
            ".cn-tt.M{background:color-mix(in srgb,var(--warning-color,#d9822b) 22%,#fff);color:var(--color-warning-text, #9a5a12)}" +
            /* 07/12 đợt 1: tăng ca theo người + vuốt trên dòng (phải: đủ công / tăng ca · trái: Vắng · Muộn · Phép) + quét thẻ liên tục */
            ".cn-ot{flex:0 0 auto;min-width:48px;height:41px;border-radius:8px;border:1px dashed var(--border-color,#cfd6e0);background:var(--color-white,#fff);color:var(--font-color,#7a869c);font:inherit;font-weight:700;cursor:pointer;padding:0 6px}" +
            ".cn-ot.co{border-style:solid;border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,#fff)}" +
            ".cn-ng.vuot{transition:transform .15s}.cn-ng .cn-ly{display:none;gap:6px;flex:0 0 auto}.cn-ng.ly .cn-ly{display:flex}.cn-ng.ly .cn-tt,.cn-ng.ly .cn-ot{display:none}" +
            ".cn-ly button{min-width:56px;height:44px;border-radius:8px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);font:inherit;font-weight:700;cursor:pointer}" +
            ".cn-ly .V{color:var(--color-danger-text,#c0392b)}.cn-ly .M{color:var(--color-warning-text, #9a5a12)}.cn-ly .P{color:var(--color-warning-text,#d9822b)}" +
            ".cn-goivuot{font-size:12px;color:var(--font-color,#7a869c);padding:0 2px 6px}" +
            ".cn-quet{position:fixed;inset:0;z-index:1075;background:#000d;display:flex;flex-direction:column}.cn-quet .dau{display:flex;align-items:center;gap:8px;padding:10px 12px;color:#fff}" +
            ".cn-quet .dau b{flex:1;font-size:16px}.cn-quet .dau button{width:48px;height:48px;border:0;border-radius:10px;background:#fff2;color:#fff;font-size:22px;cursor:pointer}" +
            ".cn-quet .cam{flex:1;min-height:0;display:flex;align-items:center;justify-content:center}.cn-quet .cam>div{width:min(92vw,480px)}" +
            ".cn-quet .ds{max-height:32vh;overflow:auto;background:var(--color-white,#fff);padding:8px 12px;font-size:15px}.cn-quet .ds div{padding:6px 0;border-bottom:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-quet .ds .loi{color:var(--color-danger-text,#c0392b)}.cn-quet .xong{height:52px;margin:8px 12px 12px;border:0;border-radius:10px;background:var(--primary-color,#3166b3);color:#fff;font:inherit;font-size:16px;font-weight:700;cursor:pointer}" +
            ".cn-tt.doi::after{content:'';position:absolute;top:4px;right:4px;width:7px;height:7px;border-radius:50%;background:var(--danger-color,#c0392b)}" +
            ".cn-ng.gon{min-height:52px;padding:6px 6px 6px 10px;margin-bottom:6px}" +
            // 16/12: điện thoại — tên + tình trạng một hàng đủ rộng, nút thao tác xuống hàng dưới (trước: cột tên còn ~60px, chữ gãy từng từ)
            "@media (max-width:767.98px){.cn-ng.gon{flex-wrap:wrap;gap:8px;padding:10px}.cn-ng.gon .t{flex:1 1 calc(100% - 90px)}.cn-ng.gon .t b,.cn-ng.gon .t small{white-space:normal}.cn-ng.gon .cn-1,.cn-ng.gon .cn-tt,.cn-ng.gon .cn-ot{flex:1 1 0;min-width:max-content}.cn-ng.gon .cn-suagio{flex:0 0 46px}}" +
            ".cn-bao{background:color-mix(in srgb,var(--danger-color,#c0392b) 10%,#fff);color:var(--color-danger-text,#c0392b);border-radius:10px;padding:10px 12px;font-weight:600;margin-bottom:8px}" +
            ".cn-the{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;margin-bottom:8px}" +
            ".cn-the.chon{border-color:var(--primary-color,#3166b3);box-shadow:0 0 0 1px var(--primary-color,#3166b3) inset}" +
            ".cn-the .dau2{display:flex;gap:8px;align-items:center}.cn-the .dau2 b{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            ".cn-the small{display:block;color:var(--font-color,#7a869c);font-size:13px}.cn-the small.canh{color:var(--color-danger-text,#c0392b)}" +
            ".cn-the input[type=checkbox]{width:20px;height:20px;accent-color:var(--primary-color,#3166b3)}" +
            ".cn-dk{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px;align-items:center;margin-top:8px;font-size:13px}.cn-dk>span{grid-column:1/-1}" +
            /* 06/12/2026: việc PHÁT SINH ngoài dự kiến người lao động đề xuất (fn_CL_CHAMNHANH_PhatSinh) */
            ".cn-ps{display:inline-block;font-size:12px;font-weight:700;border-radius:6px;padding:0 6px;margin-left:6px;line-height:20px;background:color-mix(in srgb,var(--warning-color,#d9822b) 14%,#fff);color:var(--color-warning-text,#b7791f)}" +
            ".cn-psly{display:flex;flex-wrap:wrap;gap:6px 8px;align-items:center;margin-top:4px;padding:6px 8px;border-radius:8px;font-size:13px;background:color-mix(in srgb,var(--warning-color,#d9822b) 6%,#fff)}.cn-psly>span{flex:1 1 200px;min-width:0;overflow-wrap:anywhere}" +
            ".cn-psly button{min-height:36px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);color:var(--color-danger-text,#c0392b);font:inherit;white-space:nowrap;cursor:pointer}" +
            ".cn-dk.cn-bo>span{text-decoration:line-through;opacity:.7}" +
            /* 09/12: ô khác số người lao động tự khai (duyệt sẽ ghi lịch sử) + dòng «đã sửa» + nút nhập thay người chưa khai */
            ".cn-dk input.cn-khac{border-color:var(--warning-color,#d9822b);background:color-mix(in srgb,var(--warning-color,#d9822b) 8%,#fff)}" +
            ".cn-dasua{display:block;margin-top:4px;font-size:12px;color:color-mix(in srgb,var(--warning-color,#d9822b) 80%,#000)}" +
            // 16/12 màn Duyệt gọn: lưới thẻ theo bề rộng khung, cảnh báo thành nhãn, nút vừa chữ; điện thoại 1 cột
            ".cn-dl>.cn-the{margin:0;min-width:0}" +
            ".cn-dl-dau{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-bottom:8px}.cn-dl-dau .cn-khoi{padding:0}.cn-dl-dau .cn-khoi button{height:41px}.cn-dl-dau .tom{flex:1 1 200px;font-size:13px}.cn-dl-dau .tom b{color:var(--color-danger-text,#c0392b)}" +
            ".cn-cbs{display:flex;flex-wrap:wrap;gap:6px;margin-top:6px}.cn-cb{display:inline-flex;align-items:center;gap:5px;min-height:26px;padding:2px 8px;border:0;border-radius:8px;font:inherit;font-size:13px;font-weight:600;text-align:left;background:color-mix(in srgb,var(--color-warning-text,#8a4b08) 12%,var(--color-white,#fff));color:var(--color-warning-text,#8a4b08)}" +
            ".cn-cb.xa{background:color-mix(in srgb,var(--danger-color,#c0392b) 10%,var(--color-white,#fff));color:var(--color-danger-text,#c0392b)}.cn-cb.tin{background:color-mix(in srgb,var(--primary-color,#3166b3) 9%,var(--color-white,#fff));color:var(--font-color,#4c5768);font-weight:400}button.cn-cb{min-height:41px;cursor:pointer;text-decoration:underline}" +
            ".cn-gio{display:flex;flex-wrap:wrap;gap:4px 14px;margin-top:4px;font-size:14px}.cn-gio b{font-weight:700}.cn-gio .thieu{color:var(--color-danger-text,#c0392b)}" +
            ".cn-the .dau2 label.tick{flex:0 0 auto;display:inline-flex;align-items:center;justify-content:center;width:41px;height:41px;margin:-6px 0 -6px -10px;cursor:pointer}.cn-the .dau2 label.tick input{width:22px;height:22px}" +
            // 16/12 (chủ dự án «trình bày gọn trên máy tính, thật đẹp, nhiều cột nhiều dòng, đều, không để khoảng trống»):
            // lưới thẻ cao bằng nhau, mỗi hàng giãn kín bề ngang (--k = số thẻ của hàng, xepDeu tính), nút ghim đáy thẻ
            ".cn-dl{display:flex;flex-wrap:wrap;gap:12px;align-items:stretch}.cn-dl>.cn-the{flex:0 0 calc((100% - (var(--k,1) - 1) * 12px) / var(--k,1));max-width:100%;box-sizing:border-box;display:flex;flex-direction:column;padding:14px;border-radius:12px;box-shadow:0 1px 3px rgba(20,30,50,.06)}" +
            ".cn-dl>.cn-the.chon{border-color:var(--primary-color,#3166b3);box-shadow:0 0 0 1px var(--primary-color,#3166b3)}" +
            ".cn-dl .dau2{gap:10px;align-items:center}.cn-dl .cn-ava{flex:0 0 41px;width:41px;height:41px;border-radius:50%;display:inline-flex;align-items:center;justify-content:center;font-weight:700;font-size:16px;background:color-mix(in srgb,var(--primary-color,#3166b3) 14%,var(--color-white,#fff));color:var(--primary-color,#3166b3)}" +
            ".cn-dl .dau2>b{flex:1 1 0;min-width:0;font-size:15px;line-height:1.3;white-space:normal;overflow-wrap:anywhere}.cn-dl .nhan{flex:0 0 auto;font-size:12px;font-weight:600;border-radius:99px;padding:3px 10px;background:color-mix(in srgb,var(--primary-color,#3166b3) 12%,var(--color-white,#fff));color:var(--primary-color,#3166b3)}.cn-dl .nhan.tra{background:color-mix(in srgb,var(--warning-color,#d9822b) 16%,var(--color-white,#fff));color:var(--color-warning-text,#8a4b08)}" +
            /* 16/12 DUYET-QL-1612: dòng «dự án · người quản lý» trên mỗi thẻ duyệt, tên mình tô màu chính của theme */
            ".cn-dl .cn-tgn{display:block;margin:0 0 6px;padding:6px 10px;border-radius:var(--sb-bo-o,8px);background:color-mix(in srgb,var(--warning-color,#f59e0b) 12%,transparent);color:var(--text-color,inherit)}.cn-dl .cn-tgn i{color:var(--warning-color,#f59e0b)}" +
            ".cn-dl .cn-daql{display:flex;flex-wrap:wrap;align-items:center;gap:4px 6px;margin-top:8px;font-size:12px;line-height:1.4;color:var(--font-color,#6b7686)}.cn-dl .cn-daql>i{width:16px;text-align:center;opacity:.75}" +
            ".cn-dl .cn-daql__da{font-weight:600;color:var(--text-title-color,#1f2937);overflow-wrap:anywhere}.cn-dl .cn-daql__ql{display:inline-flex;flex-wrap:wrap;gap:4px;align-items:center}" +
            ".cn-dl .cn-qlten{display:inline-flex;align-items:center;gap:3px;min-height:22px;padding:1px 8px;border-radius:99px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff)}" +
            ".cn-dl .cn-qlten.toi{border-color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 14%,var(--color-white,#fff));color:var(--primary-color,#3166b3);font-weight:700}.cn-dl .cn-qlten.toi i{font-size:11px}" +
            ".cn-dl .cn-daql .trong{font-style:italic}" +
            ".cn-dl .cn-meta{display:flex;flex-wrap:wrap;gap:4px 14px;margin-top:8px;font-size:13px;color:var(--font-color,#6b7686)}.cn-dl .cn-meta i{width:16px;text-align:center;opacity:.75}.cn-dl small{margin-top:6px;line-height:1.45}" +
            ".cn-dl .hs2{flex:1 1 auto;display:flex;flex-direction:column;gap:8px;margin-top:10px}.cn-dl .hs2>.cn-the{flex:1 1 auto;display:flex;flex-direction:column;margin:0;padding:10px 12px;border-radius:10px;box-shadow:none}.cn-dl .hs2>small{margin:auto;padding:16px}" +
            ".cn-dl .c3{flex:1 1 auto}.cn-dl .cn-gio{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:8px}.cn-dl .cn-gio .o-gio{display:flex;flex-direction:column;gap:1px;padding:7px 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);font-size:12px;color:var(--font-color,#6b7686)}.cn-dl .cn-gio .o-gio b{font-size:16px;color:var(--text-title-color,#35445c)}.cn-dl .cn-gio .o-gio.thieu b{font-size:14px;line-height:21px;color:var(--color-danger-text,#c0392b)}.cn-dl .cn-gio .ca2{grid-column:1/-1}" +
            ".cn-dl .ngay2{font-size:13px;font-weight:600;white-space:nowrap}.cn-dl .nguon{font-size:12px;color:var(--font-color,#6b7686);white-space:nowrap}.cn-dl .cn-cbs{margin-top:8px}.cn-dl .cn-cbs:empty,.cn-dl .anh2:empty,.cn-dl .c3:empty{display:none}.cn-dl .anh2 img{max-height:280px;max-width:100%;width:auto}" +
            ".cn-dl .nutd{display:grid!important;grid-auto-flow:column;grid-auto-columns:minmax(0,1fr);gap:8px;margin-top:10px}.cn-dl .nutd .cn-nut{min-width:0!important;width:100%;padding:0 8px;overflow:hidden;text-overflow:ellipsis}.cn-dl .hs3>.nutd{grid-auto-columns:auto;grid-template-columns:minmax(0,2fr) minmax(0,3fr)}" +
            ".cn-dl details.khac>summary{width:100%;justify-content:center;min-height:36px}.cn-dl details.khac{margin:4px 0 -8px}.cn-dl-dau{padding:8px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:12px;background:var(--color-white,#fff)}" +
            ".cn-loc>.cn-tim{grid-column:1/-1;padding:0!important}@media (min-width:992px){.cn-loc{display:flex;flex-wrap:wrap}.cn-loc>*{flex:1 1 150px;width:auto}.cn-loc>.da{flex:2 1 300px}.cn-loc>.cn-tim{flex:2 1 240px;padding:0!important}.cn-loc>.cn-tailai{flex:0 0 auto}}" +
            ".cn-the .cn-the{margin:8px 0 0;border-radius:8px;background:var(--bg-body,#f7f9fb)}.cn-the .nutd{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px;align-items:center}.cn-the .nutd .cn-nut{flex:0 1 auto;min-width:max-content}.cn-the .nutd .cn-nut.chinh{flex:1 1 130px}" +
            ".cn-the details.khac{margin-top:4px}.cn-the details.khac>summary{min-height:41px;display:inline-flex;align-items:center;cursor:pointer;font-size:13px;font-weight:600;color:var(--primary-color,#3166b3)}.cn-the details.khac .cn-lh{margin:0 0 8px}" +
            "@media (min-width:768px){.cn-chan.deu.phai .dem{flex:1 1 200px}.cn-chan.deu.phai .cn-nut{flex:0 0 auto;min-width:140px;padding:0 16px}}" +
            "@media (max-width:767.98px){.cn-dl-dau .cn-nut{flex:1 1 auto}.cn-chan.deu.phai .cn-nut{min-height:46px}.cn-chan.deu.phai{padding-bottom:calc(10px + env(safe-area-inset-bottom,0px))}}" +
            ".cn-bando{background:var(--color-white,#fff);border-radius:10px;width:100%;max-width:640px;max-height:92vh;overflow:auto;padding:12px}.cn-bando iframe{display:block;width:100%;height:min(52vh,380px);border:0;border-radius:8px;background:var(--bg-body,#eef1f5)}.cn-bando .dau{display:flex;align-items:center;gap:8px;margin-bottom:8px}.cn-bando .dau b{flex:1;min-width:0}.cn-xem .cn-bando .cn-dongbd{flex:0 0 41px;padding:0}" +
            ".cn-nhapthay-bar{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;margin:0 0 8px;font-size:13px}.cn-nhapthay-bar .cn-nut{min-height:41px;min-width:max-content}" +
            ".cn-dk input,.cn-the input.o{height:36px;width:100%;min-width:0;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 6px;font:inherit;background:var(--color-white,#fff);color:inherit}" +
            ".cn-the .hang2{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px}.cn-the .hang2 .cn-nut{flex:1 1 calc(50% - 4px);white-space:normal;height:auto;min-height:41px}" +
            /* 07/12: «Mã các dự án» hiện luôn mã QR ở đầu thẻ (vẽ khi cuộn tới), bấm mã = Xem · gửi Zalo */
            ".cn-the .mq-tren{display:flex;gap:16px;align-items:flex-start}.cn-the .mq-nd{flex:1;min-width:0}" +
            ".cn-the .mq-qr{flex:0 0 auto;width:132px;height:132px;padding:6px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--bg-card, #fff);cursor:zoom-in;display:flex;align-items:center;justify-content:center;color:var(--text-muted,#8a94a6);font-size:12px;text-align:center;line-height:1.3}" +
            ".cn-the .mq-qr:hover,.cn-the .mq-qr:focus-visible{border-color:var(--primary-color,#3166b3);outline:none;box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#3166b3) 14%,transparent)}" +
            ".cn-the .mq-qr svg,.cn-the .mq-qr canvas{display:block;width:118px!important;height:118px!important}.cn-the .mq-qr.het{opacity:.45}.cn-the .mq-qr[disabled]{cursor:default}" +
            "@media (max-width:767.98px){.cn-the .mq-tren{gap:10px}.cn-the .mq-qr{width:100px;height:100px;padding:5px}.cn-the .mq-qr svg,.cn-the .mq-qr canvas{width:88px!important;height:88px!important}}" +
            ".cn-nut.cn-qrnho{width:52px;min-width:52px;height:52px;padding:4px;background:var(--bg-card, #fff);cursor:zoom-in}.cn-nut.cn-qrnho svg,.cn-nut.cn-qrnho canvas,.cn-nut.cn-qrnho>div{display:block;width:40px!important;height:40px!important}" +
            ".cn-the .mq-qr.cn-qrchung>div{width:118px!important;height:118px!important}@media (max-width:767.98px){.cn-the .mq-qr.cn-qrchung>div{width:88px!important;height:88px!important}}" +   /* 07/12: thẻ riêng hiện hình mã */
            ".cn-the .anh2{display:flex;gap:8px;margin-top:8px}.cn-the .anh2 img{flex:1;min-width:0;max-height:180px;object-fit:contain;border-radius:8px;border:1px solid var(--border-color,#e2e7ee);background:#000}" +
            ".cn-toi{flex:1;border:0;width:100%;background:var(--bg-color,#f3f6fa)}" +
            ".cn-kpi{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-bottom:10px}" +
            ".cn-kpi button{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);padding:8px 6px;text-align:left;font:inherit;color:inherit;cursor:pointer;min-height:58px}" +
            ".cn-kpi button b{display:block;font-size:20px;line-height:1.2;color:var(--text-title-color,#35445c);font-variant-numeric:tabular-nums}.cn-kpi button small{font-size:13px;color:var(--font-color,#7a869c)}" +
            ".cn-kpi button.canh b{color:var(--color-danger-text,#c0392b)}.cn-kpi button.ok b{color:var(--color-success-text,#1f9d55)}" +
            ".cn-bang{width:100%;border-collapse:collapse;font-size:13px;font-variant-numeric:tabular-nums;background:var(--color-white,#fff)}" +
            ".cn-bang th,.cn-bang td{border:1px solid var(--border-color,#e2e7ee);padding:6px 5px;text-align:right;white-space:nowrap}.cn-bang th{background:var(--bg-color,#f3f6fa);font-weight:600;text-align:center}" +
            ".cn-bang td:first-child,.cn-bang th:first-child{text-align:left;position:sticky;left:0;background:inherit}.cn-bang tbody tr{cursor:pointer}.cn-bang tbody tr:hover td{background:var(--bg-color,#f3f6fa)}" +
            ".cn-bang tr.chon td{font-weight:700}.cn-bang td.canh{color:var(--color-danger-text,#c0392b)}.cn-bang tfoot td{font-weight:700;background:var(--bg-color,#f3f6fa)}" +
            ".cn-cuon{overflow-x:auto;border-radius:10px;border:1px solid var(--border-color,#e2e7ee)}" +
            ".cn-khoi{display:flex;gap:6px;overflow-x:auto;padding:0 0 8px}.cn-khoi button{flex:0 0 auto;height:34px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);padding:0 10px;font:inherit;font-size:13px;cursor:pointer;color:var(--text-color,#4c5768)}" +
            ".cn-khoi button.on{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:#fff!important;font-weight:600}" +
            ".cn-hd{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:8px 12px;margin-bottom:8px;font-size:13px;line-height:1.5}" +
            ".cn-hd summary{cursor:pointer;font-weight:600;color:var(--primary-color,#3166b3);min-height:24px}.cn-hd ul{margin:6px 0 0;padding-left:18px}" +
            ".cn-dc{display:block;font-size:13px;color:var(--font-color,#7a869c)}.cn-dc b{font-weight:600;color:var(--text-color,#4c5768)}" +
            ".cn-xem{position:fixed;inset:0;z-index:1070;background:rgba(15,20,30,.72);display:flex;flex-direction:column;align-items:center;justify-content:center;padding:16px}" +
            ".cn-xem img{max-width:100%;max-height:calc(100vh - 140px);border-radius:10px;background:var(--bg-card, #fff)}" +
            ".cn-xem .hang2{display:flex;gap:8px;width:100%;max-width:420px;margin-top:8px}.cn-xem .cn-nut{flex:1;white-space:nowrap;padding:0 8px;min-width:0}" +
            /* theme tô màu chữ / viền chung cho button: giữ màu riêng của popup */
            ".cn .cn-1,.cn .cn-nut.chinh,.cn .cn-nut.ra{color:#fff!important}.cn .cn-1.xong{color:var(--color-success-text,#1f9d55)!important}.cn .cn-tab button{border-top:0!important;border-left:0!important;border-right:0!important;border-radius:0!important;box-shadow:none!important}";
        document.head.appendChild(s);
    }

    /* ---------- khung popup ---------- */
    function mo(opt) {
        opt = opt || {};
        css();
        if (st) dong(true);
        /* 16/12 MODUYET-1612b (chủ dự án «khi bấm Mở duyệt thì chọn luôn dự án đó»): danh sách dự án nhớ từ lần mở trước không có dự án được chỉ định
           (vừa được giao / đổi đơn vị / phiên cũ) → nạp lại trước khi chọn, không rơi sang dự án khác */
        if (opt.duAnId && _duan && !(_duan.DuAn || []).some(function (x) { return String(x.Id).toUpperCase() === String(opt.duAnId).toUpperCase(); })) _duan = null;
        var laNhung = !!(opt.host && opt.host.nodeType === 1);
        var el = document.createElement("div"); el.className = "cn" + (laNhung ? " cn-nhung" : ""); el.setAttribute("role", laNhung ? "region" : "dialog"); el.setAttribute("aria-label", "Chấm công nhanh");
        el.innerHTML =
            "<div class='cn-dau'><h3><i class='fa fa-qrcode' style='color:var(--primary-color,#3166b3)'></i> Chấm công nhanh</h3>" +
            "<button type='button' class='cn-nut cn-sln cn-anq' title='Nhập nhanh sản lượng dự án này: lưới người × việc × ngày, dán Excel, tạm tính tiền' aria-label='Nhập nhanh sản lượng'><i class='fa fa-th' aria-hidden='true'></i><span class='cn-dact-chu'> Sản lượng</span></button>" +   // 07/12 link sâu hai chiều với Nhập nhanh sản lượng (màn gốc nhập sản lượng)
            (window.SBDaCuaToi ? "<button type='button' class='cn-nut cn-dact' title='Dự án của tôi: người lao động, duyệt, sản lượng, thu nhập' aria-label='Dự án của tôi'><i class='fa fa-users-cog' aria-hidden='true'></i><span class='cn-dact-chu'> Dự án của tôi</span></button>" : "") +   // 07/12 sb-duan-cuatoi.js
            "<button type='button' class='cn-nut cn-tailai' title='Tải lại dữ liệu mới nhất' aria-label='Tải lại'><i class='fa fa-sync-alt' aria-hidden='true'></i><span class='cn-dact-chu'> Tải lại</span></button>" +   // 16/12 (chủ dự án «bổ sung thêm nút refresh»): mọi tab
            "<button type='button' class='cn-nut cn-dong' title='Đóng' aria-label='Đóng'>&times;</button></div>" +
            "<div class='cn-loc'><select class='da' aria-label='Dự án'><option value=''>Đang tải dự án…</option></select>" +
            "<input type='date' class='ngay' aria-label='Ngày chấm'><select class='ca' aria-label='Ca'></select></div>" +
            "<div class='cn-tab' role='tablist'><button type='button' data-tab='hn' title='Toàn cảnh chấm công hôm nay: nhân viên công ty + thời vụ, ai chưa chấm, đi muộn, nghỉ phép — nhắc / duyệt ngay'>Hôm nay</button><button type='button' data-tab='bc' title='Bảng công tháng nhân viên công ty: ma trận người × ngày, chốt 3 cấp, xuất Excel'>Bảng công</button><button type='button' data-tab='all' title='Mọi dự án được phân công: ai vừa chấm, mới nhất trước, gom theo dự án'>Tất cả dự án</button><button type='button' data-tab='tq'>Tổng quan</button><button type='button' data-tab='dd'>Điểm danh</button><button type='button' data-tab='ho' style='display:none'>Vào / ra</button><button type='button' data-tab='duyet'>Duyệt</button>" +
            "<button type='button' data-tab='the'>Mã chấm công</button><button type='button' data-tab='ma'>Mã các dự án</button><button type='button' data-tab='chot'>Duyệt cuối</button><button type='button' data-tab='pq' style='display:none'>Phân công</button><button type='button' data-tab='uq' style='display:none' title='Uỷ quyền chấm công nhiều cấp: ai uỷ quyền cho ai, thời hạn, ai đã chấm'>Uỷ quyền</button><button type='button' data-tab='log'>Nhật ký</button><button type='button' data-tab='toi' style='display:none'>Của tôi</button></div>" +
            "<div class='cn-gps'></div><div class='cn-tim'><input type='search' placeholder='Tìm tên, SĐT, CCCD…' aria-label='Tìm theo tên, số điện thoại, CCCD hoặc mã nhân sự'></div>" +
            "<div class='cn-than'><div class='cn-rong'>Đang tải…</div></div><div class='cn-chan'></div>";
        if (laNhung) { opt.host.innerHTML = ""; opt.host.appendChild(el); } else document.body.appendChild(el);
        st = { el: el, nhung: laNhung, tab: opt.tab || (laNhung ? "hn" : "tq") /* 05/12: bản nhúng mở «Hôm nay» (điều hành) */, ds: [], chon: {}, gps: null, watch: null, duAn: null, ca: [], dd: null, to: "", khoi: null };
        st.opt = opt;   // 16/12: dựng lại sau khi đăng nhập lại
        var q = function (s) { return el.querySelector(s); };
        q(".ngay").value = homNay(); q(".ngay").max = homNay();
        q(".cn-dong").onclick = function () { dong(); };
        q(".cn-tailai").onclick = function () {
            var b = this, doi = st.tab === "dd" && st.dd ? st.dd.ds.filter(function (x) { return ddDoi(x.Id); }).length && st.dd.daLuu
                : Array.prototype.some.call(el.querySelectorAll(".cn-than .cn-dk input"), function (i) { return i.value !== i.defaultValue; });
            (doi ? hoi("Đang có thay đổi chưa lưu. Tải lại sẽ bỏ các thay đổi này.", "Tải lại") : Promise.resolve(true)).then(function (co) {
                if (!co || !st) return;
                var i = b.querySelector("i"); b.disabled = true; i.classList.add("fa-spin");
                var xong = function () { b.disabled = false; i.classList.remove("fa-spin"); b.title = "Tải lại dữ liệu mới nhất (vừa tải lúc " + lucMayStr().slice(11, 16) + ")"; };
                napDuAn().then(function () { if (st) taiLai(); xong(); }, function (m) { xong(); thongBao(m, true); });
            });
        };
        q(".cn-sln").onclick = function () {
            var da = q(".da").value; if (!da) return;
            (window.SBSanLuongNhanh ? $.Deferred().resolve().promise() : $.ajax({ url: "/js/sb-sanluong-nhanh.js?v=1313av", dataType: "script", cache: true }))
                .then(function () {
                    // 10/12/2026: đang NHÚNG trong màn (Chấm công sản lượng › Duyệt) → giữ khung, mở cửa sổ nhập đè lên, đóng xong tải lại danh sách
                    //   (trước: dong() gỡ khung nhúng → màn gốc tưởng còn nhúng, tab Duyệt trống tới khi tải lại trang)
                    if (st && st.nhung) window.SBSanLuongNhanh.mo({ duAnId: da, khiDong: function () { if (st && st.nhung) taiLai(); } });
                    else { dong(); window.SBSanLuongNhanh.mo({ duAnId: da }); }
                }, function () { thongBao("Không tải được Nhập nhanh sản lượng.", true); });
        };
        // 09/12: nhập thay người chưa khai + tô ô khác số tự khai ngay khi sửa
        el.addEventListener("click", function (e) { var b = e.target.closest && e.target.closest(".cn-nhapthay"); if (b) q(".cn-sln").click(); });
        el.addEventListener("input", function (e) {
            var i = e.target; if (!i.matches || !i.matches(".cn-dk input[data-goc]")) return;
            i.classList.toggle("cn-khac", i.value !== i.dataset.goc);
        });
        if (q(".cn-dact")) q(".cn-dact").onclick = function () { var da = q(".da").value; dong(); window.SBDaCuaToi.mo({ duAnId: da }); };   // 07/12
        if (!laNhung) el.addEventListener("keydown", function (e) { if (e.key === "Escape") dong(); });
        q(".cn-tab").onclick = function (e) { var b = e.target.closest("button[data-tab]"); if (b) { st.tab = b.dataset.tab; st.chon = {}; st.khoi = null; taiLai(); } };
        q(".da").onchange = function () { st.chon = {}; st.khoi = null; st.to = ""; try { localStorage.setItem("sbChamNhanhDuAn", this.value); localStorage.setItem("sbChamNhanhDuAnLuc", lucMayStr()); } catch (z) { } taiLai(); };
        q(".ngay").onchange = function () { st.chon = {}; taiLai(); };
        q(".cn-tim input").oninput = veDs;
        batGps();
        layDuan().then(function (d) {
            _duan = d;
            var ds = d.DuAn || [];
            st.ca = d.Ca || [];
            q(".ca").innerHTML = st.ca.map(function (c) { return "<option value='" + esc(c.Id) + "'>" + esc(c.TenCa) + " " + esc(c.BatDau) + "–" + esc(c.KetThuc) + "</option>"; }).join("") || "<option value=''>Ca mặc định</option>";
            q(".cn-tab button[data-tab=toi]").style.display = d.CaNhan ? "" : "none";
            // tab Phân công: ceo / quản trị, hoặc người được CEO uỷ quyền duyệt cuối (bit 8) ở ít nhất 1 dự án — chỉ phân công trong dự án đó
            q(".cn-tab button[data-tab=pq]").style.display = d.LaCeo || (!d.KhongTaiKhoan && (d.DuAn || []).some(function (x) { return x.Quyen & 8; })) ? "" : "none";
            // 06/12: tab Uỷ quyền — người có quyền chấm (gốc CEO phân công hoặc được uỷ quyền), kể cả quét mã không tài khoản
            q(".cn-tab button[data-tab=uq]").style.display = d.LaCeo || (d.DuAn || []).some(function (x) { return x.Quyen & 2; }) ? "" : "none";
            if (!d.QuanLyNs) { var bBc = q(".cn-tab button[data-tab=bc]"); if (bBc) bBc.style.display = "none"; }
            if (CFG || d.KhongTaiKhoan) { ["the", "ma", "toi", "pq", "all", "hn", "bc"].forEach(function (t) { var b = q(".cn-tab button[data-tab=" + t + "]"); if (b) b.style.display = "none"; }); if (st.tab === "all" || st.tab === "hn") st.tab = "tq"; }
            if (CFG || d.KhongTaiKhoan) ["the", "ma", "toi", "pq"].forEach(function (t) { var b = q(".cn-tab button[data-tab=" + t + "]"); if (b) b.style.display = "none"; });
            if (!ds.length) {   // không có quyền chấm hộ: chỉ còn «Của tôi» (nếu tài khoản gắn hồ sơ thời vụ) + «Hôm nay» nếu quản lý nhân sự công ty
                el.querySelectorAll(".cn-tab button").forEach(function (b) { if (b.dataset.tab !== "toi") b.style.display = "none"; });
                if (!CFG && !d.KhongTaiKhoan && d.QuanLyNs) { q(".cn-tab button[data-tab=hn]").style.display = ""; q(".cn-tab button[data-tab=bc]").style.display = ""; if (st.tab !== "bc") st.tab = "hn"; taiLai(); return; }
                q(".da").innerHTML = "<option value=''>—</option>";
                if (d.LaCeo) { q(".cn-tab button[data-tab=pq]").style.display = ""; st.tab = "pq"; taiLai(); return; }
                if (d.CaNhan) { st.tab = "toi"; taiLai(); } else q(".cn-than").innerHTML = "<div class='cn-rong'>Bạn chưa được CEO phân công theo dõi / quản lý chấm công dự án nào. Chỉ người được phân công mới thấy dự án (ceo mở popup → tab Phân công).</div>";
                return;
            }
            q(".da").innerHTML = ds.map(function (x) { return optDa(x, x.SoNguoi ? " (" + x.SoNguoi + " người)" : ""); }).join("");
            var nho = null, nhoLuc = ""; try { nho = localStorage.getItem("sbChamNhanhDuAn"); nhoLuc = localStorage.getItem("sbChamNhanhDuAnLuc") || ""; } catch (z) { }
            /* 07/12 Đợt 3: không chỉ định dự án → tự chọn dự án có người lao động phát sinh sự kiện MỚI NHẤT (quét / khai / đăng ký / đề xuất / chấm công lao động),
               trừ khi người dùng vừa tự chọn dự án khác SAU sự kiện đó (giữ lựa chọn của họ). */
            var moiNhat = ds.filter(function (x) { return x.SuKienCuoi; }).sort(function (a, b) { return a.SuKienCuoi < b.SuKienCuoi ? 1 : -1; })[0];
            var tuChon = !opt.duAnId && moiNhat && String(moiNhat.Id).toUpperCase() !== String(nho || "").toUpperCase() && moiNhat.SuKienCuoi.replace(" ", "T") > nhoLuc;
            var muon = (opt.duAnId || (tuChon ? moiNhat.Id : nho) || (moiNhat && moiNhat.Id) || "").toUpperCase();
            if (ds.some(function (x) { return x.Id.toUpperCase() === muon; })) q(".da").value = ds.filter(function (x) { return x.Id.toUpperCase() === muon; })[0].Id;
            if (opt.duAnId && q(".da").value.toUpperCase() !== String(opt.duAnId).toUpperCase())   // 16/12 MODUYET-1612b: không lặng lẽ mở dự án khác
                thongBao("Không mở được dự án được chọn: bạn chưa được giao quản lý chấm công dự án này, hoặc dự án thuộc đơn vị khác. Đang hiện dự án " + (q(".da").selectedOptions[0] ? q(".da").selectedOptions[0].text : "khác") + ".", true);
            else if (opt.duAnId) try { localStorage.setItem("sbChamNhanhDuAn", q(".da").value); localStorage.setItem("sbChamNhanhDuAnLuc", lucMayStr()); } catch (z) { }
            /* 16/12 MODUYET-1612 (chủ dự án): mở không chỉ định tab mà dự án đang chọn có ngày công / người mới chờ duyệt → vào thẳng tab Duyệt */
            if (!opt.tab && !st.nhung) { var daChon = ds.filter(function (x) { return x.Id === q(".da").value; })[0]; if (daChon && ((daChon.SoChoDuyet || 0) + (daChon.SoDangKy || 0)) > 0) st.tab = "duyet"; }
            if (tuChon && nho) thongBao("Đã chọn dự án có sự kiện mới nhất: " + (moiNhat.MaDuAn || moiNhat.TenDuAn) + " (" + moiNhat.SuKienCuoi.substr(11, 5) + " " + moiNhat.SuKienCuoi.substr(8, 2) + "/" + moiNhat.SuKienCuoi.substr(5, 2) + ").");
            taiLai();
        }, function (m) { q(".cn-than").innerHTML = "<div class='cn-rong'>" + esc(m) + "</div>"; });
        return el;
    }
    function lucMayStr() { var d = new Date(), p = function (n) { return (n < 10 ? "0" : "") + n; }; return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()) + "T" + p(d.getHours()) + ":" + p(d.getMinutes()) + ":" + p(d.getSeconds()); }
    function dong(giuNhung) {
        if (!st) return;
        if (st.watch != null && navigator.geolocation) navigator.geolocation.clearWatch(st.watch);
        var laNhung = st.nhung;
        st.el.remove(); st = null;
        var g = $("#gridData").data && $("#gridData").data("kendoGrid"); if (g && /\/ChamCongNhanVien(\/|$)/i.test(location.pathname)) g.dataSource.read();
        // 04/12: đóng popup mở chồng lên bản NHÚNG (tab «Chấm công» ở Quản lý công việc) → dựng lại bản nhúng
        if (!giuNhung && !laNhung && _nhung && _nhung.host.isConnected) setTimeout(function () { if (!st && _nhung && _nhung.host.isConnected) mo(_nhung.opt); }, 0);
    }
    var _nhung = null;   // { host, opt } — bản nhúng trong trang (không phải popup)
    function nhung(host, o) {
        if (!host) return; o = $.extend({}, o || {}, { host: host });
        _nhung = { host: host, opt: o };
        if (st && st.nhung && st.el.parentNode === host) return st.el;
        return mo(o);
    }
    function duAn() { var id = st.el.querySelector(".da").value; return ((_duan && _duan.DuAn) || []).filter(function (x) { return x.Id === id; })[0] || null; }

    /* ---------- GPS ---------- */
    function batGps() {
        if (!navigator.geolocation) { st.gpsLoi = "Máy không hỗ trợ định vị"; return; }
        st.watch = navigator.geolocation.watchPosition(function (p) { if (!st) return; st.gps = p.coords; st.gpsLoi = null; veGps(); },
            function (e) { if (!st) return; st.gpsLoi = e.code === 1 ? "Chưa cho phép định vị" : "Chưa lấy được vị trí"; veGps(); },
            { enableHighAccuracy: true, maximumAge: 15000, timeout: 20000 });
    }
    function khoangCach(a, b, c, d) { var r = 6371000, t = Math.PI / 180, x = Math.sin((c - a) * t / 2), y = Math.sin((d - b) * t / 2); var h = x * x + Math.cos(a * t) * Math.cos(c * t) * y * y; return Math.round(2 * r * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h))); }
    function veGps() {
        if (!st) return;
        var g = st.gps, da = duAn(), h = "";
        h += g ? "<span class='chip ok'><i class='fa fa-location-crosshairs'></i> GPS ±" + Math.round(g.accuracy) + " m</span>"
               : "<span class='chip loi'><i class='fa fa-location-crosshairs'></i> " + esc(st.gpsLoi || "Đang lấy vị trí…") + "</span>";
        if (da && da.Lat != null) {
            var kc = g ? khoangCach(da.Lat, da.Lon, g.latitude, g.longitude) : null;
            h += "<span class='chip " + (kc != null && kc > (da.BanKinhM || 300) ? "loi" : "ok") + "'><i class='fa fa-map-marker-alt'></i> Công trường " + (da.BanKinhM || 300) + " m" + (kc != null ? " · bạn cách " + kc.toLocaleString("vi-VN") + " m" : "") + "</span>";
        } else if (da) h += "<span class='chip loi'><i class='fa fa-map-marker-alt'></i> Dự án chưa có vị trí — chưa cảnh báo xa / gần</span>";
        if (da && st.tab !== "log") h += "<button type='button' class='cn-nut cn-vt' " + (g ? "" : "disabled") + "><i class='fa fa-map-pin'></i> " + (da.Lat != null ? "Đặt lại" : "Đặt") + " vị trí dự án tại đây</button>";
        if (da && da.Lat != null && st.tab !== "log") h += "<button type='button' class='cn-nut cn-vtds'><i class='fa fa-map-marked-alt'></i> Điểm thi công…</button>";   // 08/12: nhiều điểm thi công
        var box = st.el.querySelector(".cn-gps"); box.innerHTML = h;
        var b = box.querySelector(".cn-vt"); if (b) b.onclick = datViTri;
        var b2 = box.querySelector(".cn-vtds"); if (b2) b2.onclick = quanLyDiem;
        // 17/12/2026 P1 «một lối đặt vị trí dự án»: một nút mở cửa sổ chung (điểm chính + bán kính + điểm thi công phụ), thay 2 nút cũ
        if (da && st.tab !== "log" && window.SBBanDo && SBBanDo.moViTriDuAn && (b || b2)) {
            var nb = document.createElement("button"); nb.type = "button"; nb.className = "cn-nut cn-vt";
            nb.innerHTML = "<i class='fa fa-map-pin'></i> " + (da.Lat != null ? "Vị trí dự án…" : "Đặt vị trí dự án");
            nb.onclick = moViTriChung; if (b) b.replaceWith(nb); else box.appendChild(nb); if (b2) b2.remove();
        }
    }
    function moViTriChung() {
        var da = duAn(); if (!da) return;
        SBBanDo.moViTriDuAn(da.Id, { ten: da.TenDuAn || da.MaDuAn, gpsNgay: da.Lat == null && !!st.gps,
            xong: function (r) { da.Lat = r.Lat; da.Lon = r.Lon; da.BanKinhM = r.BanKinhM; veGps(); } });
    }
    // 08/12: NHIỀU ĐIỂM THI CÔNG — quản lý các điểm phụ (ngoài điểm mặc định). Linh hoạt: chỉ để cảnh báo bán kính theo điểm gần nhất, không bắt buộc.
    function quanLyDiem() {
        var da = duAn(), g = st.gps; if (!da) return;
        css();
        var nen = document.createElement("div"); nen.className = "cn-quet"; nen.setAttribute("role", "dialog"); nen.setAttribute("aria-label", "Điểm thi công của dự án");
        nen.innerHTML = "<div class='dau'><b>Điểm thi công · " + esc(da.MaDuAn || da.TenDuAn || "dự án") + "</b><button type='button' data-x aria-label='Đóng'>✕</button></div>" +
            "<div class='ds' data-ds style='max-height:none;flex:1'></div>" +
            "<button type='button' class='xong' data-them " + (g ? "" : "disabled") + "><i class='fa fa-plus'></i> Thêm điểm tại vị trí hiện tại" + (g ? " (±" + Math.round(g.accuracy) + " m)" : " — chờ GPS") + "</button>";
        document.body.appendChild(nen);
        function dong() { nen.remove(); document.removeEventListener("keydown", phim, true); }
        function phim(e) { if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(); } }
        document.addEventListener("keydown", phim, true);
        nen.querySelector("[data-x]").onclick = dong;
        var dsEl = nen.querySelector("[data-ds]");
        function ve() {
            api("vitri-ds", { DuAnId: da.Id }).then(function (ds) {
                ds = ds || [];
                dsEl.innerHTML = ds.length ? "" : "<div style='padding:14px;opacity:.7'>Chưa có điểm nào.</div>";
                ds.forEach(function (p) {
                    var kc = g && p.Lat != null ? khoangCach(p.Lat, p.Lon, g.latitude, g.longitude) : null;
                    var row = document.createElement("div"); row.style.cssText = "display:flex;align-items:center;gap:8px";
                    row.innerHTML = "<div style='flex:1'><b>" + esc(p.Ten || (p.MacDinh ? "Điểm mặc định" : "Điểm")) + "</b>" + (p.MacDinh ? " <span style='font-size:12px;opacity:.7'>(mặc định)</span>" : "") +
                        "<div style='font-size:12.5px;opacity:.75'>Bán kính " + (p.BanKinhM || 300) + " m" + (kc != null ? " · bạn cách " + kc.toLocaleString("vi-VN") + " m" : "") + "</div></div>" +
                        (p.MacDinh ? "" : "<button type='button' class='cn-nut do' data-xoa='" + esc(p.Id) + "' title='Xoá điểm này'><i class='fa fa-trash'></i></button>");
                    var bx = row.querySelector("[data-xoa]");
                    if (bx) bx.onclick = function () { hoi("Xoá điểm «" + (p.Ten || "") + "»? (có thể khôi phục nếu cần)", "Xoá").then(function (co) { if (co) api("vitri-xoa", { DuAnId: da.Id, Id: p.Id }).then(function () { thongBao("Đã xoá điểm."); ve(); }, function (m) { thongBao(m, true); }); }); };
                    dsEl.appendChild(row);
                });
            }, function (m) { dsEl.innerHTML = "<div class='loi' style='padding:14px'>" + esc(m || "Không tải được danh sách điểm.") + "</div>"; });
        }
        nen.querySelector("[data-them]").onclick = function () {
            var g2 = st.gps; if (!g2) { thongBao("Chưa lấy được vị trí GPS.", true); return; }
            nhap("Tên điểm thi công (ví dụ «Cổng A», «Kho 2»):", "", "Thêm điểm").then(function (ten) {
                if (!ten) { if (ten === "") thongBao("Nhập tên điểm.", true); return; }
                nhap("Bán kính (m) — chấm ngoài bán kính VẪN ghi nhận, chỉ cảnh báo:", 200, "Lưu").then(function (bk) {
                    if (bk === null) return;
                    api("vitri-them", { DuAnId: da.Id, Ten: ten, Lat: g2.latitude, Lon: g2.longitude, BanKinhM: parseInt(bk, 10) || 200 }).then(function () { thongBao("Đã thêm điểm «" + ten + "»."); ve(); }, function (m) { thongBao(m, true); });
                });
            });
        };
        ve();
    }
    function datViTri() {
        var da = duAn(), g = st.gps; if (!da || !g) return;
        nhap("Đặt vị trí hiện tại (±" + Math.round(g.accuracy) + " m) làm vị trí công trường của dự án «" + da.TenDuAn + "».\nBán kính (m) do bạn chọn — chấm ngoài bán kính VẪN được ghi nhưng có cảnh báo «xa công trường» để bạn kiểm tra:", da.BanKinhM || 300, "Đặt vị trí").then(function (bk) {
            if (bk === null) return;
            api("vitri", { DuAnId: da.Id, Lat: g.latitude, Lon: g.longitude, BanKinhM: parseInt(bk, 10) || 300 }).then(function (r) {
                da.Lat = r.Lat; da.Lon = r.Lon; da.BanKinhM = r.BanKinhM; veGps(); thongBao("Đã đặt vị trí dự án (bán kính " + r.BanKinhM + " m).");
            }, function (m) { thongBao(m, true); });
        });
    }

    /* ---------- tải + vẽ ---------- */
    function taiLai() {
        if (!st) return;
        if (st.tab === "ho") st.tab = "dd";   // 10/12/2026 (chủ dự án bỏ mục 6): tab «Vào / ra» gộp vào «Điểm danh» (nút Vào / Ra trên từng dòng)
        var el = st.el, da = el.querySelector(".da").value;
        tabTheoQuyen();
        el.querySelectorAll(".cn-tab button").forEach(function (b) { b.classList.toggle("on", b.dataset.tab === st.tab); });
        var tabDang = el.querySelector(".cn-tab button.on"), tabKhung = el.querySelector(".cn-tab");   // 16/12: điện thoại — tab đang mở luôn nằm trong tầm nhìn
        if (tabDang && tabKhung.scrollWidth > tabKhung.clientWidth) tabKhung.scrollLeft = tabDang.offsetLeft - tabKhung.offsetLeft - (tabKhung.clientWidth - tabDang.offsetWidth) / 2;
        el.classList.toggle("cn-uq", st.tab === "uq");   // 06/12: tab Uỷ quyền ẩn cả ô ngày tiếng Việt (sb-ngay-vi bọc ô gốc)
        veSoDuyet();
        var toi = st.tab === "toi", ma = st.tab === "ma", tq = st.tab === "tq";
        if (st.tab === "bc") {   // 05/12: BẢNG CÔNG THÁNG (NV công ty)
            ["cn-loc", "cn-gps", "cn-tim", "cn-chan"].forEach(function (k) { el.querySelector("." + k).style.display = "none"; });
            var thB = el.querySelector(".cn-than"); thB.style.padding = ""; bangCong(thB); return;
        }
        if (st.tab === "hn") {   // 05/12: ĐIỀU HÀNH HÔM NAY — không theo 1 dự án; bấm dự án thời vụ → mở ngay trong khung
            ["cn-loc", "cn-gps", "cn-tim", "cn-chan"].forEach(function (k) { el.querySelector("." + k).style.display = "none"; });
            var thH = el.querySelector(".cn-than"); thH.style.padding = "";
            dieuHanh(thH, { moDuAn: function (id, t) {
                var sel = el.querySelector(".da"), o = Array.prototype.filter.call(sel.options, function (x) { return String(x.value).toUpperCase() === String(id).toUpperCase(); })[0];
                if (o) sel.value = o.value;
                st.tab = t || "dd"; st.chon = {}; st.khoi = null; taiLai();
            } });
            return;
        }
        if (st.tab === "all") {   // 04/12: TẤT CẢ DỰ ÁN — ai vừa chấm / đăng ký, gom theo dự án, mới nhất trước; bấm › mở đúng dự án ngay trong khung
            ["cn-loc", "cn-gps", "cn-tim", "cn-chan"].forEach(function (k) { el.querySelector("." + k).style.display = "none"; });
            var thA = el.querySelector(".cn-than"); thA.style.padding = "";
            theoDoi(thA, { moDuAn: function (id, t) {
                var sel = el.querySelector(".da"), o = Array.prototype.filter.call(sel.options, function (x) { return String(x.value).toUpperCase() === String(id).toUpperCase(); })[0];
                if (o) sel.value = o.value;
                st.tab = t === "duyet" ? "duyet" : "log"; st.chon = {}; st.khoi = null; taiLai();
            } });
            return;
        }
        el.querySelector(".cn-loc").style.display = toi || ma ? "none" : "";
        el.querySelector(".cn-gps").style.display = toi || ma || tq || st.tab === "duyet" ? "none" : "";
        el.querySelector(".cn-tim").style.display = st.tab === "log" || toi || tq ? "none" : "";
        if (st.nhung) el.querySelector(el.querySelector(".cn-tim").style.display === "none" ? ".cn-loc" : ".cn-tim").appendChild(el.querySelector(".cn-tailai"));
        el.querySelector(".cn-tim input").placeholder = ma ? "Tìm dự án…" : "Tìm tên, SĐT, CCCD…";
        el.querySelector(".cn-chan").style.display = toi ? "none" : "";
        el.querySelector(".ngay").style.display = st.tab === "the" || st.tab === "duyet" ? "none" : "";
        datTim();
        if (ma) {   // quản lý mã chấm công các dự án công ty (không theo 1 dự án)
            var th0 = el.querySelector(".cn-than"); th0.style.padding = ""; th0.innerHTML = "<div class='cn-rong'>Đang tải…</div>";
            api("ma-ds", {}).then(function (d) { if (!st) return; st.ds = d.DuAn || []; st.maTatCa = d.SoQuanLyTatCa || 0; veDs(); }, function (m) { th0.innerHTML = "<div class='cn-rong'>" + esc(m) + "</div>"; });
            return;
        }
        el.querySelector(".ca").style.display = st.tab === "ho" || st.tab === "dd" ? "" : "none";
        if (st.tab === "chot" || st.tab === "pq") { el.querySelector(".cn-gps").style.display = "none"; el.querySelector(".cn-tim").style.display = st.tab === "pq" ? "" : "none"; }
        if (st.tab === "pq") { el.querySelector(".cn-tim").style.display = st.pqTatCa ? "" : "none"; el.querySelector(".cn-tim input").placeholder = "Lọc theo tên…"; el.querySelector(".ngay").style.display = "none"; }
        datTim();
        var than = el.querySelector(".cn-than");
        if (toi) {   // bảng chấm công của tôi: cùng trang cá nhân (tự chấm, tự khai sản lượng, 31 ngày)
            than.style.padding = "0"; than.innerHTML = "<iframe class='cn-toi' title='Chấm công của tôi' src='/ChamCongNhanVien/Qr?toi=1'></iframe>";
            than.firstChild.style.height = "100%"; return;
        }
        than.style.padding = "";
        veGps();
        if (!da) return;
        than.innerHTML = "<div class='cn-rong'>Đang tải…</div>";
        var tham = { DuAnId: da, Ngay: el.querySelector(".ngay").value, CaId: el.querySelector(".ca").value || null };
        if (st.tab === "duyet") {
            var dxP = $.Deferred(function (q) { api("dx-ds", tham).then(q.resolve, function () { q.resolve(null); }); });   // 07/12 Đợt 3: đề xuất (máy chủ chưa có → bỏ qua)
            $.when(api("dk-ds", tham), api("tk-ds", tham), dxP).then(function (a, b, c) { if (!st) return; st.dk = a || []; st.ds = b || []; st.dx = c; st.lh = null; veDs(); taiLh(da); },
                function (m) { than.innerHTML = "<div class='cn-rong'>" + esc(m) + "</div>"; });
            return;
        }
        if (st.tab === "chot") {
            api("chot-ds", tham).then(function (d) { if (!st) return; st.chot = d; st.ds = []; veDs(); }, function (m) { than.innerHTML = "<div class='cn-rong'>" + esc(m) + "</div>"; st.el.querySelector(".cn-chan").innerHTML = ""; });
            return;
        }
        if (st.tab === "uq") {   // 06/12: UỶ QUYỀN CHẤM CÔNG NHIỀU CẤP — mô-đun riêng sb-uyquyen-cc.js (nạp khi mở tab)
            [".cn-gps", ".cn-tim", ".ngay", ".ca"].forEach(function (c) { var x = el.querySelector(c); if (x) x.style.display = "none"; });
            var chanUq = el.querySelector(".cn-chan"); if (chanUq) chanUq.innerHTML = "";
            napUq().then(function () { if (st && st.tab === "uq") window.SBUyQuyenCC.ve(than, { api: api, duAnId: da, hoi: hoi, thongBao: thongBao }); },
                function () { than.innerHTML = "<div class='cn-rong'>Không tải được chức năng Uỷ quyền.</div>"; });
            return;
        }
        if (st.tab === "pq") {
            api("pq-ds", { DuAnId: da || null, TatCa: st.pqTatCa ? 1 : 0 }).then(function (d) { if (!st) return; st.ds = d || []; veDs(); }, function (m) { than.innerHTML = "<div class='cn-rong'>" + esc(m) + "</div>"; st.el.querySelector(".cn-chan").innerHTML = ""; });
            return;
        }
        if (st.tab === "the") api("diem-the", tham).then(function (d) { if (st) { st.diem = d; if (st.tab === "the") veDs(); } });
        var lenh = st.tab === "ho" ? "ds" : st.tab === "the" ? "the-ds" : st.tab === "dd" ? "dd-ds" : st.tab === "tq" ? "tq" : "log";
        api(lenh, tham).then(function (d) {
            if (!st) return;
            if (st.tab === "dd") { st.dd = { ds: d.Ds || [], tt: {}, goc: {}, ot: {}, gocOt: {}, soGio: d.SoGioCa, daLuu: d.DaLuu, choHs: d.ChoHoSo || [] }; st.dd.ds.forEach(function (x) { var t0 = x.TT === "CM" && x.Muon ? "M" : (x.TT || ""); st.dd.goc[x.Id] = t0; st.dd.tt[x.Id] = t0 || "CM"; st.dd.gocOt[x.Id] = st.dd.ot[x.Id] = +x.OT || 0; }); st.ds = st.dd.ds; st.dd.taiLuc = HD.lucMay(); dienDeXuat(tham); }
            else if (st.tab === "tq") { st.tq = d; st.ds = []; }
            else st.ds = d || [];
            if (st.tab === "dd" && st.chonSau) {   // 10/12: «Vào / ra» gộp vào Điểm danh — chọn sẵn người bị chặn, bấm Vào / Ra trên dòng
                var can2 = {}, co2 = 0; st.chonSau.forEach(function (i) { can2[String(i).toUpperCase()] = 1; });
                st.dd.ds.forEach(function (x) { if (can2[String(x.Id).toUpperCase()] && !(x.GioVao && x.GioRa)) { st.chon[x.Id] = 1; co2++; } });
                st.chonSau = null; thongBao(co2 ? "Đã chọn sẵn " + co2 + " người bị chặn — bấm «Vào» / «Ra» trên dòng của họ để chấm hộ." : "Những người bị chặn đã đủ vào / ra hoặc không có trong danh sách.", !co2);
            }
            if (st.tab === "ho" && st.chonSau) {   // 06/12 lượt 8: từ Nhật ký «Chấm hộ N người bị chặn» → chọn sẵn đúng người (chưa đủ vào / ra)
                var can = {}, co = 0, du = 0; st.chonSau.forEach(function (i) { can[i] = 1; });
                st.ds.forEach(function (x) { if (can[String(x.NhanSuId).toUpperCase()]) { if (x.GioVao && x.GioRa) du++; else { st.chon[x.NhanSuId] = 1; co++; } } });
                var thieu = st.chonSau.length - co - du; st.chonSau = null;
                thongBao(co ? "Đã chọn sẵn " + co + " người bị chặn — bấm «Vào ca» / «Ra ca» ở chân để chấm hộ." + (du ? " " + du + " người đã đủ vào / ra." : "") + (thieu > 0 ? " " + thieu + " người không có trong danh sách chấm hộ ca này." : "")
                    : du ? "Những người bị chặn đã được chấm đủ vào / ra." : "Những người bị chặn không có trong danh sách chấm hộ ca này (đổi ca để tìm).", !co && !du);
            }
            veDs();
        }, function (m) { than.innerHTML = "<div class='cn-rong'>" + esc(m) + "</div>"; st.el.querySelector(".cn-chan").innerHTML = ""; });
    }
    /* 16/12 (chủ dự án «Sửa ô tìm»): gõ không dấu; gõ số thì tìm theo SĐT / CCCD (danh sách chỉ có 4 số cuối thì so 4 số cuối); kèm mã nhân sự */
    function oTim() { return boDau(st.el.querySelector(".cn-tim input").value); }
    function khopTim(x, k) {
        if (!k || boDau(x.HoTen).indexOf(k) >= 0 || boDau(x.MaNV || x.MaNhanSu).indexOf(k) >= 0) return true;
        if (!/^[\d\s.+-]+$/.test(k)) return false;
        var s = k.replace(/\D/g, "").replace(/^84(?=\d{9}$)/, "0"); if (s.length < 3) return false;
        var c4 = String(x.CCCD4 || "");
        return String(x.SDT || "").replace(/\D/g, "").indexOf(s) >= 0 || String(x.CCCD || "").indexOf(s) >= 0 || (!!c4 && (c4.indexOf(s) >= 0 || (s.length >= 9 && s.slice(-4) === c4)));
    }
    function locDs() {
        var k = oTim();
        var ds = st.tab === "dd" && st.to ? st.ds.filter(function (x) { return (x.ToId || "-") === st.to; }) : st.ds;
        if (st.tab === "ma") {
            if (st.maHan) ds = ds.filter(function (x) { var t = x.Token ? hanTT(x) : ""; return st.maHan === "co" ? !!t : st.maHan === "het" ? (t === "het" || t === "chua") : t === st.maHan; });   // 06/12: lọc theo thời hạn mã
            return !k ? ds : ds.filter(function (x) { return boDau((x.MaDuAn || "") + " " + (x.TenDuAn || "")).indexOf(k) >= 0; });
        }
        var kh = khoiChon(); if (kh) ds = ds.filter(function (x) { return (x.Khoi || "CHUAXAC") === kh; });
        if (st.tab === "the" && st.theHan) ds = ds.filter(function (x) { return khopHan(x, st.theHan); });   // 06/12: lọc thẻ theo thời hạn
        return !k ? ds : ds.filter(function (x) { return khopTim(x, k); });
    }
    /* lọc nhóm lao động (hàm dùng chung fn_HR_NSN_KhoiCuaLoai): chức năng ưu tiên THỜI VỤ — mặc định Thời vụ nếu dự án có thời vụ */
    var KHOI = [["THOIVU", "Thời vụ"], ["CTV", "CTV"], ["CHINHTHUC", "Chính thức"], ["CHUAXAC", "Chưa xác định"]];
    function khoiChon() {
        if (st.khoi === null) st.khoi = st.ds.some(function (x) { return x.Khoi === "THOIVU"; }) ? "THOIVU" : "";
        return st.khoi;
    }
    function khoiBar() {
        var dem = {}; st.ds.forEach(function (x) { var k = x.Khoi || "CHUAXAC"; dem[k] = (dem[k] || 0) + 1; });
        var kh = khoiChon();
        return "<div class='cn-khoi' role='group' aria-label='Lọc nhóm lao động'>" + KHOI.filter(function (k) { return dem[k[0]]; }).map(function (k) {
            return "<button type='button' data-khoi='" + k[0] + "' class='" + (kh === k[0] ? "on" : "") + "'>" + k[1] + " (" + dem[k[0]] + ")</button>";
        }).join("") + "<button type='button' data-khoi='' class='" + (!kh ? "on" : "") + "'>Tất cả (" + st.ds.length + ")</button></div>";
    }
    // 06/12: lọc thẻ riêng theo thời hạn (tab Thẻ QR) — chỉ hiện khi có thẻ đã đặt hạn; chọn nhóm → «Chọn tất cả» → «Thời hạn thẻ (n)»
    function khopHan(x, k) { var t = x.Token ? hanTT(x) : ""; return k === "co" ? !!t : k === "het" ? (t === "het" || t === "chua") : t === k; }
    function theHanBar() {
        var dem = { het: 0, sap: 0, co: 0 };
        st.ds.forEach(function (x) { if (khopHan(x, "co")) dem.co++; if (khopHan(x, "het")) dem.het++; if (khopHan(x, "sap")) dem.sap++; });
        if (!dem.co) { st.theHan = ""; return ""; }
        if (st.theHan && !dem[st.theHan]) st.theHan = "";
        var nut = function (k, ten, n) { return "<button type='button' data-thehan='" + k + "' class='" + ((st.theHan || "") === k ? "on" : "") + "'>" + ten + " (" + n + ")</button>"; };
        return "<div class='cn-khoi cn-hanloc' role='group' aria-label='Lọc thẻ theo thời hạn'>" + nut("", "Mọi thẻ", st.ds.length) + (dem.het ? nut("het", "⛔ Hết hạn", dem.het) : "") +
            (dem.sap ? nut("sap", "⏳ Sắp hết hạn", dem.sap) : "") + nut("co", "Có thời hạn", dem.co) + "</div>";
    }
    // 06/12: thanh lọc thời hạn mã (tab Mã các dự án) — chỉ hiện khi có mã đã đặt hạn
    function hanBar() {
        var dem = { het: 0, sap: 0, co: 0 };
        st.ds.forEach(function (x) { var t = x.Token ? hanTT(x) : ""; if (t) dem.co++; if (t === "het" || t === "chua") dem.het++; if (t === "sap") dem.sap++; });
        if (!dem.co && !st.maHan) return "";
        var nut = function (k, ten, n) { return "<button type='button' data-han='" + k + "' class='" + ((st.maHan || "") === k ? "on" : "") + "'>" + ten + (n != null ? " (" + n + ")" : "") + "</button>"; };
        return "<div class='cn-khoi cn-hanloc' role='group' aria-label='Lọc theo thời hạn mã'>" + nut("", "Tất cả", st.ds.length) + nut("het", "⛔ Hết hạn / chưa hiệu lực", dem.het) +
            nut("sap", "⏳ Sắp hết hạn (≤ 7 ngày)", dem.sap) + nut("co", "Có thời hạn", dem.co) +
            (st.maHan ? "<button type='button' class='cn-hanloat' title='Đặt / gia hạn cùng lúc cho mọi mã đang lọc (mỗi mã ghi lịch sử riêng)'><i class='fa fa-hourglass-half'></i> Gia hạn " + locDs().filter(function (x) { return x.Token; }).length + " mã đang lọc</button>" : "") + "</div>";   // 06/12: gia hạn hàng loạt
    }
    function ganKhoi(than) { than.querySelectorAll(".cn-khoi button").forEach(function (b) { b.onclick = function () { st.khoi = b.dataset.khoi; st.chon = {}; veDs(); }; }); }
    function khoa(x) { return x.NhanSuId || x.Id; }
    function veSoDuyet() {
        var da = st && duAn(), b = st && st.el.querySelector(".cn-tab button[data-tab=duyet]"); if (!b) return;
        var n = da ? (da.SoChoDuyet || 0) + (da.SoDangKy || 0) : 0;
        b.innerHTML = "Duyệt" + (n ? "<span class='so'>" + n + "</span>" : "");
    }
    function napDuAn() { return api("duan").then(function (d) { _duan = d; veSoDuyet(); if (!CFG) $(document).trigger("sb:choduyet", [d]); }); }   // 16/12 SODUYET-1612: số chờ duyệt trên biểu tượng Điểm danh hôm nay
    function veDs() {
        if (!st) return;
        var than = st.el.querySelector(".cn-than");
        than.classList.toggle("dd-gon", st.tab === "dd");   // 10/12/2026: Điểm danh — các hàng lọc dồn chung hàng (CSS ddCss)
        if (st.tab !== "dd" && typeof window.sbclDdCheCho === "function") { var cho0 = document.getElementById("sbclDdChe"); if (cho0) { cho0.innerHTML = ""; if (window.sbclDdCheDongBo) window.sbclDdCheDongBo(); } }
        if (st.tab === "log") return veLog(than);
        if (st.tab === "dd") return veDiemDanh(than);
        if (st.tab === "duyet") return veDuyet(than);
        if (st.tab === "tq") return veTongQuan(than);
        if (st.tab === "ma") return veMa(than);
        if (st.tab === "chot") return veChot(than);
        if (st.tab === "pq") return vePq(than);
        var hb = st.tab === "the" ? theHanBar() : "";   // tính trước locDs (tự bỏ lọc thời hạn khi nhóm rỗng)
        var ds = locDs();
        var rongTb = "<div class='cn-rong'>" + (st.ds.length ? "Không có người khớp." : "Dự án chưa có nhân lực thời vụ (Nhân sự dự án / Nhân lực dự án).") + "</div>";
        // 07/12: tab Mã chấm công vẫn hiện MÃ CHUNG khi chưa có người — người mới quét chính mã này để đăng ký
        if (!ds.length && !(st.tab === "the" && st.diem && st.diem.Token)) { than.innerHTML = rongTb; veChan(); return; }
        var dau = huongDan(st.tab) + (st.tab === "the" ? "" : khoiBar());
        // 04/12: cấu hình chụp ảnh của dự án. 06/12 (chủ dự án quyết): MẶC ĐỊNH BẮT BUỘC chụp ảnh khi tự chấm QR; quản lý TẮT được từng dự án (có lý do + lịch sử)
        if (st.tab === "ho") { var daA = duAn() || {};
            // 09/12/2026 (chủ dự án): QUÉT MÃ CHẤM CÔNG LUÔN BẮT BUỘC CHỤP ẢNH — bỏ nút «Bỏ bắt buộc» để không ai tắt được (kiểm soát người chấm từ xa).
            dau += "<div class='cn-tong' style='align-items:center'><span><i class='fa fa-camera'></i> Chụp ảnh khi quét mã chấm công: <b class='canh'>BẮT BUỘC (áp dụng mọi dự án — không tắt được)</b></span>" +
                "<button type='button' class='cn-nut cn-lsanh' style='height:34px' title='Lịch sử bật / tắt chụp ảnh của dự án (ai, khi nào, cũ → mới, lý do)'><i class='fa fa-history'></i> Lịch sử</button></div>"; }
        if (st.tab === "the" && st.diem && st.diem.Token)
            dau += "<div class='cn-the'><div class='mq-tren'>" +   /* 07/12: hiện luôn mã QR chung (bấm = xem lớn · gửi Zalo · lưu ảnh) */
                "<button type='button' class='mq-qr cn-qrchung' data-url='" + esc(location.origin + "/ChamCongNhanVien/Qr?d=" + st.diem.Token) + "' title='Bấm để xem lớn · gửi Zalo · lưu ảnh' aria-label='Mã QR chung chấm công của dự án'>Đang vẽ mã…</button><div class='mq-nd'>" +
                "<div class='dau2'><b><i class='fa fa-qrcode'></i> MÃ CHUNG cho tất cả lao động của dự án</b></div>" +
                "<small>Dán tại chỗ điểm danh; MỌI người quét cùng một mã bằng điện thoại CỦA MÌNH, lần đầu xác nhận SĐT + 4 số cuối CCCD + ảnh chân dung (hoặc đăng ký mới), sau đó tự chấm và tự khai sản lượng. " +
                (st.diem.SoThietBi || 0) + " điện thoại đã khoá.</small>" + hanChu(st.diem) + "</div></div><div class='hang2'><button type='button' class='cn-nut chinh cn-indiem' data-kho='A4' title='In mã khổ A4 kèm hướng dẫn, dán tường / bảng tin tại điểm thi công'><i class='fa fa-print'></i> In A4</button>" +
                "<button type='button' class='cn-nut cn-indiem' data-kho='A5' title='In mã khổ A5, dán cửa / cột / bàn điểm danh'><i class='fa fa-print'></i> In A5</button>" +
                "<button type='button' class='cn-nut cn-xemdiem' title='Xem mã ngay trên màn hình; gửi Zalo, sao chép link, lưu ảnh'><i class='fa fa-paper-plane'></i> Xem · gửi Zalo</button>" +
                "<button type='button' class='cn-nut cn-doidiem' title='Tạo mã điểm MỚI, mã đang dán hết hiệu lực — dùng khi mã bị chụp lan ra ngoài hoặc nghi gian lận'><i class='fa fa-rotate'></i> Đổi mã</button>" +
                "<button type='button' class='cn-nut cn-handiem' title='Đặt / gia hạn thời hạn hiệu lực của mã chung (quá hạn không chấm được) + lịch sử'><i class='fa fa-hourglass-half'></i> Thời hạn</button></div>" +
                "<small style='margin-top:6px'>Gửi mã này qua Zalo hoặc in dán tại điểm thi công — mọi người quét cùng một mã để chấm công, khai kết quả làm việc, đăng ký người mới.</small>" +
                "<small style='margin-top:6px'><b>Đổi mã</b>: tạo mã điểm mới khi mã đang dán bị chụp ảnh gửi ra ngoài (có người chấm từ xa) hoặc nghi gian lận. Mã cũ hết hiệu lực ngay — phải in và dán lại mã mới. Điện thoại đã khoá vẫn dùng bình thường với mã mới, không phải xác nhận lại.</small></div>";
        if (st.tab === "the") dau += "<div class='cn-dc' style='margin:4px 0 8px'><b>Thẻ riêng từng người (tuỳ chọn)</b> — chỉ cần cho người không có điện thoại riêng; bình thường mọi người dùng mã chung ở trên.</div>" + khoiBar() + hb;
        than.innerHTML = dau + (ds.length ? "" : rongTb) + ds.map(function (x) {
            var c = !!st.chon[x.NhanSuId], dong2, nut = "";
            if (st.tab === "ho") {
                var tiep = !x.GioVao ? "vao" : !x.GioRa ? "ra" : "xong";
                dong2 = "<small>" + (x.GioVao ? "Vào " + esc(x.GioVao) : "Chưa vào") + " · " + (x.GioRa ? "Ra " + esc(x.GioRa) : "chưa ra") +
                    // 09/12: DIEM = tự quét mã QR dự án (trước hiện nhầm «hộ:» tên trống); chỉ ghi «hộ: …» khi có người chấm hộ
                    (x.CachCham ? " · " + (x.CachCham === "QR" ? "thẻ QR" : x.CachCham === "DIEM" ? "quét mã dự án" : x.CachCham === "THAY" ? "chấm thay: " + esc(x.NguoiCham) : x.NguoiCham ? "hộ: " + esc(x.NguoiCham) : x.CachCham === "HO" ? "chấm hộ" : esc(x.CachCham)) : "") + "</small>" +
                    (x.NgoaiPhamVi ? "<small class='canh'>Cách công trường " + esc(x.KhoangCachM) + " m</small>" : "");
                // 04/12: chụp ảnh chỉ khi quản lý yêu cầu riêng người này — nút camera bật / tắt (tô màu = đang yêu cầu)
                nut = (duAn() || {}).BatAnhDuAn ? "" : "<button type='button' class='cn-nut cn-batanh' data-id='" + esc(x.NhanSuId) + "' data-bat='" + (x.BatAnh ? 1 : 0) + "' title='" + (x.BatAnh ? "Đang yêu cầu chụp ảnh khi chấm — bấm để bỏ" : "Yêu cầu người này chụp ảnh khi chấm công") + "' aria-pressed='" + !!x.BatAnh + "' style='width:41px;min-width:41px;padding:0" + (x.BatAnh ? ";color:var(--color-danger-text,#c0392b);border-color:var(--danger-color,#c0392b)" : ";color:var(--font-color,#7a869c)") + "'><i class='fa fa-camera'></i></button>" +
                    "<button type='button' class='cn-1 " + tiep + "' data-id='" + esc(x.NhanSuId) + "'>" + (tiep === "vao" ? "Vào" : tiep === "ra" ? "Ra" : "✓ Đủ") + "</button>";
                // 07/12/2026: sửa giờ / khối lượng của người này trong ngày ngay tại chỗ (sb-cc-suanhanh.js; tháng đã chi cần lý do, giữ số đã chi, lưu lịch sử)
                if (window.sbCcSuaNhanh) nut = "<button type='button' class='cn-nut cn-suacong' data-id='" + esc(x.NhanSuId) + "' title='Sửa giờ / khối lượng đã chấm của " + esc(x.HoTen) + " ngày này' aria-label='Sửa công của " + esc(x.HoTen) + "' style='width:41px;min-width:41px;padding:0'><i class='fa fa-pen'></i></button>" + nut;
                if (x.BatAnh && !(duAn() || {}).BatAnhDuAn) dong2 += "<small class='canh'>Phải chụp ảnh khi chấm công</small>";
                // 08/12: trao đổi 2 chiều + đình chỉ / đuổi việc người đã duyệt (gắn phiếu đăng ký thời vụ)
                nut += "<button type='button' class='cn-nut cn-td' data-id='" + esc(x.NhanSuId) + "' data-ten='" + esc(x.HoTen) + "' title='Nhắn phản hồi / đình chỉ (đuổi việc) " + esc(x.HoTen) + "' aria-label='Trao đổi, đình chỉ " + esc(x.HoTen) + "' style='width:41px;min-width:41px;padding:0'><i class='fa fa-comment-dots'></i></button>";
                nut = qrNguoiHtml(x.NhanSuId, (duAn() || {}).Id) + nut;   // 07/12: thẻ QR riêng luôn hiện cạnh tên (nguyên tắc QR người lao động)   // 06/12: dự án bắt buộc → đã báo ở đầu danh sách
            } else {
                dong2 = "<small>" + (x.Token ? "Thẻ cấp " + ngayVN(x.NgayCap) + " · " + esc(x.NguoiCap || "") + (x.SoLanDung ? " · đã quét " + x.SoLanDung + " lần" : "") : "Chưa có thẻ") +
                    (x.SoTheDaThuHoi ? " · " + x.SoTheDaThuHoi + " thẻ cũ đã thu hồi" : "") + "</small>" + (x.Token ? hanChu(x, 1) : "") +
                    (x.DienThoaiTu ? "<small>Điện thoại khoá từ " + ngayVN(x.DienThoaiTu) + "</small>" : "");
                if (x.DienThoaiTu) nut += "<button type='button' class='cn-nut cn-go' data-id='" + esc(x.NhanSuId) + "' title='Gỡ khoá điện thoại để kích hoạt lại trên máy mới'><i class='fa fa-mobile-alt'></i></button>";
                if (x.Token) nut += "<button type='button' class='cn-nut cn-anh cn-qrnho' data-id='" + esc(x.NhanSuId) + "' data-url='" + esc(urlThe(x)) + "' title='Thẻ QR của " + esc(x.HoTen) + " — bấm để xem lớn, lưu / gửi ảnh' aria-label='Xem thẻ QR của " + esc(x.HoTen) + "'><i class='fa fa-qrcode'></i></button>";   // 07/12: hiện luôn hình mã
            }
            return "<label class='cn-ng" + (c ? " chon" : "") + "'><input type='checkbox' data-id='" + esc(x.NhanSuId) + "'" + (c ? " checked" : "") + ">" +
                "<div class='t'><b>" + esc(x.HoTen) + "</b><small>" + esc(x.VaiTro || "Thời vụ") + (x.CCCD4 ? " · CCCD …" + esc(x.CCCD4) : "") + "</small>" + dong2 + "</div>" + zl(x.SDT, 1) + nut + "</label>";
        }).join("");
        than.querySelectorAll("input[type=checkbox]").forEach(function (cb) {
            cb.onchange = function () { if (cb.checked) st.chon[cb.dataset.id] = 1; else delete st.chon[cb.dataset.id]; cb.closest(".cn-ng").classList.toggle("chon", cb.checked); veChan(); };
        });
        var bda = than.querySelector(".cn-batda"); if (bda) bda.onclick = function () {
            var daA = duAn() || {}, bat = !daA.BatAnhDuAn;
            // 06/12: mặc định BẮT BUỘC; tắt phải có lý do (máy chủ ghi lịch sử ai / khi nào / cũ → mới)
            (bat ? nhap("BẮT BUỘC mọi người của dự án chụp ảnh tại chỗ mỗi lần tự chấm VÀO / RA. Lý do:", "Kiểm tra đúng người tại hiện trường", "Bắt buộc") : nhap("TẮT bắt buộc chụp ảnh cho dự án này? Người lao động chỉ cần vị trí hiện trường (vẫn có thể tự nguyện chụp ảnh). Lý do tắt (bắt buộc):", "", "Tắt bắt buộc", true))
                .then(function (v) { if (v === null || v === false) return;
                    if (!bat && !String(v).trim()) { thongBao("Nhập lý do tắt bắt buộc chụp ảnh.", true); return; }
                    api("anh-bat", { DuAnId: daA.Id, CaDuAn: 1, Bat: bat ? 1 : 0, LyDo: v }).then(function () { daA.BatAnhDuAn = bat ? 1 : 0; daA.BatAnhMacDinh = 0; thongBao(bat ? "Đã bắt buộc chụp ảnh cả dự án." : "Đã bỏ bắt buộc chụp ảnh."); taiLai(); }, function (m) { thongBao(m, true); }); });
        };
        // 06/12: lịch sử bật / tắt chụp ảnh của dự án (anh-bat {Xem:1}) — khung có nút ✕, bấm nền / Esc để đóng
        var lsa = than.querySelector(".cn-lsanh"); if (lsa) lsa.onclick = function () {
            var daL = duAn() || {};
            api("anh-bat", { DuAnId: daL.Id, Xem: 1 }).then(function (ds) {
                ds = Array.isArray(ds) ? ds : [];
                var gt = function (v) { return v == null ? "—" : v ? "Bắt buộc" : "Không bắt buộc"; };
                var o = document.createElement("div"); o.className = "cn-xem cn-hoi"; o.style.zIndex = 1080; o.setAttribute("role", "dialog");
                o.innerHTML = "<div style='background:var(--color-white,#fff);border-radius:10px;padding:16px;max-width:760px;width:100%;max-height:90vh;display:flex;flex-direction:column'>" +
                    "<div style='display:flex;align-items:center;gap:8px;margin-bottom:10px'><b style='flex:1'><i class='fa fa-history'></i> Lịch sử chụp ảnh khi chấm công — " + esc(daL.MaDuAn || "") + "</b>" +
                    "<button type='button' class='cn-nut cn-dong' style='width:41px;min-width:41px;padding:0' aria-label='Đóng'>✕</button></div>" +
                    (ds.length ? "<div class='cn-cuon' style='overflow:auto'><table class='cn-bang'><thead><tr><th>Khi nào</th><th>Ai</th><th>Áp dụng</th><th>Cũ → mới</th><th>Lý do</th><th>Kết thúc</th></tr></thead><tbody>" +
                        ds.map(function (x) { return "<tr><td>" + esc(x.NgayDat || "") + "</td><td>" + esc(x.NguoiDat || "") + "</td><td style='white-space:normal'>" + esc(x.DoiTuong || "") + "</td><td>" + gt(x.GiaTriCu) + " → <b>" + gt(x.BatBuoc) + "</b></td><td style='white-space:normal'>" + esc(x.LyDo || "") + "</td><td>" + (x.ConHieuLuc ? "đang áp dụng" : esc((x.NgayBo || "") + " · " + (x.NguoiBo || ""))) + "</td></tr>"; }).join("") +
                        "</tbody></table></div>" : "<div class='cn-rong'>Chưa thay đổi lần nào — dự án đang dùng mặc định: BẮT BUỘC chụp ảnh khi tự chấm.</div>") + "</div>";
                var dong = function () { o.remove(); document.removeEventListener("keydown", esc1); }, esc1 = function (e) { if (e.key === "Escape") dong(); };
                o.querySelector(".cn-dong").onclick = dong; o.addEventListener("click", function (e) { if (e.target === o) dong(); }); document.addEventListener("keydown", esc1);
                document.body.appendChild(o);
            }, function (m) { thongBao(m, true); });
        };
        than.querySelectorAll(".cn-batanh").forEach(function (b) { b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation();
            var bat = b.dataset.bat !== "1";
            (bat ? nhap("Yêu cầu người này CHỤP ẢNH tại chỗ làm việc mỗi lần chấm công (mặc định chỉ cần toạ độ). Lý do:", "Kiểm tra đúng người", "Yêu cầu chụp ảnh") : hoi("Bỏ yêu cầu chụp ảnh? Người này chỉ cần toạ độ vị trí khi chấm công.", "Bỏ yêu cầu"))
                .then(function (v) {
                    if (v === null || v === false) return;
                    api("anh-bat", { DuAnId: st.el.querySelector(".da").value, NhanSuIds: [b.dataset.id], Bat: bat ? 1 : 0, LyDo: bat ? v : null })
                        .then(function () { thongBao(bat ? "Đã yêu cầu chụp ảnh khi chấm công." : "Đã bỏ yêu cầu chụp ảnh."); taiLai(); }, function (m) { thongBao(m, true); });
                });
        }; });
        than.querySelectorAll(".cn-1").forEach(function (b) { b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); (b.classList.contains("xong") ? hoi("Người này đã vào và ra. Cập nhật lại giờ RA?", "Cập nhật giờ RA") : Promise.resolve(true)).then(function (co) { if (co) cham([b.dataset.id], b.classList.contains("vao") ? "VAO" : "RA", b); }); }; });
        than.querySelectorAll(".cn-anh").forEach(function (b) { b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); anhThe(st.ds.filter(function (x) { return x.NhanSuId === b.dataset.id; })[0]); }; });
        than.querySelectorAll(".cn-suacong").forEach(function (b) { b.onclick = function (e) {   // 07/12/2026 — sửa công tại chỗ
            e.preventDefault(); e.stopPropagation();
            var n = st.ds.filter(function (x) { return x.NhanSuId === b.dataset.id; })[0] || {};
            window.sbCcSuaNhanh({ duAnId: st.el.querySelector(".da").value, ngay: st.el.querySelector(".ngay").value, nhanSuId: b.dataset.id, hoTen: n.HoTen, neo: b });
        }; });
        than.querySelectorAll(".cn-td").forEach(function (b) { b.onclick = function (e) {   // 08/12 — trao đổi + đình chỉ người đã duyệt
            e.preventDefault(); e.stopPropagation();
            moTraoDoi({ nhanSuId: b.dataset.id, hoTen: b.dataset.ten, trangThai: 1 });
        }; });
        than.querySelectorAll(".cn-go").forEach(function (b) { b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation();
            hoi("Gỡ khoá điện thoại của người này? Họ sẽ phải xác nhận lại (SĐT + 4 số cuối CCCD) trên máy mới.", "Gỡ khoá", true).then(function (co) { if (co) api("tb-go", { DuAnId: st.el.querySelector(".da").value, NhanSuIds: [b.dataset.id] }).then(function (r) { thongBao("Đã gỡ " + r.SoGo + " điện thoại."); taiLai(); }, function (m) { thongBao(m, true); }); });
        }; });
        than.querySelectorAll(".cn-indiem").forEach(function (b) { b.onclick = function () { inDiem(b.dataset.kho); }; });
        var bx = than.querySelector(".cn-xemdiem"); if (bx) bx.onclick = function () { xemDiem(); };
        var bqc = than.querySelector(".cn-qrchung"); if (bqc) bqc.onclick = function (e) { e.preventDefault(); xemDiem(); };   // 07/12
        veQrUrl(than);
        var bhd = than.querySelector(".cn-handiem"); if (bhd) bhd.onclick = function () { var da = duAn() || {}; moHan("DIEM", st.el.querySelector(".da").value, [], st.diem, "Thời hạn mã chung — " + (da.MaDuAn || da.TenDuAn || "dự án")); };   // 06/12
        ganHuongDan(than); ganKhoi(than);
        than.querySelectorAll("button[data-thehan]").forEach(function (b) { b.onclick = function () { st.theHan = b.dataset.thehan; st.chon = {}; veDs(); }; });   // 06/12 (sau ganKhoi để không bị đè)
        var bd = than.querySelector(".cn-doidiem"); if (bd) bd.onclick = function () {
            nhap("ĐỔI MÃ vì lý do bảo mật: mã đang dán / đã gửi Zalo sẽ HẾT HIỆU LỰC ngay (điện thoại đã khoá vẫn dùng mã mới). Lý do:", "Mã bị lộ ra ngoài", "Đổi mã", true).then(function (ly) { if (ly !== null) api("diem-the", { DuAnId: st.el.querySelector(".da").value, CapLai: 1, LyDo: ly }).then(function (d) { st.diem = d; veDs(); thongBao("Đã đổi mã — in lại mã điểm."); }, function (m) { thongBao(m, true); }); });
        };
        veChan();
    }

    /* ---------- hướng dẫn ngắn đầu mỗi tab (mở sẵn lần đầu, nhớ lựa chọn đóng / mở) ---------- */
    var HD = {
        chot: ["Duyệt cuối là gì?", ["Chi phí công thời vụ luôn được cập nhật <b>theo thời gian thực</b> vào «Ghi nhận chi phí thực tế dự án» với nhãn <b>TẠM TÍNH</b> (kèm cảnh báo vượt kế hoạch).",
             "Ba bước: người quản lý (kể cả không tài khoản) <b>kiểm tra</b> → người có tài khoản và quyền Duyệt <b>duyệt</b> → người CEO uỷ quyền (hoặc ceo) <b>duyệt cuối</b> để ra chi phí, thanh toán.",
             "Duyệt cuối đổi nhãn thành <b>ĐÃ DUYỆT CUỐI</b> và khoá bảng công tháng đó; cần sửa thì <b>Hủy duyệt cuối</b>."]],
        pq: ["Phân công người quản lý chấm công", ["Chỉ người được phân công mới <b>thấy dự án</b> (ceo / quản trị thấy tất cả).",
             "Chọn người trong <b>Thông tin nhân sự</b> (ưu tiên người của công ty) — hồ sơ phải <b>đủ họ tên, CCCD, SĐT, ngày sinh, phòng ban</b>; không cần tài khoản: họ quét <b>mã chung</b> của dự án để quản lý. Một dự án có thể <b>nhiều người</b> cùng quản lý; thay ⇄ / thu hồi ✕ bất cứ lúc nào, dữ liệu chấm công đã ghi giữ nguyên.",
             "<b>Uỷ quyền:</b> giao mức «Toàn quyền (gồm duyệt cuối)» cho người có tài khoản → người đó được tự phân công / thay / thu hồi người quản lý <b>trong dự án đó</b> (không phải mọi dự án).",
             "Người không có tài khoản được điểm danh, chấm hộ, <b>kiểm tra</b> ngày công / khối lượng nhưng không duyệt, không duyệt cuối.",
             "<b>Theo dõi chi phí</b>: nhận thông báo + email khi chi phí công thời vụ thay đổi (kế toán / quản lý chi phí)."]],
        dd: ["Điểm danh nhanh là gì?", ["Mặc định mọi người là <b>Có mặt</b> — chỉ cần chạm ô trạng thái của người <b>Vắng / Phép / ½ ngày</b>.",
             "Chọn nhiều người (ô vuông) hoặc lọc theo tổ rồi «Chọn cả tổ» để đặt một lần.", "Bấm <b>Lưu</b>: giờ ca ghi thẳng vào bảng công dự án; người đã có giờ chấm vào/ra hoặc đã duyệt tự khai thì giữ nguyên, không cộng chồng.",
             "Cột phụ cho thấy dữ liệu từ <b>Quản lý chấm công</b> (máy / hiện trường) và <b>Làm việc tại nhà</b> để đối chiếu trước khi lưu."]],
        ho: ["Chấm vào / ra hộ là gì?", ["Chỉ tài khoản được <b>phân quyền Thêm / Cập nhật «Chấm công lao động»</b> (Quản trị → Phân quyền) mới chấm hộ, điểm danh, tạo / thu hồi thẻ; quyền <b>Duyệt</b> để duyệt tự chấm, tự khai, nhân sự mới.",
             "Người có quyền chạm <b>Vào</b> / <b>Ra</b> cho từng người, hoặc chọn nhiều người rồi bấm Vào ca / Ra ca.",
             "Giờ ghi vào <b>Dữ liệu chấm công lao động</b> kèm vị trí GPS và tên người chấm hộ; khi ra ca, giờ làm tự vào bảng công.", "Chọn ngày trước để chấm bù (giờ lấy theo ca)."]],
        duyet: ["Duyệt là gì?", ["Lượt tự chấm <b>hợp lệ ngay</b> (trong bán kính, GPS ±100 m trở xuống, có ảnh chụp, gửi đúng lúc) tự tính công, không vào đây. Lượt <b>gắn cờ ⚑</b> (ngoài bán kính, GPS sai số cao, không ảnh, đồng bộ muộn do mất sóng, thiếu check-out) vào đây để bạn <b>xem ảnh + vị trí</b> rồi duyệt / từ chối.",
             "Người lao động <b>tự chấm</b> (thẻ QR, điện thoại, tài khoản) và <b>tự khai sản lượng</b> → ở trạng thái <b>Chờ kiểm tra</b>, CHƯA tính công.",
             "Đối chiếu với <b>Quản lý chấm công</b>, <b>Làm việc tại nhà</b>, <b>Dữ liệu chấm công lao động</b> (dòng «Đối chiếu»); sửa giờ / sản lượng ngay trên dòng nếu cần.",
             "Cần <b>phân quyền Duyệt «Chấm công lao động»</b> (Quản trị → Phân quyền). Bấm <b>Duyệt</b> để ghi vào bảng công dự án (→ bảng lương, chấm công dự án); <b>Từ chối</b> thì không tính.",
             "<b>Nhân sự mới</b> đăng ký qua QR điểm: xem ảnh CCCD + chân dung, sửa họ tên rồi «Duyệt chính thức» (vào danh sách gốc, công tạm tính thành hợp lệ) hoặc «Từ chối» (huỷ hết)."]],
        the: ["Mã chung hay riêng? Tạo thẻ QR là gì?", ["Cách chính: <b>QR điểm chấm công = mã CHUNG</b> (1 mã / dự án, dán tại chỗ điểm danh). Mọi form — xác nhận lần đầu, đăng ký người mới, vào / ra ca, khai sản lượng, bảng công của tôi — đều mở bằng cách quét mã chung này; người quản lý đăng nhập quét mã cũng mở được Điểm danh / Duyệt. Phương án phụ: <b>thẻ QR cá nhân = mã RIÊNG</b> (cho người không có điện thoại riêng).",
             "<b>Tạo thẻ QR</b> = tạo cho mỗi người một mã QR riêng (thẻ chấm công cá nhân) để <b>in, dán hoặc gửi ảnh</b> qua Zalo.",
             "Người lao động mở camera điện thoại quét thẻ là vào trang chấm công của mình: Vào ca / Ra ca (máy lấy GPS), tự khai sản lượng, xem bảng công — <b>không cần tài khoản, không cần cài ứng dụng</b>.",
             "Mã bí mật, ngẫu nhiên, không chứa họ tên / CCCD. <b>Mất thẻ</b>: «Cấp lại thẻ mới» (thẻ cũ hết hiệu lực ngay). <b>Nghỉ việc</b>: «Thu hồi».",
             "<b>QR điểm chấm công</b> (mã chung): dán tại công trường; mỗi người quét bằng điện thoại của mình, lần đầu xác nhận SĐT + 4 số cuối CCCD + ảnh chân dung (người mới thì đăng ký), sau đó điện thoại được khoá với người đó.",
             "<b>Đổi mã</b> (QR điểm): tạo mã mới khi mã đang dán bị lộ ra ngoài; mã cũ hết hiệu lực, in dán lại. Biểu tượng <i class='fa fa-mobile-alt'></i> ở từng người = <b>gỡ khoá điện thoại</b> (đổi máy / mất máy) để người đó xác nhận lại trên máy mới."]],
        tq: ["Tổng quan là gì?", ["Số liệu chấm công của dự án cho <b>ngày đang chọn</b> và <b>từng ngày trong tháng</b>: có mặt, vắng / phép, chưa chấm, chờ duyệt, cảnh báo xa / không GPS, giờ công, sản lượng, thành tiền (bảng công dự án).",
             "Bấm vào ô số để mở thẳng danh sách (Điểm danh / Duyệt / Nhật ký); bấm một dòng ngày để mở Điểm danh ngày đó.", "Khung đỏ phía trên nhắc việc cần làm: chưa đặt vị trí công trường, ngày công chờ duyệt lâu, người mới chờ xác nhận."]],
        ma: ["Mã các dự án là gì?", ["Mỗi dự án công ty có <b>một mã chấm công chung</b>, <b>tự phát sinh khi có dự án</b> — không cần tạo tay.",
             "Gửi mã qua <b>Zalo</b> hoặc <b>in A4 / A5</b> dán tại điểm thi công; «In mã … dự án có nhân lực» in hàng loạt, mỗi dự án một trang.",
             "<b>Đổi mã</b> (vì lý do bảo mật, khi mã bị lộ): mở dự án → tab «Mã chấm công» → «Đổi mã». Mã cũ hết hiệu lực ngay."]],
        log: ["Nhật ký là gì?", ["Mọi lượt chấm, tự khai, bị từ chối (sai mã, bấm quá nhanh…), cảnh báo xa công trường / không GPS kèm GPS, IP, thiết bị và người chấm hộ — dùng để kiểm soát gian lận."]]
    };
    function huongDan(tab) {
        var h = HD[tab]; if (!h) return "";
        var mo = false; try { mo = localStorage.getItem("sbCnHd2_" + tab) === "1"; } catch (z) { }   // 04/12: mặc định ĐÓNG; người dùng tự mở thì nhớ
        return "<details class='cn-hd' data-hd='" + tab + "'" + (mo ? " open" : "") + "><summary>" + h[0] + "</summary><ul>" + h[1].map(function (x) { return "<li>" + x + "</li>"; }).join("") + "</ul></details>";
    }
    function ganHuongDan(than) {
        var d = than.querySelector(".cn-hd"); if (d) d.addEventListener("toggle", function () { try { localStorage.setItem("sbCnHd2_" + d.dataset.hd, d.open ? "1" : "0"); } catch (z) { } });
    }
    /* đối chiếu nguồn sẵn có: Quản lý chấm công (CHAMCONG), Làm việc tại nhà, Dữ liệu chấm công lao động, Bảng công */
    var TAINHA = { 0: "chưa gửi", 1: "chờ duyệt", 2: "đã duyệt", 3: "không duyệt" };
    function doiChieu(d, gon) {
        if (!d) return "";
        var p = [];
        if (d.CcVao || d.CcRa) p.push("<b>QL chấm công</b> " + (d.CcVao || "?") + "–" + (d.CcRa || "…") + (d.CcHienTruong ? " (hiện trường)" : " (máy)"));
        if (d.TaiNha != null) p.push("<b>Làm tại nhà</b> " + (TAINHA[d.TaiNha] || d.TaiNha));
        if (!gon && (d.DlVao || d.DlRa)) p.push("<b>DL chỉnh lý</b> " + (d.DlVao || "?") + "–" + (d.DlRa || "…") + (d.DlNguon ? " (" + esc(d.DlNguon) + ")" : ""));
        if (!gon && d.BcGio != null) p.push("<b>Bảng công</b> " + so(d.BcGio) + " giờ" + (d.BcSL ? " · SL " + so(d.BcSL) : ""));
        return p.length ? "<span class='cn-dc'>Đối chiếu: " + p.join(" · ") + "</span>" : (gon ? "" : "<span class='cn-dc' style='color:var(--color-danger-text,#c0392b)'>Đối chiếu: không có nguồn nào khác ghi nhận ngày này</span>");
    }

    /* ---------- TỔNG QUAN: số liệu ngày đang chọn + từng ngày trong tháng; bấm số → mở danh sách tương ứng ---------- */
    function moTab(tab, ngay) { if (ngay) st.el.querySelector(".ngay").value = ngay; st.tab = tab; st.chon = {}; st.khoi = null; taiLai(); }
    function veTongQuan(than) {
        var t = st.tq; if (!t) return;
        var ng = (t.Ngay || []).filter(function (x) { return x.Ngay === t.NgayChon; })[0] || {};
        var k = function (so0, nhan, tab, lop, tieuDe) { return "<button type='button' data-tab='" + tab + "' class='" + (lop || "") + "'" + (tieuDe ? " title='" + esc(tieuDe) + "'" : "") + "><b>" + so(so0 || 0) + "</b><small>" + nhan + "</small></button>"; };
        var canh = [];
        if (!t.CoViTri && !(st.el && st.el.closest && st.el.closest("[data-an-vitri]"))) canh.push("Dự án chưa đặt vị trí công trường — chưa cảnh báo được xa / gần (tab Điểm danh → «Đặt vị trí dự án tại đây»).");
        if (t.ChoDuyetTong) canh.push(t.ChoDuyetTong + " ngày công tự chấm / tự khai đang chờ duyệt" + (t.ChoDuyetTuNgay ? " (cũ nhất " + ngayVN(t.ChoDuyetTuNgay) + ")" : "") + ".");
        if (t.DangKyCho) canh.push(t.DangKyCho + " nhân sự mới đăng ký cần xác nhận.");
        var tong = { CoMat: 0, Vang: 0, Phep: 0, ChuaCham: 0, ChoDuyet: 0, Xa: 0, Gio: 0, SL: 0, Tien: 0 };
        (t.Ngay || []).forEach(function (x) { tong.CoMat += (x.CoMat || 0) + (x.NuaNgay || 0); tong.Vang += x.Vang || 0; tong.Phep += x.Phep || 0; tong.ChuaCham += x.ChuaCham || 0; tong.ChoDuyet += x.ChoDuyet || 0; tong.Xa += (x.XaCT || 0) + (x.KhongGps || 0); tong.Gio += (x.Gio || 0) + (x.GioOT || 0); tong.SL += x.SL || 0; tong.Tien += x.Tien || 0; });
        var daTq = duAn();
        than.innerHTML = huongDan("tq") +
            (daTq ? "<div class='cn-tq-qr' style='display:flex;align-items:center;gap:12px;margin-bottom:8px'>" + qrNhoHtml(daTq.Id, "lon") +
                "<div style='min-width:0'><b>Mã QR chấm công " + esc(daTq.MaDuAn || "") + "</b><br><small style='color:var(--font-color,#7a869c)'>Bấm vào mã để xem lớn · gửi Zalo · lưu ảnh · in</small></div></div>" : "") +   // 07/12
            (canh.length ? "<div class='cn-bao' style='font-weight:500'>" + canh.map(esc).join("<br>") + "</div>" : "") +
            "<div class='cn-dc' style='margin-bottom:6px'><b>Ngày " + ngayVN(t.NgayChon) + "</b> — bấm vào số để mở danh sách</div>" +
            "<div class='cn-kpi'>" +
                k(ng.NhanLuc, "Nhân lực", "dd") + k((ng.CoMat || 0) + (ng.NuaNgay || 0), "Có mặt" + (ng.NuaNgay ? " (½: " + ng.NuaNgay + ")" : ""), "dd", "ok") + k((ng.Vang || 0) + (ng.Phep || 0), "Vắng / phép", "dd") +
                k(ng.ChuaCham, "Chưa chấm", "dd", ng.ChuaCham ? "canh" : "", "Trong nhân lực nhưng chưa có điểm danh, giờ vào hay giờ công") +
                k(ng.ChoDuyet, "Chờ duyệt", "duyet", ng.ChoDuyet ? "canh" : "") + k(t.DangKyCho, "Người mới chờ", "duyet", t.DangKyCho ? "canh" : "") +
                k((ng.XaCT || 0) + (ng.KhongGps || 0), "⚠ Xa / không GPS", "log", (ng.XaCT || ng.KhongGps) ? "canh" : "") +
                k((ng.Gio || 0) + (ng.GioOT || 0), "Giờ công", "dd") + k(ng.SL, "Sản lượng", "duyet") +
            "</div>" +
            "<div class='cn-dc' style='margin:4px 0 6px'><b>Tháng " + esc((t.Thang || "").slice(5, 7) + "/" + (t.Thang || "").slice(0, 4)) + "</b> — bấm dòng để mở Điểm danh ngày đó · " +
                (t.CoMaChung ? "mã chung: có" : "chưa có mã chung") + " · " + (t.DienThoaiKhoa || 0) + " điện thoại khoá" + (t.TheRieng ? " · " + t.TheRieng + " thẻ riêng" : "") + "</div>" +
            "<div class='cn-cuon'><table class='cn-bang'><thead><tr><th>Ngày</th><th>Có mặt</th><th>Vắng</th><th>Chưa chấm</th><th>Chờ duyệt</th><th>⚠</th><th>Giờ</th><th>SL</th><th>Thành tiền</th></tr></thead><tbody>" +
            (t.Ngay || []).map(function (x) {
                return "<tr data-ngay='" + x.Ngay + "' class='" + (x.Ngay === t.NgayChon ? "chon" : "") + "'><td>" + x.Ngay.slice(8, 10) + "/" + x.Ngay.slice(5, 7) + "</td><td>" + so((x.CoMat || 0) + (x.NuaNgay || 0)) + "</td><td>" + so((x.Vang || 0) + (x.Phep || 0)) + "</td>" +
                    "<td class='" + (x.ChuaCham ? "canh" : "") + "'>" + so(x.ChuaCham) + "</td><td class='" + (x.ChoDuyet ? "canh" : "") + "'>" + so(x.ChoDuyet) + "</td><td class='" + ((x.XaCT || x.KhongGps) ? "canh" : "") + "'>" + so((x.XaCT || 0) + (x.KhongGps || 0)) + "</td>" +
                    "<td>" + so((x.Gio || 0) + (x.GioOT || 0)) + "</td><td>" + so(x.SL) + "</td><td>" + so(Math.round(x.Tien || 0)) + "</td></tr>";
            }).join("") + "</tbody><tfoot><tr><td>Cộng</td><td>" + so(tong.CoMat) + "</td><td>" + so(tong.Vang + tong.Phep) + "</td><td>" + so(tong.ChuaCham) + "</td><td>" + so(tong.ChoDuyet) + "</td><td>" + so(tong.Xa) + "</td><td>" + so(tong.Gio) + "</td><td>" + so(tong.SL) + "</td><td>" + so(Math.round(tong.Tien)) + "</td></tr></tfoot></table></div>";
        ganHuongDan(than);
        than.querySelectorAll(".cn-kpi button").forEach(function (b) { b.onclick = function () { moTab(b.dataset.tab); }; });
        than.querySelectorAll(".cn-bang tbody tr").forEach(function (r) { r.onclick = function () { moTab("dd", r.dataset.ngay); }; });
        veChan();
    }
    /* ---------- MÃ CÁC DỰ ÁN CÔNG TY: mã tự phát sinh khi có dự án; xem / gửi Zalo / in / đổi mã (bảo mật) ---------- */
    function veMa(than) {
        var ds = locDs();
        than.innerHTML = huongDan("ma") + hanBar() + (ds.length ? ds.map(function (d) {
            return "<div class='cn-the' data-ma='" + esc(d.Id) + "'><div class='mq-tren'>" +
                (d.Token ? "<button type='button' class='mq-qr' data-tok='" + esc(d.Token) + "' title='Bấm để xem lớn · gửi Zalo · lưu ảnh' aria-label='Mã QR chấm công " + esc(d.MaDuAn) + "'>Đang vẽ mã…</button>"
                         : "<button type='button' class='mq-qr' disabled>Chưa có mã</button>") +
                "<div class='mq-nd'><div class='dau2'><b>" + esc(d.MaDuAn) + " — " + esc(d.TenDuAn) + "</b></div>" +
                "<small>" + (d.SoNguoi || 0) + " người · " + (d.SoDienThoai || 0) + " điện thoại khoá · hôm nay " + (d.LuotHomNay || 0) + " lượt chấm" +
                (d.ChoDuyet ? " · <span style='color:var(--color-danger-text,#c0392b)'>" + d.ChoDuyet + " chờ duyệt</span>" : "") + (d.DangKyCho ? " · <span style='color:var(--color-danger-text,#c0392b)'>" + d.DangKyCho + " người mới</span>" : "") + "</small>" +
                "<small>Mã cấp " + ngayVN(d.NgayCap) + (d.NguoiCap ? " (" + esc(d.NguoiCap === "tu-dong" ? "tự động" : d.NguoiCap) + ")" : "") + " · " +
                (d.Lat != null ? "vị trí công trường đã đặt (bán kính " + (d.BanKinhM || 300) + " m)" : "<span style='color:var(--color-danger-text,#c0392b)'>chưa đặt vị trí công trường</span>") + "</small>" +
                "<small>Người quản lý: " + (d.SoQuanLy ? esc(d.TenQuanLy || "") + (d.SoQuanLy > 3 ? " +" + (d.SoQuanLy - 3) : "") : "<span style='color:var(--color-danger-text,#c0392b)'>chưa phân công</span>") +
                (st.maTatCa ? " · " + st.maTatCa + " người quản lý tất cả dự án" : "") + "</small>" + (d.Token ? hanChu(d, 1) : "") + "</div></div>" +
                "<div class='hang2'><button type='button' class='cn-nut chinh m-xem'><i class='fa fa-paper-plane'></i> Xem · gửi Zalo</button><button type='button' class='cn-nut m-in' data-kho='A4'><i class='fa fa-print'></i> In A4</button>" +
                "<button type='button' class='cn-nut m-in' data-kho='A5'><i class='fa fa-print'></i> In A5</button>" + (d.Token ? "<button type='button' class='cn-nut m-han' title='Thời hạn hiệu lực của mã + lịch sử'><i class='fa fa-hourglass-half'></i> Thời hạn</button>" : "") +
                "<button type='button' class='cn-nut m-mo'><i class='fa fa-folder-open'></i> Mở dự án</button>" +
                (_duan && _duan.LaCeo ? "<button type='button' class='cn-nut m-pq'><i class='fa fa-user-check'></i> Phân công</button>" : "") + "</div></div>";
        }).join("") : "<div class='cn-rong'>Không có dự án khớp.</div>");
        ganHuongDan(than);
        than.querySelectorAll(".cn-hanloc button[data-han]").forEach(function (b) { b.onclick = function () { st.maHan = b.dataset.han; veDs(); }; });
        var bhl = than.querySelector(".cn-hanloat"); if (bhl) bhl.onclick = function () {   // 06/12: gia hạn hàng loạt mã đang lọc
            var ma = locDs().filter(function (x) { return x.Token; });
            if (!ma.length) return thongBao("Không có mã nào trong danh sách đang lọc.", true);
            moHan("DIEM", ma.map(function (x) { return x.Id; }), [], ma.length === 1 ? ma[0] : {}, "Thời hạn " + ma.length + " mã chung đang lọc");
        };
        than.querySelectorAll(".cn-the[data-ma]").forEach(function (o) {
            var d = st.ds.filter(function (x) { return x.Id === o.dataset.ma; })[0];
            o.querySelector(".m-xem").onclick = function () { xemDiem(d, d.Token); };
            var bq = o.querySelector(".mq-qr[data-tok]"); if (bq) bq.onclick = function () { xemDiem(d, d.Token); };   // 07/12
            o.querySelectorAll(".m-in").forEach(function (b) { b.onclick = function () { inDiem(b.dataset.kho, d, d.Token); }; });
            var bh = o.querySelector(".m-han"); if (bh) bh.onclick = function () { moHan("DIEM", d.Id, [], d, "Thời hạn mã chung — " + (d.MaDuAn || d.TenDuAn)); };   // 06/12
            var chonDa = function (tab) {
                var sel = st.el.querySelector(".da");
                if (!Array.prototype.some.call(sel.options, function (op) { return op.value === d.Id; })) { var op = document.createElement("option"); op.value = d.Id; op.textContent = d.MaDuAn + " — " + d.TenDuAn; sel.appendChild(op); }
                sel.value = d.Id; st.pqTatCa = false; moTab(tab);
            };
            o.querySelector(".m-mo").onclick = function () { chonDa("the"); };
            var bp = o.querySelector(".m-pq"); if (bp) bp.onclick = function () { chonDa("pq"); };
        });
        veMaQr(than);
        veChan();
    }
    // 07/12: vẽ hình QR cho nút có data-url (mã chung + thẻ riêng ở tab Thẻ QR) khi cuộn tới — nhiều người không vẽ hết một lúc
    function veQrUrl(than) {
        var ve = function (b) {
            if (b.dataset.ve) return; b.dataset.ve = "1";
            var nho = b.classList.contains("cn-qrnho");
            try {   // vẽ SVG cỡ lớn rồi thu nhỏ bằng viewBox + CSS (cỡ nhỏ Kendo báo «Insufficient size» với link dài; canvas bị méo)
                var co = nho ? 160 : 236; b.innerHTML = "";
                $(b).kendoQRCode({ value: b.dataset.url, errorCorrection: "M", size: co, padding: 0, renderAs: "svg", border: { width: 0 } });
                var sv = b.querySelector("svg"); if (sv) { sv.setAttribute("viewBox", "0 0 " + co + " " + co); sv.setAttribute("preserveAspectRatio", "xMidYMid meet"); }
            }
            catch (z) { b.innerHTML = nho ? "<i class='fa fa-qrcode'></i>" : "Không vẽ được mã"; }
        };
        var ds = than.querySelectorAll("[data-url].mq-qr,[data-url].cn-qrnho");
        if (!("IntersectionObserver" in window) || ds.length <= 80) { ds.forEach(ve); return; }   // ít thẻ: vẽ ngay (SVG nhỏ, nhanh)
        var io = new IntersectionObserver(function (es) { es.forEach(function (e) { if (e.isIntersecting) { io.unobserve(e.target); ve(e.target); } }); }, { root: null, rootMargin: "300px 0px" });
        ds.forEach(function (b) { io.observe(b); });
    }
    // 07/12: vẽ mã QR trong thẻ «Mã các dự án» khi thẻ cuộn tới (~200 dự án — không vẽ hết một lúc)
    function veMaQr(than) {
        var ve = function (b) {
            if (b.dataset.ve) return; b.dataset.ve = "1"; b.innerHTML = "";
            try {
                $(b).kendoQRCode({ value: location.origin + "/ChamCongNhanVien/Qr?d=" + b.dataset.tok, errorCorrection: "M", size: 118, padding: 0, renderAs: "svg", border: { width: 0 } });
                var d = st.ds.filter(function (x) { return x.Token === b.dataset.tok; })[0];
                var hom = new Date(); hom = hom.getFullYear() + "-" + ("0" + (hom.getMonth() + 1)).slice(-2) + "-" + ("0" + hom.getDate()).slice(-2);
                if (d && d.HetHan && String(d.HetHan).slice(0, 10) < hom)   /* hết hạn = qua hết ngày HetHan */ { b.classList.add("het"); b.title = "Mã đã hết hạn — bấm «Thời hạn» để gia hạn"; }
            } catch (z) { b.textContent = "Không vẽ được mã"; }
        };
        var ds = than.querySelectorAll(".mq-qr[data-tok]");
        if (!("IntersectionObserver" in window)) { ds.forEach(ve); return; }
        var io = new IntersectionObserver(function (es) { es.forEach(function (e) { if (e.isIntersecting) { io.unobserve(e.target); ve(e.target); } }); }, { root: null, rootMargin: "300px 0px" });
        ds.forEach(function (b) { io.observe(b); });
    }

    /* ---------- ĐIỂM DANH NHANH (mặc định có mặt, chạm người vắng / nghỉ) ---------- */
    var TT_TEN = { CM: "Có mặt", NN: "½ ngày", V: "Vắng", P: "Phép", M: "Muộn" }, TT_VONG = ["CM", "V", "P", "NN", "M"];   // 07/12: «Muộn» = có mặt đủ giờ ca + đánh dấu đi muộn
    function ddDoi(id) { var dd = st.dd; return dd.tt[id] !== dd.goc[id] || (dd.ot[id] || 0) !== (dd.gocOt[id] || 0); }
    function ddDem() { var dd = st.dd, dem = { CM: 0, NN: 0, V: 0, P: 0, M: 0, OT: 0, doi: 0 }; dd.ds.forEach(function (x) { dem[dd.tt[x.Id]]++; if (dd.ot[x.Id] > 0) dem.OT++; if (ddDoi(x.Id)) dem.doi++; }); return dem; }
    function ddTongHtml(dem) {
        return "<span>Có mặt " + dem.CM + "</span>" + (dem.M ? "<span style='color:var(--color-warning-text, #9a5a12)'>Muộn " + dem.M + "</span>" : "") + "<span>½ ngày " + dem.NN + "</span><span>Vắng " + dem.V + "</span><span>Phép " + dem.P + "</span>" +
            (dem.OT ? "<span>Tăng ca " + dem.OT + "</span>" : "") +
            (dem.doi ? "<span style='color:var(--color-danger-text,#c0392b)'>" + dem.doi + " chưa lưu</span>" : "<span>Đã lưu " + (st.dd.daLuu || 0) + "</span>");
    }
    function otChu(v) { return v > 0 ? "+" + v + "h" : "+OT"; }
    // 07/12: VUỐT trên dòng (điện thoại) — phải: đủ công, vuốt tiếp khi đã đủ công = tăng ca +2h → +4h → bỏ; trái: hiện 3 nút Vắng · Muộn · Phép
    function ganVuot(than) {
        var nen = st && st.el ? st.el : null;
        than.querySelectorAll(".cn-ng[data-ng]").forEach(function (r) {
            var x0 = null, y0 = 0, dx = 0;
            r.addEventListener("touchstart", function (e) { if (e.touches.length !== 1) return; x0 = e.touches[0].clientX; y0 = e.touches[0].clientY; dx = 0; }, { passive: true });
            r.addEventListener("touchmove", function (e) {
                if (x0 === null) return; dx = e.touches[0].clientX - x0;
                if (Math.abs(e.touches[0].clientY - y0) > Math.abs(dx)) { x0 = null; r.style.transform = ""; return; }
                r.style.transform = "translateX(" + Math.max(-60, Math.min(60, dx)) + "px)";
            }, { passive: true });
            r.addEventListener("touchend", function () {
                if (x0 === null) return; x0 = null; r.style.transform = "";
                if (!coQuyenCham()) return;
                var id = r.getAttribute("data-ng"), dd = st.dd;
                if (dx > 60) {
                    if (dd.tt[id] !== "CM") dd.tt[id] = "CM"; else dd.ot[id] = dd.ot[id] >= 4 ? 0 : dd.ot[id] >= 2 ? 4 : 2;
                    if (navigator.vibrate) navigator.vibrate(15); veDongDd(r, id);
                } else if (dx < -60) { r.classList.add("ly"); if (navigator.vibrate) navigator.vibrate(15); }
            });
        });
        void nen;
    }
    function coQuyenCham() { var da = duAn(); return !da || ((da.Quyen || 0) & 2) > 0; }
    function veDongDd(r, id) {
        var dd = st.dd, b = r.querySelector(".cn-tt"), o = r.querySelector(".cn-ot");
        r.classList.remove("ly");
        if (b) { b.className = "cn-tt " + dd.tt[id] + (dd.tt[id] !== dd.goc[id] ? " doi" : ""); b.textContent = TT_TEN[dd.tt[id]]; }
        if (o) { var coOt = dd.tt[id] === "CM" || dd.tt[id] === "M" || dd.tt[id] === "NN"; if (!coOt) dd.ot[id] = 0; o.className = "cn-ot" + (dd.ot[id] > 0 ? " co" : ""); o.textContent = otChu(dd.ot[id]); o.disabled = !coOt; }
        veTongDd();
    }
    function zl(so, lon) { return so && window.sbZaloSo && window.sbZaloSo.nut ? window.sbZaloSo.nut(so, lon) : ""; }   // 06/12: nút «Zalo» cá nhân cạnh người (SĐT chỉ trả cho tài khoản quản lý — site.js)
    // 10/12/2026: dữ liệu ĐÃ điểm danh của một người (từ dd-ds: TT/NguoiCham/LucCham = điểm danh đã lưu, TuCham = tự chấm QR, CcVao/CcRa = máy / QL chấm công)
    function ddDaCo(x) { return !!(x.TT || x.GioVao || x.TuCham != null || x.CcVao); }
    function ddDaHtml(x) {
        var p = [];
        if (x.TT) p.push("✓ Đã điểm danh: " + esc(TT_TEN[x.TT === "CM" && x.Muon ? "M" : x.TT] || x.TT) + (x.OT > 0 ? " +" + esc(x.OT) + "h" : "") +
            (x.NguoiCham ? " · " + esc(x.NguoiCham) : "") + (x.LucCham ? " " + esc(x.LucCham) : ""));
        if (x.GioVao) p.push((x.TT ? "" : "✓ ") + "Vào " + esc(x.GioVao) + (x.GioRa ? " – ra " + esc(x.GioRa) : " · chưa ra"));
        if (x.TuCham != null) p.push("Tự chấm / tự khai" + (x.TuCham === 1 ? " — đã duyệt" : x.TuCham === 0 ? " — chờ duyệt" : ""));
        if (x.CcVao || x.CcRa) p.push("Chấm " + (x.CcHienTruong ? "hiện trường" : "máy") + " " + esc(x.CcVao || "?") + "–" + esc(x.CcRa || "…"));
        if (!p.length) return "<small class='cn-dadd chua'>Chưa điểm danh</small>";
        return "<small class='cn-dadd" + (!x.TT && x.TuCham != null ? " qr" : "") + "' title='" + esc(p.join(" · ")) + "'>" + p.join(" · ") + "</small>";
    }
    /* 10/12/2026 (chủ dự án): BẢNG THÁNG người lao động × ngày trong tab Điểm danh (kiểu Bảng công NV công ty) — chỉ xem;
       nguồn: 'dd-ds' kèm Thang (SQL diemdanh_bangthang_10-12.sql). Bấm một ô → mở danh sách điểm danh ngày đó. */
    function ddChe() {
        cssBc(); ddCss();   // 10/12/2026: nạp CSS nút gạt cả ở «Danh sách ngày» (trước chỉ nạp khi mở Bảng tháng → hai nút dính chữ)
        return "<div class='cnbc dd-che-hang'><span class='bc-che' role='group' aria-label='Cách xem điểm danh'><button type='button' data-ddche='ds' class='" + (st.ddBang ? "" : "on") + "'><i class='fa fa-list-ul'></i> Danh sách ngày</button>" +
            "<button type='button' data-ddche='bang' class='" + (st.ddBang ? "on" : "") + "'><i class='fa fa-table'></i> Bảng tháng</button></span>" +
            // 10/12/2026: phóng to bảng điểm danh (site.js sbPhongTo) — chỉ khung chấm nhanh lấp vùng nội dung
            (window.sbPhongTo ? "<button type='button' class='cn-nut sb-phongto-nut' data-sb-phongto='^.cn' aria-pressed='false' title='Phóng to bảng lấp đầy vùng làm việc (Esc để thu nhỏ)'><i class='fas fa-expand-alt' aria-hidden='true'></i><span class='sb-phongto-chu'>Phóng to</span></button>" : "") + "</div>";
    }
    function ganDdChe(than) {
        than.querySelectorAll("[data-ddche]").forEach(function (b) { b.onclick = function () { st.ddBang = b.dataset.ddche === "bang"; if (st.ddBang) st.ddBt = null; var ch = st.el.querySelector(".cn-chan"); if (ch) ch.style.display = st.ddBang ? "none" : ""; veDs(); }; });
        /* 10/12/2026 (chủ dự án «đưa các tab Danh sách ngày, Bảng tháng lên đầu cột chứa nó»): màn nhúng có chỗ đặt (window.sbclDdCheCho) →
           chuyển hàng nút gạt lên đầu cột; nút Phóng to theo đó phóng cả cột (màn nhúng tự ẩn phần khác) */
        var che = than.querySelector(".dd-che-hang"), cho = typeof window.sbclDdCheCho === "function" ? window.sbclDdCheCho() : null;
        if (che && cho) {
            var pt = che.querySelector("[data-sb-phongto]"); if (pt) pt.setAttribute("data-sb-phongto", "fn:sbclVungPhongTo");
            cho.innerHTML = ""; cho.appendChild(che); if (window.sbclDdCheDongBo) window.sbclDdCheDongBo();
            if (window.sbPhongTo && sbPhongTo.dang()) { var on = pt && sbPhongTo.dang() === window.sbclVungPhongTo(pt); if (pt) { pt.classList.toggle("on", !!on); var ic = pt.querySelector("i"), cu = pt.querySelector(".sb-phongto-chu"); if (on && ic) ic.className = "fas fa-compress-alt"; if (on && cu) cu.textContent = "Thu nhỏ"; } }
        }
    }
    var DD_O = { CM: ["ok", "x", "Có mặt"], M: ["ok", "x", "Có mặt (đi muộn)"], NN: ["ok", "½", "½ ngày"], V: ["do", "V", "Vắng"], P: ["xanh", "P", "Phép"] };
    /* 10/12/2026 (chủ dự án «Bổ sung đi — cho phép chấm công / sửa ngay trong bảng»): thêm Công / chuẩn (T2–T6), Thiếu ra, ngày làm việc đã qua
       không có gì → V nhạt (tự tính, không ghi DB), ô chọn người + chấm hàng loạt một ngày, bấm ô → chấm / sửa tại chỗ (lệnh 'dd-luu' sẵn có:
       quyền, giới hạn 31 ngày, sổ đã chốt đều do máy chủ chặn). DaChot từ SQL diemdanh_bangthang_chot_10-12.sql. */
    var DD_CHAM = [["CM", "Có mặt", "ok"], ["M", "Muộn", "cam"], ["NN", "½ ngày", "ok"], ["V", "Vắng", "do"], ["P", "Phép", "xanh"]];
    // 10/12/2026: lớp «V nhạt» là .vnhat — KHÔNG dùng .vt (theme.css có quy tắc chung .vt{display:grid} làm ô dồn chồng)
    function ddCss() {
        if (!document.getElementById("sbCnDdGioCss")) {   // 10/12/2026: hộp sửa giờ vào / ra + giờ trong ô bảng tháng
            var g = document.createElement("style"); g.id = "sbCnDdGioCss";
            g.textContent = ".dd-giohop{position:fixed;z-index:1080;width:min(380px,calc(100vw - 26px));background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;box-shadow:0 12px 32px rgba(15,23,42,.18);padding:12px;display:flex;flex-direction:column;gap:8px;font-size:14px;color:var(--text-color,#4c5768)}" +
                ".dd-giohop .lu{display:grid;grid-template-columns:1fr 1fr;gap:8px}.dd-giohop label{display:flex;flex-direction:column;gap:3px;font-size:12.5px;margin:0;color:var(--font-color,#7a869c)}" +
                ".dd-giohop input{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font-size:14px;color:var(--text-color,#4c5768);background:var(--color-white,#fff)}" +
                ".dd-giohop .dg-tt{font-size:12.5px;color:var(--font-color,#7a869c)}.dd-giohop .ls{font-size:12px;max-height:140px;overflow:auto;color:var(--font-color,#7a869c)}.dd-giohop .ls:empty{display:none}" +
                ".dd-giohop .nut{display:flex;gap:8px;justify-content:flex-end}.dd-giohop .nut .btn{min-height:41px;min-width:max-content}" +
                ".cnbc td.o small.dd-g{display:block;font-size:9.5px;line-height:1.1;font-weight:400;color:var(--font-color,#7a869c);white-space:nowrap;margin-top:1px}.cnbc td.o small.dd-g.thieu{color:var(--color-warning-text,#d97706)}" +
                ".cnbc .dd-hiengio.on{color:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3)}" +
                /* 10/12/2026 (chủ dự án «dư thừa khoảng trống nhiều quá, hãy lấp đầy»): Điểm danh — nút gạt Danh sách ngày / Bảng tháng, nhóm, tổ, số tổng,
                   lọc đã / chưa dồn CHUNG HÀNG (hết chỗ mới xuống dòng) thay vì mỗi thứ một dòng; danh sách / bảng vẫn rộng hết khung */
                ".cn-than.dd-gon{display:flex;flex-wrap:wrap;align-content:flex-start;column-gap:10px}.cn-than.dd-gon>*{flex:1 1 100%;min-width:0}" +
                ".cn-than.dd-gon>:is(.dd-che-hang,.cn-khoi,.cn-to,.cn-tong,.cn-ddloc){flex:0 1 auto;width:auto;max-width:100%;margin-bottom:0;padding-bottom:6px;align-items:center}" +
                ".cn-than.dd-gon>.cn-to{position:static}" +
                ".cn-than.dd-gon>.dd-che-hang{display:flex;align-items:center;gap:6px}.cn-than.dd-gon>.dd-che-hang .sb-phongto-nut{min-height:41px;display:inline-flex;align-items:center;gap:6px}" +
                ".cn-1.cn-suagio{width:auto;min-width:44px;height:41px;padding:0 10px;border-radius:8px}" +
                "@media (max-width:767.98px){.dd-giohop{left:0!important;right:0;bottom:0;top:auto!important;width:100%;border-radius:12px 12px 0 0;padding-bottom:max(12px,env(safe-area-inset-bottom))}.dd-giohop .nut .btn{flex:1}}";
            document.head.appendChild(g);
        }
        if (document.getElementById("sbCnDdBtCss")) return;
        var c = document.createElement("style"); c.id = "sbCnDdBtCss";
        c.textContent = ".cnbc .o.vnhat{color:color-mix(in srgb,var(--danger-color,#c0392b) 55%,#fff);background:transparent;font-weight:600}" +
            ".cnbc .o.tr::before{content:'';position:absolute;left:3px;top:3px;width:0;height:0;border-left:6px solid var(--warning-color,#c77700);border-bottom:6px solid transparent}" +
            ".cnbc .ten input[type=checkbox]{width:18px;height:18px;flex:0 0 auto;margin:0;cursor:pointer}.cnbc tr.chon td.ten{background:var(--primary-color-soft,#eef3fb)}" +
            ".cnbc .bc-tong .xanh b{color:var(--color-success-text,#1f9d55)}" +
            ".cnbc .dd-hl{position:sticky;left:0;z-index:2;display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:8px 10px;margin-bottom:8px;border:1px solid var(--primary-color,#3166b3);border-radius:10px;background:var(--primary-color-soft,#eef3fb)}" +
            ".cnbc .dd-hl b{margin-right:auto}.cnbc .dd-hl select{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;background:var(--color-white,#fff)}" +
            ".cnbc .dd-tt{display:grid;grid-template-columns:repeat(5,1fr);gap:6px;margin-top:10px}.cnbc .dd-tt button,.cnbc .dd-hl .dd-hlb{min-height:41px;min-width:max-content;padding:0 8px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);font-weight:700;cursor:pointer}" +
            ".cnbc .dd-tt button.ok,.cnbc .dd-hl .ok{color:var(--color-success-text,#1f9d55)}.cnbc .dd-tt button.cam,.cnbc .dd-hl .cam{color:var(--color-warning-text,#c77700)}.cnbc .dd-tt button.do,.cnbc .dd-hl .do{color:var(--color-danger-text,#c0392b)}.cnbc .dd-tt button.xanh,.cnbc .dd-hl .xanh{color:var(--primary-color,#3166b3)}" +
            ".cnbc .dd-tt button.on{border-color:currentColor;box-shadow:inset 0 0 0 1px currentColor;background:color-mix(in srgb,currentColor 9%,var(--bg-card, #fff))}.cnbc .dd-tt button:disabled,.cnbc .dd-hl button:disabled{opacity:.5;cursor:wait}" +
            ".cnbc .bc-sua .dd-ot{display:flex;align-items:center;gap:8px;margin-top:10px}.cnbc .bc-sua .dd-ot input{width:90px;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px}" +
            ".cnbc .bc-sua .dd-info{font-size:12px;color:var(--font-color,#7a869c);margin-top:4px;line-height:1.45}.cnbc .bc-sua .dd-khoa{margin-top:8px;padding:8px 10px;border-radius:8px;background:var(--color-warning-bg,#fff8ec);color:var(--color-warning-text, #8a5a00);font-size:12.5px}" +
            "@media (max-width:767.98px){.cnbc .dd-tt{grid-template-columns:repeat(3,1fr)}.cnbc .dd-hl b{flex:1 1 100%}.cnbc .dd-hl select,.cnbc .dd-hl .dd-hlb{flex:1 1 0}" +
            ".cnbc .bc-sua{left:0!important;right:0;top:auto!important;bottom:0;width:100%;border-radius:14px 14px 0 0;padding:14px 14px calc(14px + env(safe-area-inset-bottom,0px))}}";
        document.head.appendChild(c);
    }
    function ddIso(t, n) { return t + "-" + ("0" + n).slice(-2); }
    // 10/12/2026 (chủ dự án «cho phép xoá / sửa / cập nhật luôn»): bỏ giới hạn 31 ngày — mọi ngày đã qua khi sổ tháng chưa chốt; khớp 'dd-luu'
    // (SQL diemdanh_xoa_sua_khonggioihan_10-12.sql; máy chủ vẫn chặn sổ chốt / duyệt cuối / ngày tương lai)
    function ddSuaDuoc(iso, hn, chot) { return !chot && iso <= hn; }
    function ddBang(than) {
        cssBc(); ddCss(); var ch = st.el.querySelector(".cn-chan"); if (ch) ch.style.display = "none";
        var da = st.el.querySelector(".da").value, ng0 = st.el.querySelector(".ngay").value || homNay();
        st.ddThang = st.ddThang || ng0.slice(0, 7);
        var b = st.ddBt;
        if (!b || b.k !== da + "|" + st.ddThang) {
            if (!b) than.innerHTML = ddChe() + "<div class='cn-rong'>Đang tải bảng tháng…</div>"; ganDdChe(than);
            var k = da + "|" + st.ddThang;
            api("dd-ds", { DuAnId: da, Thang: st.ddThang }).then(function (d) { if (!st) return; st.ddBt = { k: k, d: d }; if (st.tab === "dd" && st.ddBang) ddBang(than); },
                function (m) { than.innerHTML = ddChe() + "<div class='cn-rong'>" + esc(m) + "</div>"; ganDdChe(than); });
            return;
        }
        if (st.ddChonK !== k0()) { st.ddChon = {}; st.ddChonK = k0(); }
        function k0() { return da + "|" + st.ddThang; }
        var khung0 = than.querySelector(".bc-khung"), cuon = khung0 ? [khung0.scrollLeft, khung0.scrollTop] : null;
        var d = b.d, soNgay = d.SoNgay, y = +st.ddThang.slice(0, 4), mo = +st.ddThang.slice(5, 7), t0 = (new Date(y, mo - 1, 1).getDay() + 6) % 7, THU = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
        var hn = d.HomNay || homNay(), ngHn = hn.slice(0, 7) === st.ddThang ? +hn.slice(8) : hn.slice(0, 7) > st.ddThang ? 99 : 0, chot = !!d.DaChot;
        var chuan = 0; for (var i0 = 1; i0 <= soNgay; i0++) if ((t0 + i0 - 1) % 7 < 5) chuan++;
        var o = {}; (d.O || []).forEach(function (x) { (o[x.Id.toUpperCase()] = o[x.Id.toUpperCase()] || {})[x.N] = x; });
        // 10/12/2026 (chủ dự án): «V nhạt» chỉ tính ngày DỰ ÁN CÓ LÀM (có người có công / điểm danh / chấm) và từ NGÀY VÀO dự án (x.Vao — SQL diemdanh_bangthang_ngayvao_10-12.sql)
        var lam = {}; (d.O || []).forEach(function (x) { lam[x.N] = 1; });
        var k = oTim();
        var ds = (d.Ng || []).filter(function (x) { return khopTim(x, k); });
        var chon = st.ddChon, nChon = ds.filter(function (x) { return chon[x.Id]; }).length;
        var tg = { n: ds.length, cong: 0, gio: 0, muon: 0, v: 0, chua: 0, tr: 0 };
        var nhom = {}, thu = []; ds.forEach(function (x) { var t = x.TenTo || "Chưa phân tổ"; if (!nhom[t]) { nhom[t] = []; thu.push(t); } nhom[t].push(x); });
        var dau = "<tr><th class='ten'><label><input type='checkbox' class='dd-chtat' aria-label='Chọn tất cả người lao động'" + (ds.length && nChon === ds.length ? " checked" : "") + "> Người lao động</label></th>";
        for (var i = 1; i <= soNgay; i++) { var w = (t0 + i - 1) % 7; dau += "<th class='" + (w === 6 ? "bc-cn" : "") + "'" + (i === ngHn ? " style='box-shadow:inset 0 -3px 0 var(--primary-color,#3166b3)'" : "") + ">" + i + "<br><span style='font-weight:400'>" + THU[w] + "</span></th>"; }
        dau += "<th title='Công điểm danh / công chuẩn tháng (thứ 2 – thứ 6)'>Công /<br>chuẩn</th><th>Giờ</th><th>OT</th><th>Muộn</th><th title='Có giờ vào nhưng chưa có giờ ra (ngày đã qua)'>Thiếu<br>ra</th><th>Vắng</th><th>Phép</th><th title='Ngày có giờ công / tự chấm nhưng chưa điểm danh'>Chưa<br>đ.danh</th></tr>";
        var tb = thu.map(function (t) {
            var dsT = nhom[t], tatT = dsT.every(function (x) { return chon[x.Id]; });
            return "<tr class='nhom'><td class='ten'><label><input type='checkbox' class='dd-chto' data-to='" + esc(t) + "' aria-label='Chọn cả " + esc(t) + "'" + (tatT ? " checked" : "") + "> " + esc(t) + " · " + dsT.length + "</label></td><td colspan='" + (soNgay + 8) + "'></td></tr>" + dsT.map(function (x) {
                var on = o[x.Id.toUpperCase()] || {}, s = { cong: 0, gio: 0, ot: 0, muon: 0, v: 0, p: 0, chua: 0, tr: 0 };
                var r = "<tr" + (chon[x.Id] ? " class='chon'" : "") + "><td class='ten'><label><input type='checkbox' class='dd-ch' data-id='" + esc(x.Id) + "' aria-label='Chọn " + esc(x.HoTen) + "'" + (chon[x.Id] ? " checked" : "") + "> " + esc(x.HoTen) + "</label><small>" + esc(x.TenTo || "") + "</small></td>";
                for (var i = 1; i <= soNgay; i++) {
                    var c = on[i], w = (t0 + i - 1) % 7, lop = "", chu = "", tip = [], tt = null;
                    if (c) {
                        tt = c.TT === "CM" && c.Muon ? "M" : c.TT; var m = DD_O[tt];
                        if (m) { lop = m[0]; chu = m[1]; tip.push(m[2] + (c.NguoiCham ? " · " + c.NguoiCham : "") + (c.LucCham ? " " + c.LucCham.slice(11) : "")); }
                        else if (c.Gio > 0) { lop = "xam"; chu = String(Math.round(c.Gio * 10) / 10); tip.push("Chưa điểm danh · đã ghi " + c.Gio + " giờ công"); s.chua++; }
                        else if (c.TuCham === 0) { lop = "cam"; chu = "?"; tip.push("Tự chấm / tự khai — chờ duyệt"); s.chua++; }
                        else if (c.TuCham != null || c.Vao) { lop = "xam"; chu = "·"; tip.push(c.TuCham === 1 ? "Tự chấm — đã duyệt" : "Có lượt chấm vào/ra"); s.chua++; }
                        if (c.Gio > 0 && m) tip.push(c.Gio + " giờ công");
                        if (c.OT > 0) tip.push("Tăng ca +" + c.OT + "h");
                        if (c.Vao) tip.push("Vào " + c.Vao + (c.Ra ? " – ra " + c.Ra : " · chưa ra"));
                        if (c.Vao && !c.Ra && i < ngHn) { s.tr++; lop += " tr"; }
                        if (tt === "CM" || tt === "M") s.cong += 1; else if (tt === "NN") s.cong += 0.5;
                        if (tt === "M") s.muon++; if (tt === "V") s.v++; if (tt === "P") s.p++;
                        s.gio += c.Gio || 0; s.ot += c.OT || 0;
                    } else if (w < 5 && i < ngHn && lam[i] && (!x.Vao || ddIso(st.ddThang, i) >= x.Vao) && (!x.Ra || ddIso(st.ddThang, i) <= x.Ra)) { lop = "vnhat"; chu = "V"; tip.push("Dự án có làm ngày này nhưng người này không có công / điểm danh → tính vắng (tự tính, chưa ghi)"); s.v++; }
                    else if (x.Vao && ddIso(st.ddThang, i) < x.Vao && i <= ngHn) tip.push("Trước ngày vào dự án (" + ngayVN(x.Vao) + ")");
                    else if (x.Ra && ddIso(st.ddThang, i) > x.Ra && i <= ngHn) tip.push("Sau ngày ra dự án (" + ngayVN(x.Ra) + " — kết thúc phân công hoặc 7 ngày sau lần làm cuối)");   // 10/12 SQL diemdanh_bangthang_ngayra_10-12.sql
                    var iso = ddIso(st.ddThang, i), sua = ddSuaDuoc(iso, hn, chot);
                    if (i <= ngHn) tip.push(sua ? "Bấm để chấm / sửa / xoá" : "Sổ tháng đã chốt — chỉ xem");
                    r += "<td class='o" + (lop ? " " + lop : "") + (w >= 5 ? " cnn" : "") + (c && c.Muon ? " mu" : "") + (i > ngHn ? " k" : "") + "' data-n='" + i + "' data-id='" + esc(x.Id) + "' title='" + esc(i + "/" + mo + ": " + (tip.join(" · ") || (i > ngHn ? "Chưa tới ngày" : "Chưa điểm danh"))) + "'>" + esc(chu) + (ddHienGio() && c && c.Vao ? "<small class='dd-g" + (c.Ra ? "" : " thieu") + "'>" + esc(c.Vao) + "<br>" + esc(c.Ra || "–") + "</small>" : "") + "</td>";
                }
                tg.cong += s.cong; tg.gio += s.gio; tg.muon += s.muon; tg.v += s.v; tg.chua += s.chua; tg.tr += s.tr;
                return r + "<td class='so'>" + so(s.cong) + "/" + chuan + "</td><td class='so'>" + (s.gio ? so(Math.round(s.gio * 100) / 100) : "0") + "</td><td class='so'>" + (s.ot ? so(s.ot) : "") + "</td><td class='so" + (s.muon ? " cam" : "") + "'>" + (s.muon || "") + "</td>" +
                    "<td class='so" + (s.tr ? " cam" : "") + "'>" + (s.tr || "") + "</td><td class='so" + (s.v ? " do" : "") + "'>" + (s.v || "") + "</td><td class='so'>" + (s.p || "") + "</td><td class='so" + (s.chua ? " cam" : "") + "'>" + (s.chua || "") + "</td></tr>";
            }).join("");
        }).join("");
        // ngày chấm được trong tháng (mặc định hôm nay nếu trong tháng, không thì ngày gần nhất)
        var ngaySua = []; for (var j = Math.min(soNgay, ngHn); j >= 1; j--) if (ddSuaDuoc(ddIso(st.ddThang, j), hn, chot)) ngaySua.push(j);
        if (st.ddHlNgay && ngaySua.indexOf(st.ddHlNgay) < 0) st.ddHlNgay = null;
        var hlNgay = st.ddHlNgay || ngaySua[0];
        var hl = nChon ? "<div class='dd-hl' role='group' aria-label='Chấm hàng loạt'><b>Đã chọn " + nChon + " người</b>" +
            (ngaySua.length ? "<select class='dd-hlngay' aria-label='Ngày chấm'>" + ngaySua.map(function (j) { var w = (t0 + j - 1) % 7; return "<option value='" + j + "'" + (j === hlNgay ? " selected" : "") + ">" + THU[w] + " " + ("0" + j).slice(-2) + "/" + ("0" + mo).slice(-2) + (ddIso(st.ddThang, j) === hn ? " (hôm nay)" : "") + "</option>"; }).join("") + "</select>" +
                DD_CHAM.map(function (z) { return "<button type='button' class='dd-hlb " + z[2] + "' data-tt='" + z[0] + "'>" + z[1] + "</button>"; }).join("") +
                "<button type='button' class='dd-hlb do' data-tt='X' title='Xoá điểm danh ngày đã chọn của người đã tick (giờ công ngày đó về 0, giữ sản lượng)'><i class='fa fa-trash-alt' aria-hidden='true'></i> Xoá</button>"
                : "<span>Sổ tháng đã chốt — không chấm được.</span>") +
            "<button type='button' class='cn-nut dd-hlbo'><i class='fa fa-times'></i> Bỏ chọn</button></div>" : "";
        var tb1 = tg.n ? Math.round(tg.cong / tg.n * 10) / 10 : 0;
        than.innerHTML = ddChe() + "<div class='cnbc'><div class='bc-dau'><b><i class='fa fa-table' style='color:var(--primary-color)' aria-hidden='true'></i> Điểm danh tháng " + esc(st.ddThang.slice(5) + "/" + st.ddThang.slice(0, 4)) + "</b>" +
            "<input type='month' class='dd-thang' value='" + esc(st.ddThang) + "' max='" + homNay().slice(0, 7) + "' aria-label='Tháng'>" +
            "<button type='button' class='cn-nut dd-hiengio" + (ddHienGio() ? " on" : "") + "' aria-pressed='" + ddHienGio() + "' title='Hiện / ẩn giờ vào – ra dưới mỗi ô'><i class='fa fa-user-clock'></i> Giờ vào / ra</button>" +
            "<button type='button' class='cn-nut dd-tai' title='Tải lại'><i class='fas fa-sync-alt'></i> Tải lại</button></div>" +
            "<div class='bc-tong'><div><b>" + tg.n + "</b><span>Người lao động</span></div><div><b>" + so(tb1) + "</b><span>Công TB / người · chuẩn " + chuan + "</span></div><div><b>" + so(Math.round(tg.gio * 10) / 10) + "</b><span>Tổng giờ công</span></div>" +
            "<div class='cam'><b>" + tg.muon + "</b><span>Lần đi muộn</span></div><div class='cam'><b>" + tg.tr + "</b><span>Ngày thiếu giờ ra</span></div><div class='do'><b>" + tg.v + "</b><span>Ngày vắng</span></div>" +
            "<div class='" + (chot ? "xanh" : "cam") + "'><b>" + (chot ? tg.n : tg.n) + "</b><span>" + (chot ? "Đã chốt (sổ tháng)" : "Chưa chốt") + "</span></div><div class='cam'><b>" + tg.chua + "</b><span>Ngày có công chưa điểm danh</span></div></div>" +
            hl + "<div class='bc-khung'><table><thead>" + dau + "</thead><tbody>" + (tb || "<tr><td class='ten' colspan='" + (soNgay + 9) + "' style='padding:40px;text-align:center'>Không có dữ liệu.</td></tr>") + "</tbody></table></div>" +
            "<div class='bc-chu'><span><i class='o ok'>x</i> Có mặt</span><span><i class='o ok'>½</i> Nửa ngày</span><span><i class='o do'>V</i> Vắng</span><span><i class='o vnhat'>V</i> nhạt = dự án có làm, người này không có công (tự tính, từ ngày vào đến ngày ra dự án)</span><span><i class='o xanh'>P</i> Phép</span><span>gạch cam dưới = đi muộn · góc cam = thiếu giờ ra</span>" +
            "<span><i class='o xam'>8</i> có giờ công, chưa điểm danh</span><span><i class='o cam'>?</i> tự chấm chờ duyệt</span><span>" + (chot ? "Sổ tháng đã chốt — chỉ xem." : "Bấm một ô để chấm / sửa / xoá; tick người rồi chọn ngày để chấm hàng loạt.") + "</span></div></div>";
        ganDdChe(than);
        var khung = than.querySelector(".bc-khung"); if (cuon && khung) { khung.scrollLeft = cuon[0]; khung.scrollTop = cuon[1]; }
        var it = than.querySelector(".dd-thang"); it.onchange = function () { if (it.value) { st.ddThang = it.value; ddBang(than); } };
        than.querySelector(".dd-tai").onclick = function () { st.ddBt = null; ddBang(than); };
        than.querySelector(".dd-hiengio").onclick = function () { try { localStorage.setItem("sbDdGio", ddHienGio() ? "0" : "1"); } catch (e) { } ddBang(than); };
        // chọn người
        function ve() { ddBang(than); }
        than.querySelectorAll(".dd-ch").forEach(function (c) { c.onchange = function () { if (c.checked) chon[c.dataset.id] = 1; else delete chon[c.dataset.id]; ve(); }; });
        var cTat = than.querySelector(".dd-chtat"); if (cTat) cTat.onchange = function () { ds.forEach(function (x) { if (cTat.checked) chon[x.Id] = 1; else delete chon[x.Id]; }); ve(); };
        than.querySelectorAll(".dd-chto").forEach(function (c) { c.onchange = function () { (nhom[c.dataset.to] || []).forEach(function (x) { if (c.checked) chon[x.Id] = 1; else delete chon[x.Id]; }); ve(); }; });
        var hlS = than.querySelector(".dd-hlngay"); if (hlS) hlS.onchange = function () { st.ddHlNgay = +hlS.value; };
        var hlBo = than.querySelector(".dd-hlbo"); if (hlBo) hlBo.onclick = function () { st.ddChon = {}; ve(); };
        than.querySelectorAll(".dd-hlb").forEach(function (bt) { bt.onclick = function () {
            var n = +(hlS ? hlS.value : hlNgay), ids = ds.filter(function (x) { return chon[x.Id]; }), z = DD_CHAM.filter(function (q) { return q[0] === bt.dataset.tt; })[0], xoa = bt.dataset.tt === "X";
            var ngChu = ("0" + n).slice(-2) + "/" + ("0" + mo).slice(-2);
            hoi(xoa ? "Xoá điểm danh ngày " + ngChu + " của " + ids.length + " người đã chọn? Giờ công ngày đó về 0 (giữ sản lượng đã khai); trạng thái cũ được lưu vào nhật ký." :
                "Chấm «" + z[1] + "» ngày " + ngChu + " cho " + ids.length + " người đã chọn? (ghi đè điểm danh cũ của ngày đó, giữ giờ tăng ca đã có)", xoa ? "Xoá" : "Chấm").then(function (co) {
                if (!co || !st) return;
                than.querySelectorAll(".dd-hlb").forEach(function (q) { q.disabled = true; });
                ddGhi(ddIso(st.ddThang, n), ids.map(function (x) { var c = (o[x.Id.toUpperCase()] || {})[n]; return { Id: x.Id, TT: bt.dataset.tt, OT: c && c.OT > 0 ? c.OT : 0 }; }), than, function () { st.ddChon = {}; });
            });
        }; });
        // bấm ô → chấm / sửa tại chỗ
        than.querySelectorAll(".o[data-n]:not(.k)").forEach(function (td) { td.style.cursor = "pointer"; td.onclick = function () { ddSuaO(than, td, d, o, chot, hn, y, mo, t0, THU); }; });
    }
    function ddGhi(iso, dsGhi, than, xong) {
        var g = st.gps, ca = st.el.querySelector(".ca");
        api("dd-luu", { DuAnId: st.el.querySelector(".da").value, Ngay: iso, CaId: (ca && ca.value) || null, Ds: dsGhi, Lat: g ? g.latitude : null, Lon: g ? g.longitude : null, DoChinhXac: g ? Math.round(g.accuracy) : null })
            .then(function (r) {
                if (window.SBHieuUng) SBHieuUng.rung("ok");
                thongBao(r && r.Xoa && r.Xoa === r.SoNguoi ? "Đã xoá điểm danh " + ngayVN(iso) + ": " + r.Xoa + " người." : "Đã lưu điểm danh " + ngayVN(iso) + ": " + (r && r.SoNguoi != null ? r.SoNguoi : dsGhi.length) + " người" + (r && r.Xoa ? " (xoá " + r.Xoa + ")" : "") + ".");
                if (xong) xong(); if (!st) return;
                if (st.ddBt) st.ddBt.k = null;   // giữ bảng đang xem trong lúc tải lại (không nháy «Đang tải»)
                ddBang(than);
                if (st.el.querySelector(".ngay").value === iso && st.dd) st.dd = null;   // danh sách ngày đó tải lại khi quay về
            }, function (m) { thongBao(m, true); if (st) ddBang(than); });
    }
    function ddSuaO(than, td, d, o, chot, hn, y, mo, t0, THU) {
        var cu = than.querySelector(".bc-sua"); if (cu) cu.remove();
        var n = +td.dataset.n, id = td.dataset.id, x = (d.Ng || []).filter(function (z) { return z.Id === id; })[0] || {}, c = (o[String(id).toUpperCase()] || {})[n] || null;
        var da0q = duAn(), coQ = !!((((da0q ? da0q.Quyen : (_duan && _duan.Quyen))) || 0) & 2),   /* cùng cách khoaTheoQuyen */ iso = ddIso(st.ddThang, n), sua = coQ && ddSuaDuoc(iso, hn, chot), w = (t0 + n - 1) % 7, ttCu = c ? (c.TT === "CM" && c.Muon ? "M" : c.TT) : null;
        var r = td.getBoundingClientRect(), p = document.createElement("div"); p.className = "bc-sua"; p.setAttribute("role", "dialog"); p.setAttribute("aria-label", "Chấm công " + (x.HoTen || ""));
        p.style.left = Math.max(13, Math.min(window.innerWidth - 353, r.left - 150)) + "px"; p.style.top = Math.max(13, Math.min(window.innerHeight - 300, r.bottom + 6)) + "px";
        p.innerHTML = "<div style='display:flex;align-items:center;gap:8px'><b style='flex:1'>" + esc(x.HoTen || "") + " · " + THU[w] + " " + ("0" + n).slice(-2) + "/" + ("0" + mo).slice(-2) + "</b><button type='button' class='cn-nut bc-x' aria-label='Đóng' style='width:41px;min-width:41px;padding:0'>&times;</button></div>" +
            "<div class='dd-info'>" + esc(td.title.replace(/^[^:]*:\s*/, "").replace(/ · Bấm để chấm \/ sửa$/, "")) + "</div>" +
            (sua ? "<div class='dd-tt' role='group' aria-label='Trạng thái'>" + DD_CHAM.map(function (z) { return "<button type='button' class='" + z[2] + (ttCu === z[0] ? " on" : "") + "' data-tt='" + z[0] + "'>" + z[1] + "</button>"; }).join("") + "</div>" +
                "<label class='dd-ot'>Tăng ca (giờ) <input type='number' min='0' max='8' step='0.25' inputmode='decimal' value='" + (c && c.OT > 0 ? c.OT : "") + "' placeholder='0'></label>" +
                "<div class='dd-info'>Chọn trạng thái là lưu ngay (giờ tăng ca lấy theo ô trên).</div>"
                : "<div class='dd-khoa'><i class='fa fa-lock'></i> " + (!coQ ? "Bạn chỉ có quyền xem điểm danh dự án này." : "Sổ chấm công dự án tháng này đã chốt (đã chi) — mở khoá sổ trước nếu cần sửa.") + "</div>") +
            // 10/12/2026 (chủ dự án «xoá / sửa / cập nhật luôn»): Xoá điểm danh ô này + sửa giờ công / việc / khối lượng (sb-cc-suanhanh.js, có lịch sử)
            "<div class='hang2'>" + (sua && c && (c.TT || c.Gio > 0) ? "<button type='button' class='cn-nut dd-xoa' style='color:var(--color-danger-text,#c0392b)'><i class='fa fa-trash-alt'></i> Xoá</button>" : "") +
            (sua && window.sbCcSuaNhanh ? "<button type='button' class='cn-nut dd-suacong'><i class='fa fa-pen'></i> Sửa giờ công</button>" : "") +
            (sua && c && (c.Vao || c.TT === "CM" || c.TT === "NN") ? "<button type='button' class='cn-nut dd-suagio'><i class='fa fa-user-clock'></i> Giờ vào / ra</button>" : "") +
            "<button type='button' class='cn-nut dd-mongay'><i class='fa fa-list-ul'></i> Mở danh sách ngày này</button></div>";
        than.querySelector(".cnbc").appendChild(p);
        var dong = function () { p.remove(); document.removeEventListener("keydown", phim, true); document.removeEventListener("mousedown", ngoai, true); };
        var phim = function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } };
        var ngoai = function (e) { if (!p.contains(e.target) && e.target !== td) dong(); };
        document.addEventListener("keydown", phim, true); setTimeout(function () { document.addEventListener("mousedown", ngoai, true); }, 0);
        p.querySelector(".bc-x").onclick = dong;
        p.querySelectorAll(".dd-tt button").forEach(function (bt) { bt.onclick = function () {
            var ot = parseFloat(String((p.querySelector(".dd-ot input") || {}).value || "0").replace(",", ".")) || 0;
            if (ot < 0 || ot > 8) { thongBao("Tăng ca 0–8 giờ.", true); return; }
            if ((bt.dataset.tt === "V" || bt.dataset.tt === "P") && ot) ot = 0;
            p.querySelectorAll(".dd-tt button").forEach(function (q) { q.disabled = true; });
            ddGhi(iso, [{ Id: id, TT: bt.dataset.tt, OT: ot }], than, dong);
        }; });
        var bXoa = p.querySelector(".dd-xoa");
        if (bXoa) bXoa.onclick = function () {
            hoi("Xoá điểm danh " + (x.HoTen || "") + " ngày " + ngayVN(iso) + "? Giờ công ngày đó về 0 (giữ sản lượng đã khai); trạng thái cũ được lưu vào nhật ký.", "Xoá").then(function (co) {
                if (!co || !st) return; bXoa.disabled = true; ddGhi(iso, [{ Id: id, TT: "X", OT: 0 }], than, dong);
            });
        };
        var bSc = p.querySelector(".dd-suacong");
        if (bSc) bSc.onclick = function () {
            dong();
            window.sbCcSuaNhanh({ duAnId: st.el.querySelector(".da").value, ngay: iso, nhanSuId: id, hoTen: x.HoTen, neo: td,
                xong: function () { if (st && st.ddBt) { st.ddBt.k = null; if (st.tab === "dd" && st.ddBang) ddBang(than); } } });
        };
        var bSg = p.querySelector(".dd-suagio");   // 10/12/2026: sửa giờ vào / ra ngay từ ô
        if (bSg) bSg.onclick = function () {
            dong();
            ddSuaGio({ id: id, hoTen: x.HoTen, iso: iso, neo: td, xong: function () { if (st && st.ddBt) { st.ddBt.k = null; if (st.tab === "dd" && st.ddBang) ddBang(than); } } });
        };
        p.querySelector(".dd-mongay").onclick = function () {
            dong(); var nIn = st.el.querySelector(".ngay"); st.ddBang = false; var c2 = st.el.querySelector(".cn-chan"); if (c2) c2.style.display = "";
            var dN = new Date(y, mo - 1, n), jq = window.jQuery, kTu = jq && jq("#sbclTuNgay").data("kendoDatePicker"), kDen = jq && jq("#sbclDenNgay").data("kendoDatePicker");
            var eTu = document.getElementById("sbclTuNgay"), eDen = document.getElementById("sbclDenNgay");
            // màn Chấm công sản lượng: thanh Kỳ dùng chung lái ngày điểm danh → đặt kỳ = đúng ngày đó (Kendo hoặc ô ngày tiếng Việt sb-ngay-vi)
            if (kTu && kDen) { kTu.value(dN); kDen.value(dN); kDen.trigger("change"); return; }
            if (eTu && eDen) { eTu.value = iso; eDen.value = iso; eDen.dispatchEvent(new Event("change", { bubbles: true })); return; }
            nIn.value = iso; var kd = jq && jq(nIn).data("kendoDatePicker"); if (kd) kd.value(dN);
            nIn.dispatchEvent(new Event("change"));
        };
        var b1 = p.querySelector(".dd-tt button.on") || p.querySelector(".dd-tt button") || p.querySelector(".bc-x"); if (b1) b1.focus();
    }
    /* 10/12/2026 (chủ dự án «cho người quản lý chấm công sửa / cập nhật lại giờ vào, giờ ra và hiển thị trong bảng luôn»):
       hộp sửa giờ dùng chung cho Danh sách ngày + Bảng tháng — lệnh SẴN CÓ dact-gio / dact-suagio (sp_CL_DUAN_CuaToi: quyền chấm công dự án,
       lý do bắt buộc, lịch sử CL_CHAMCONG_GIO_LS, người chỉ được điểm danh cũng sửa được); chỉ đổi giờ vào / ra, giờ công sửa ở «Sửa giờ công». */
    function ddHienGio() { try { return localStorage.getItem("sbDdGio") !== "0"; } catch (e) { return true; } }   // mặc định HIỆN giờ trong bảng tháng
    function ddSuaGio(o) {
        ddCss();
        var cu = document.querySelector(".dd-giohop"); if (cu) cu.remove();
        var p = document.createElement("div"); p.className = "dd-giohop"; p.setAttribute("role", "dialog"); p.setAttribute("aria-label", "Sửa giờ vào / ra " + (o.hoTen || ""));
        p.innerHTML = "<div style='display:flex;align-items:center;gap:8px'><b style='flex:1'>Giờ vào / ra · " + esc(o.hoTen || "") + " · " + esc(ngayVN(o.iso)) + "</b>" +
            "<button type='button' class='btn btn-light border dg-x' aria-label='Đóng' style='width:41px;min-width:41px;height:41px;padding:0'>&times;</button></div>" +
            "<div class='dg-tt'>Đang tải giờ đã chấm…</div>" +
            "<div class='lu'><label>Giờ vào *<input type='time' data-no-vi class='dg-v'></label><label>Giờ ra<input type='time' data-no-vi class='dg-r'></label></div>" +
            "<label>Lý do sửa *<input class='dg-ly' maxlength='300' placeholder='Vd: quên chấm ra, tổ trưởng xác nhận 17:00'></label>" +
            "<div class='nut'><button type='button' class='btn btn-light border dg-huy'>Huỷ</button><button type='button' class='btn btn-primary dg-luu' disabled><i class='fa fa-save mr-1' aria-hidden='true'></i>Lưu giờ</button></div>" +
            "<div class='ls'></div>";
        document.body.appendChild(p);
        var r = o.neo && o.neo.getBoundingClientRect ? o.neo.getBoundingClientRect() : { left: window.innerWidth / 2, bottom: 120 };
        p.style.left = Math.max(13, Math.min(window.innerWidth - p.offsetWidth - 13, r.left - 150)) + "px";
        p.style.top = Math.max(13, Math.min(window.innerHeight - p.offsetHeight - 13, r.bottom + 6)) + "px";
        var q = function (k) { return p.querySelector(k); };
        var dong = function () { p.remove(); document.removeEventListener("keydown", phim, true); document.removeEventListener("mousedown", ngoai, true); };
        var phim = function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } else if (e.key === "Enter" && p.contains(e.target) && e.target.tagName === "INPUT") { e.preventDefault(); q(".dg-luu").click(); } };
        var ngoai = function (e) { if (!p.contains(e.target) && !(o.neo && o.neo.contains && o.neo.contains(e.target))) dong(); };
        document.addEventListener("keydown", phim, true); setTimeout(function () { document.addEventListener("mousedown", ngoai, true); }, 0);
        q(".dg-x").onclick = dong; q(".dg-huy").onclick = dong;
        var da = st.el.querySelector(".da").value;
        api("dact-gio", { DuAnId: da, NhanSuId: o.id, Ngay: o.iso }).then(function (d) {
            if (!p.isConnected) return; d = d || {};
            q(".dg-v").value = d.GioVao || ""; q(".dg-r").value = d.GioRa || "";
            q(".dg-tt").textContent = "Đang ghi nhận: vào " + (d.GioVao || "—") + " · ra " + (d.GioRa || "chưa có") + ". Chỉ đổi giờ vào / ra (lưu lịch sử); giờ công sửa ở «Sửa giờ công».";
            q(".dg-luu").disabled = false;
            var ls = (d.LichSu || []).filter(function (x) { return x.Ngay === o.iso; });
            q(".ls").innerHTML = ls.length ? "<b>Lịch sử sửa giờ ngày này</b><br>" + ls.map(function (x) {
                return esc(x.VaoCu || "—") + "–" + esc(x.RaCu || "—") + " → <b>" + esc(x.VaoMoi || "—") + "–" + esc(x.RaMoi || "—") + "</b> · " + esc(x.Nguoi || "") + " " + esc((x.ThoiGian || "").slice(11, 16)) + (x.LyDo ? " — " + esc(x.LyDo) : "");
            }).join("<br>") : "";
            q(d.GioVao ? ".dg-r" : ".dg-v").focus();
        }, function (m) { if (p.isConnected) q(".dg-tt").textContent = m; });
        q(".dg-luu").onclick = function () {
            if (!q(".dg-v").value) { thongBao("Nhập giờ vào.", true); q(".dg-v").focus(); return; }
            if (q(".dg-r").value && q(".dg-r").value <= q(".dg-v").value) { thongBao("Giờ ra phải sau giờ vào.", true); q(".dg-r").focus(); return; }
            if (!q(".dg-ly").value.trim()) { thongBao("Nhập lý do sửa giờ.", true); q(".dg-ly").focus(); return; }
            var b = this; b.disabled = true;
            api("dact-suagio", { DuAnId: da, NhanSuId: o.id, Ngay: o.iso, GioVao: q(".dg-v").value, GioRa: q(".dg-r").value, LyDo: q(".dg-ly").value.trim() }).then(function (d) {
                thongBao("Đã sửa giờ " + ((d && d.GioVao) || q(".dg-v").value) + ((d && d.GioRa) ? " – " + d.GioRa : "") + " cho " + (o.hoTen || "") + " ngày " + ngayVN(o.iso) + ".");
                dong(); if (o.xong) o.xong();
            }, function (m) { b.disabled = false; thongBao(m, true); });
        };
    }
    function veDiemDanh(than) {
        var dd = st.dd; if (!dd) return;
        if (st.ddBang) { ddBang(than); return; }
        var tos = {}; dd.ds.forEach(function (x) { var k = x.ToId || "-"; tos[k] = tos[k] || { ten: x.TenTo || "Chưa phân tổ", n: 0 }; tos[k].n++; });
        var ds = locDs(), dem = ddDem();
        var nDa = ds.filter(ddDaCo).length, nChua = ds.length - nDa;   // 10/12: đếm trên nhóm / tổ đang xem, trước lọc Đã / Chưa
        if (st.ddLoc === "da") ds = ds.filter(ddDaCo); else if (st.ddLoc === "chua") ds = ds.filter(function (x) { return !ddDaCo(x); });
        var locBar = "<div class='cn-ddloc' role='group' aria-label='Lọc theo đã / chưa điểm danh'>" +
            [["", "Tất cả (" + (nDa + nChua) + ")"], ["da", "✓ Đã điểm danh (" + nDa + ")"], ["chua", "Chưa điểm danh (" + nChua + ")"]].map(function (o) {
                return "<button type='button' data-ddloc='" + o[0] + "' class='" + ((st.ddLoc || "") === o[0] ? "on" : "") + "'>" + o[1] + "</button>"; }).join("") + "</div>";
        var h = huongDan("dd") + ddChe() + khoiBar() + "<div class='cn-to'><button type='button' data-to='' class='" + (st.to ? "" : "on") + "'>Tất cả (" + dd.ds.length + ")</button>" +
            Object.keys(tos).map(function (k) { return "<button type='button' data-to='" + esc(k) + "' class='" + (st.to === k ? "on" : "") + "'>" + esc(tos[k].ten) + " (" + tos[k].n + ")</button>"; }).join("") + "</div>" +
            "<div class='cn-tong'>" + ddTongHtml(dem) + "</div>" + locBar +
            (dd.soCho ? "<button type='button' class='cn-bao cn-dxbao cn-dxcho' style='width:100%;text-align:left;cursor:pointer;border:0;min-height:44px'><i class='fa fa-file-signature'></i><span style='flex:1 1 160px'>" + dd.soCho + " đề xuất tăng ca / nghỉ / chuyển tổ chờ duyệt — mở Duyệt</span></button>" : "") +
            ("ontouchstart" in window ? "<div class='cn-goivuot'>Vuốt phải: đủ công (vuốt tiếp: tăng ca +2h → +4h) · vuốt trái: Vắng · Muộn · Phép</div>" : "");
        // 16/12: không chặn, chỉ cảnh báo — người đã tự chấm nhưng hồ sơ chưa duyệt + số người có cảnh báo ngày này
        var nCb = dd.ds.filter(function (x) { return canhBao(x).length || (x.ViTri && x.ViTri.Xa); }).length;
        if ((dd.choHs || []).length) h += "<div class='cn-the cn-ddcho'><div class='dau2'><b style='white-space:normal'>" + dd.choHs.length + " người đã chấm công nhưng chưa duyệt hồ sơ</b><button type='button' class='cn-nut cn-modyt'>Mở Duyệt</button></div>" +
            dd.choHs.map(function (x) { return "<div style='margin-top:6px'><span class='cn-gio'><b>" + esc(x.HoTen) + "</b><span>Vào " + esc(x.GioVao || "—") + " · Ra " + esc(x.GioRa || "chưa chấm") + "</span></span><div class='cn-cbs'>" + nhanCb(canhBao(x).concat(x.TrangThai === 3 ? ["Đã trả lại sửa"] : [])) + viTriNut(x.ViTri, x.HoTen) + "</div></div>"; }).join("") + "</div>";
        if (nCb) h += "<div class='cn-goivuot' style='display:block'><i class='fa fa-exclamation-triangle' aria-hidden='true'></i> " + nCb + " người có cảnh báo chấm công ngày này (ghi ngay dưới tên) — vẫn điểm danh bình thường.</div>";
        if (!ds.length) h += "<div class='cn-rong'>" + (dd.ds.length ? "Không có người khớp." : "Dự án chưa có nhân lực thời vụ (Nhân sự dự án / Nhân lực dự án).") + "</div>";
        h += ds.map(function (x) {
            var c = !!st.chon[x.Id], tt = dd.tt[x.Id];
            var ot = dd.ot[x.Id] || 0, coOt = tt === "CM" || tt === "M" || tt === "NN";
            return "<label class='cn-ng gon vuot" + (c ? " chon" : "") + "' data-ng='" + esc(x.Id) + "'><input type='checkbox' data-id='" + esc(x.Id) + "'" + (c ? " checked" : "") + ">" +
                "<div class='t'><b>" + esc(x.HoTen) + "</b><small>" + esc(x.TenTo || x.VaiTro || "Thời vụ") +
                "</small>" + ddDaHtml(x) + (dd.dx && dd.dx[x.Id] ? "<small class='cn-dxchip' title='Đề xuất của người lao động đã được duyệt — đã điền sẵn, bấm Lưu để ghi'><i class='fa fa-file-signature' aria-hidden='true'></i><span>Đã duyệt: " + esc(dd.dx[x.Id]) + "</span></small>" : "") + doiChieu(x, true) + (x.CanhBao || x.ViTri && x.ViTri.Xa ? "<span class='cn-cbs'>" + nhanCb(canhBao(x)) + (x.ViTri && x.ViTri.Xa ? viTriNut(x.ViTri, x.HoTen) : "") + "</span>" : "") + "</div>" + zl(x.SDT, 1) +
                // 10/12/2026 (chủ dự án bỏ mục 6): chấm hộ VÀO / RA theo giờ thực ngay trên dòng (thay tab «Vào / ra»)
                (function () { var tiep = !x.GioVao ? "vao" : !x.GioRa ? "ra" : "xong"; return "<button type='button' class='cn-1 cn-vr " + tiep + "' data-id='" + esc(x.Id) + "' title='" + (tiep === "vao" ? "Chấm hộ VÀO ca (giờ hiện tại)" : tiep === "ra" ? "Chấm hộ RA ca (giờ hiện tại)" : "Đã vào " + esc(x.GioVao) + " – ra " + esc(x.GioRa) + " · bấm để cập nhật giờ RA") + "' aria-label='Chấm " + (tiep === "vao" ? "vào" : "ra") + " cho " + esc(x.HoTen) + "'>" + (tiep === "vao" ? "Vào" : tiep === "ra" ? "Ra" : "✓") + "</button>"; })() +
                // 10/12/2026 (chủ dự án): sửa / cập nhật lại GIỜ VÀO – RA đã chấm (ddSuaGio — lý do bắt buộc, có lịch sử)
                ((x.GioVao || x.CcVao || x.TT === "CM" || x.TT === "NN") ? "<button type='button' class='cn-1 cn-suagio' data-id='" + esc(x.Id) + "' title='Sửa / cập nhật giờ vào – ra" + (x.GioVao ? " (đang: " + esc(x.GioVao) + (x.GioRa ? "–" + esc(x.GioRa) : ", chưa ra") + ")" : "") + "' aria-label='Sửa giờ vào ra của " + esc(x.HoTen) + "'><i class='fa fa-user-clock' aria-hidden='true'></i></button>" : "") +
                // 10/12/2026 (chủ dự án «xoá / sửa / cập nhật luôn»): xoá điểm danh đã lưu của người này ngày đang xem
                (x.TT ? "<button type='button' class='cn-nut cn-ddxoa' data-id='" + esc(x.Id) + "' title='Xoá điểm danh đã lưu (giờ công ngày này về 0, giữ sản lượng)' aria-label='Xoá điểm danh của " + esc(x.HoTen) + "' style='width:41px;min-width:41px;height:41px;padding:0;color:var(--color-danger-text,#c0392b)'><i class='fa fa-trash-alt'></i></button>" : "") +
                "<button type='button' class='cn-tt " + tt + (tt !== dd.goc[x.Id] ? " doi" : "") + "' data-id='" + esc(x.Id) + "' aria-label='Đổi trạng thái " + esc(x.HoTen) + "'>" + TT_TEN[tt] + "</button>" +
                "<button type='button' class='cn-ot" + (ot > 0 ? " co" : "") + "' data-id='" + esc(x.Id) + "'" + (coOt ? "" : " disabled") + " title='Tăng ca: chạm để đổi +2h → +4h → bỏ' aria-label='Tăng ca " + esc(x.HoTen) + "'>" + otChu(ot) + "</button>" +
                "<span class='cn-ly'>" + ["V", "M", "P"].map(function (t) { return "<button type='button' class='" + t + "' data-ly='" + t + "'>" + TT_TEN[t] + "</button>"; }).join("") + "</span></label>";
        }).join("");
        than.innerHTML = h; ganHuongDan(than); ganKhoi(than);
        than.querySelectorAll(".cn-to button").forEach(function (b) { b.onclick = function () { st.to = b.dataset.to; veDs(); }; });
        ganDdChe(than);
        than.querySelectorAll(".cn-ddloc button").forEach(function (b) { b.onclick = function () { st.ddLoc = b.dataset.ddloc; veDs(); }; });
        ganViTri(than); var bmd = than.querySelector(".cn-modyt"); if (bmd) bmd.onclick = function () { moTab("duyet"); };   // 16/12
        var bdx = than.querySelector(".cn-dxcho"); if (bdx) bdx.onclick = function () { moTab("duyet"); };
        than.querySelectorAll("input[type=checkbox]").forEach(function (cb) {
            cb.onchange = function () { if (cb.checked) st.chon[cb.dataset.id] = 1; else delete st.chon[cb.dataset.id]; cb.closest(".cn-ng").classList.toggle("chon", cb.checked); veChan(); };
        });
        than.querySelectorAll(".cn-tt").forEach(function (b) { b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation();
            var id = b.dataset.id, i = TT_VONG.indexOf(dd.tt[id]); dd.tt[id] = TT_VONG[(i + 1) % TT_VONG.length];
            veDongDd(b.closest(".cn-ng"), id);
        }; });
        than.querySelectorAll(".cn-ot").forEach(function (b) { b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation(); var id = b.dataset.id; dd.ot[id] = dd.ot[id] >= 4 ? 0 : dd.ot[id] >= 2 ? 4 : 2; veDongDd(b.closest(".cn-ng"), id);
        }; });
        than.querySelectorAll(".cn-ly button").forEach(function (b) { b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation(); var r = b.closest(".cn-ng"), id = r.getAttribute("data-ng"); dd.tt[id] = b.getAttribute("data-ly"); veDongDd(r, id);
        }; });
        than.querySelectorAll(".cn-ddxoa").forEach(function (b) { b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation();
            var n = (dd.ds || []).filter(function (z) { return z.Id === b.dataset.id; })[0] || {}, ngay = st.el.querySelector(".ngay").value;
            hoi("Xoá điểm danh " + (n.HoTen || "") + " ngày " + ngayVN(ngay) + "? Giờ công ngày này về 0 (giữ sản lượng đã khai); trạng thái cũ được lưu vào nhật ký.", "Xoá").then(function (co) {
                if (!co || !st) return; b.disabled = true;
                api("dd-luu", { DuAnId: st.el.querySelector(".da").value, Ngay: ngay, CaId: st.el.querySelector(".ca").value || null, Ds: [{ Id: b.dataset.id, TT: "X", OT: 0 }] })
                    .then(function () { thongBao("Đã xoá điểm danh " + (n.HoTen || "") + " ngày " + ngayVN(ngay) + "."); if (st.ddBt) st.ddBt.k = null; taiLai(); }, function (m) { b.disabled = false; thongBao(m, true); });
            });
        }; });
        than.querySelectorAll(".cn-suagio").forEach(function (b) { b.onclick = function (e) {   // 10/12/2026: sửa giờ vào / ra
            e.preventDefault(); e.stopPropagation();
            var n = (dd.ds || []).filter(function (z) { return z.Id === b.dataset.id; })[0] || {};
            ddSuaGio({ id: b.dataset.id, hoTen: n.HoTen, iso: st.el.querySelector(".ngay").value, neo: b, xong: function () { if (st && st.ddBt) st.ddBt.k = null; taiLai(); } });
        }; });
        than.querySelectorAll(".cn-vr").forEach(function (b) { b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); (b.classList.contains("xong") ? hoi("Người này đã vào và ra. Cập nhật lại giờ RA?", "Cập nhật giờ RA") : Promise.resolve(true)).then(function (co) { if (co) cham([b.dataset.id], b.classList.contains("vao") ? "VAO" : "RA", b); }); }; });   // 10/12
        ganVuot(than);
        veChan();
    }
    /* ---------- 07/12 ĐỢT 3: NÓI ĐỂ ĐIỂM DANH ----------
       Trình duyệt nhận dạng giọng nói (vi-VN) → chữ (sửa được) → trợ lý AI ở máy chủ tách {tên như đã nói, trạng thái, tăng ca}
       (chỉ gửi câu nói, không gửi danh sách người); chưa bật AI / không tài khoản → bộ tách câu theo quy tắc trên máy.
       Tên khớp với danh sách điểm danh NGAY TRÊN MÁY → bảng xem trước → «Xác nhận» mới điền; vẫn phải bấm Lưu. */
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase().replace(/\s+/g, " ").trim(); }
    var GN_SO = { mot: 1, hai: 2, ba: 3, bon: 4, tu: 4, nam: 5, sau: 6, bay: 7, tam: 8 };
    function gnTachCucBo(cau) {
        var kq = { items: [], con_lai: "" };
        boDau(cau).split(/[,;.!?\n]+|\s+va\s+/).forEach(function (c) {
            c = c.trim(); if (!c) return;
            var tt = "", ot = 0, m;
            m = /(tang ca|lam them|ot)\s*(\d+(?:[.,]\d+)?|mot|hai|ba|bon|tu|nam|sau|bay|tam)?\s*(tieng|gio|h)?\s*(ruoi)?/.exec(c);
            if (m) { ot = m[2] ? (GN_SO[m[2]] || parseFloat(m[2].replace(",", "."))) : 2; if (m[4]) ot += 0.5; c = c.replace(m[0], " "); tt = "CM"; }
            [["V", /\b(vang mat|vang|nghi khong phep|khong di( lam)?|bo lam)\b/], ["P", /\b(nghi phep|xin nghi|co phep|phep|nghi om|om)\b/], ["NN", /\b(nua ngay|nua buoi|1\/2 ngay)\b/],
             ["M", /\b(di muon|muon|den tre|di tre|tre)\b/], ["CM", /\b(du cong|co mat|di lam|du|co)\b/]].some(function (r) { var x = r[1].exec(c); if (x) { tt = r[0]; c = c.replace(x[0], " "); return true; } return false; });
            c = c.replace(/\b(thi|la|hom nay|nhe|a|ca ngay)\b/g, " ").replace(/\s+/g, " ").trim();
            if (/^(con lai|tat ca|ca to|moi nguoi|nhung nguoi khac|nguoi khac|het)\b/.test(c)) { if (tt) kq.con_lai = tt; return; }
            c = c.replace(/^(anh|chi|em|co|chu|bac|ong|ba)\s+/, "");
            if (c && tt) kq.items.push({ ten: c, tt: tt, ot: ot });
        });
        return kq;
    }
    function gnKhop(ten, ds) {
        var t = boDau(ten).replace(/^(anh|chi|em|co|chu|bac|ong|ba)\s+/, ""); if (!t) return [];
        var f = function (dk) { return ds.filter(function (x) { return dk(" " + boDau(x.HoTen) + " "); }); };
        var kq = f(function (h) { return h.trim() === t; });
        if (!kq.length) kq = f(function (h) { return h.slice(-(t.length + 2)) === " " + t + " "; });   // tên gọi = phần cuối họ tên («Hoa», «Văn Nam»)
        if (!kq.length) kq = f(function (h) { return h.indexOf(" " + t + " ") >= 0; });
        return kq;
    }
    function noiDiemDanh() {
        var dd = st.dd; if (!dd) return;
        var kh = khoiChon(), dsP = dd.ds.filter(function (x) { return (!kh || (x.Khoi || "CHUAXAC") === kh) && (!st.to || (x.ToId || "-") === st.to); });
        var SR = window.SpeechRecognition || window.webkitSpeechRecognition, nghe = null, kqTach = null;
        var nen = document.createElement("div"); nen.className = "cn-xem cn-gn"; nen.style.zIndex = 1078; nen.setAttribute("role", "dialog"); nen.setAttribute("aria-label", "Nói để điểm danh");
        nen.innerHTML = "<div class='cn-gn-hop'><div class='dau'><b><i class='fa fa-microphone'></i> Nói để điểm danh · " + dsP.length + " người</b><button type='button' data-x aria-label='Đóng'>✕</button></div>" +
            "<div class='than'><div class='goi'>Ví dụ: «Hoa vắng, Nam đi muộn, Tuấn tăng ca 2 tiếng, còn lại đủ công»</div>" +
            "<textarea class='cau' rows='3' placeholder='" + (SR ? "Bấm micro rồi nói — hoặc gõ câu vào đây" : "Trình duyệt này không nhận dạng giọng nói — gõ câu vào đây") + "'></textarea>" +
            "<div class='hang'>" + (SR ? "<button type='button' class='cn-nut gn-mic'><i class='fa fa-microphone'></i> Nói</button>" : "") + "<button type='button' class='cn-nut chinh gn-tach'><i class='fa fa-magic'></i> Tách điểm danh</button></div>" +
            "<div class='kq'></div></div><div class='chan'><button type='button' class='cn-nut' data-x>Huỷ</button><button type='button' class='cn-nut chinh gn-ok' disabled><i class='fa fa-check'></i> Xác nhận</button></div></div>";
        document.body.appendChild(nen);
        var o = nen.querySelector(".cau"), kqEl = nen.querySelector(".kq"), mic = nen.querySelector(".gn-mic"), okB = nen.querySelector(".gn-ok");
        function dung() { if (nghe) { try { nghe.stop(); } catch (e) { } nghe = null; } if (mic) { mic.classList.remove("dang"); mic.innerHTML = "<i class='fa fa-microphone'></i> Nói"; } }
        function dong() { dung(); nen.remove(); document.removeEventListener("keydown", phim, true); }
        function phim(e) { if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(); } }
        document.addEventListener("keydown", phim, true);
        nen.addEventListener("click", function (e) { if (e.target === nen) dong(); });
        nen.querySelectorAll("[data-x]").forEach(function (b) { b.onclick = dong; });
        if (mic) mic.onclick = function () {
            if (nghe) { dung(); return; }
            try {
                nghe = new SR(); nghe.lang = "vi-VN"; nghe.interimResults = true; nghe.continuous = true;
                var goc = o.value ? o.value.replace(/\s*$/, ", ") : "";
                nghe.onresult = function (e) { var t = ""; for (var i = 0; i < e.results.length; i++) t += e.results[i][0].transcript; o.value = goc + t; };
                nghe.onerror = function (e) { dung(); thongBao(e.error === "not-allowed" ? "Chưa cho phép dùng micro — bật quyền micro cho trang này." : "Không nghe được (" + e.error + ") — thử lại hoặc gõ câu.", true); };
                nghe.onend = function () { var co = !!nghe; dung(); if (co && o.value.trim()) tach(); };
                nghe.start(); mic.classList.add("dang"); mic.innerHTML = "<i class='fa fa-stop'></i> Dừng";
            } catch (e) { dung(); thongBao("Không mở được micro — gõ câu vào ô.", true); }
        };
        function tach() {
            var cau = o.value.trim(); if (!cau) { o.focus(); return; }
            kqEl.innerHTML = "<div class='goi'>Đang tách…</div>"; okB.disabled = true;
            var cucBo = function (ghi) { ve(gnTachCucBo(cau), ghi); };
            if (CFG) { cucBo("tách bằng quy tắc trên máy"); return; }   // trang quét mã (không tài khoản): không gọi trợ lý AI
            $.ajax({ url: "/Home/TroLyChamCong", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ Cau: cau }), dataType: "json", global: false, timeout: 35000 })
                .then(function (r) {
                    var ts = r && r.IsSuccess && r.Data && r.Data.ThamSo; if (!ts) { cucBo(r && r.Message === "CHUA_BAT" ? "tách bằng quy tắc trên máy — trợ lý AI chưa bật" : "trợ lý AI không trả kết quả, tách bằng quy tắc trên máy"); return; }
                    try { ve(typeof ts === "string" ? JSON.parse(ts) : ts, "trợ lý AI"); } catch (e) { cucBo("tách bằng quy tắc trên máy"); }
                }, function () { cucBo("mất kết nối trợ lý, tách bằng quy tắc trên máy"); });
        }
        nen.querySelector(".gn-tach").onclick = function () { dung(); tach(); };
        function ve(k, nguon) {
            var items = (k && k.items) || [], daCo = {};
            kqTach = items.map(function (x) {
                var tt = ({ CM: 1, M: 1, V: 1, P: 1, NN: 1 })[x.tt] ? x.tt : "CM", ot = Math.max(0, Math.min(8, Math.round((+x.ot || 0) * 4) / 4));
                var kh2 = gnKhop(x.ten, dsP); kh2.forEach(function (n) { daCo[n.Id] = 1; });
                return { ten: x.ten, tt: tt, ot: tt === "V" || tt === "P" ? 0 : ot, ds: kh2, chon: kh2.length === 1 ? kh2[0].Id : "" };
            });
            var cl = ({ CM: 1, M: 1, V: 1, P: 1, NN: 1 })[k && k.con_lai] ? k.con_lai : "";
            var soCl = cl ? dsP.filter(function (n) { return !daCo[n.Id]; }).length : 0;
            kqEl.innerHTML = "<div class='goi'>Kết quả (" + esc(nguon) + ") — kiểm tra rồi Xác nhận:</div>" +
                (kqTach.length || cl ? "<table class='cn-gn-bang'><thead><tr><th>Nghe được</th><th>Người</th><th>Trạng thái</th></tr></thead><tbody>" +
                    kqTach.map(function (x, i) {
                        return "<tr" + (x.chon ? "" : " class='loi'") + "><td>" + esc(x.ten) + "</td><td>" + (x.ds.length > 1
                            ? "<select data-i='" + i + "' aria-label='Chọn người'><option value=''>— trùng " + x.ds.length + " người, chọn —</option>" + x.ds.map(function (n) { return "<option value='" + esc(n.Id) + "'>" + esc(n.HoTen) + (n.TenTo ? " · " + esc(n.TenTo) : "") + "</option>"; }).join("") + "</select>"
                            : x.ds.length ? esc(x.ds[0].HoTen) : "Không có trong danh sách") + "</td><td>" + TT_TEN[x.tt] + (x.ot ? " · +" + so(x.ot) + "h" : "") + "</td></tr>";
                    }).join("") + (cl ? "<tr><td>còn lại</td><td>" + soCl + " người chưa nhắc tên</td><td>" + TT_TEN[cl] + "</td></tr>" : "") + "</tbody></table>"
                  : "<div class='goi'>Không tách được ai — nói rõ tên + trạng thái (vắng / muộn / phép / nửa ngày / tăng ca N tiếng).</div>");
            kqEl.querySelectorAll("select[data-i]").forEach(function (s) { s.onchange = function () { kqTach[+s.dataset.i].chon = s.value; s.closest("tr").classList.toggle("loi", !s.value); demOk(); }; });
            kqTach.conLai = cl;
            demOk();
        }
        function demOk() {
            var n = kqTach.filter(function (x) { return x.chon; }).length, daCo = {};
            kqTach.forEach(function (x) { if (x.chon) daCo[x.chon] = 1; });
            var soCl = kqTach.conLai ? dsP.filter(function (p) { return !daCo[p.Id]; }).length : 0;
            okB.disabled = !(n + soCl); okB.innerHTML = "<i class='fa fa-check'></i> Xác nhận" + (n + soCl ? " (" + (n + soCl) + ")" : "");
        }
        okB.onclick = function () {
            var daCo = {}, n = 0;
            kqTach.forEach(function (x) { if (!x.chon) return; daCo[x.chon] = 1; dd.tt[x.chon] = x.tt; dd.ot[x.chon] = x.ot; n++; });
            if (kqTach.conLai) dsP.forEach(function (p) { if (!daCo[p.Id]) { dd.tt[p.Id] = kqTach.conLai; if (kqTach.conLai === "V" || kqTach.conLai === "P") dd.ot[p.Id] = 0; n++; } });
            dong(); veDs();
            thongBao("Đã điền " + n + " người theo câu nói — kiểm tra rồi bấm Lưu.");
        };
        if (SR) mic.onclick(); else o.focus();
    }
    function veTongDd() {   // cập nhật số đếm mà không vẽ lại cả danh sách 200+ người
        var t = st.el.querySelector(".cn-tong"); if (t) t.innerHTML = ddTongHtml(ddDem());
        veChan();
    }
    // 07/12 đợt 1: «Chấm đủ tất cả» — mặc định đúng: người chưa bị đánh ngoại lệ (vắng / phép / ½ / muộn) = có mặt đủ giờ, lưu luôn một chạm
    function chamDuTatCa() {
        var dd = st.dd, kh = khoiChon(), ds = dd.ds.filter(function (x) { return !kh || (x.Khoi || "CHUAXAC") === kh; });
        var ngoaiLe = ds.filter(function (x) { return dd.tt[x.Id] !== "CM"; }).length;
        hoi("Chấm đủ công " + (ds.length - ngoaiLe) + " người" + (ngoaiLe ? " — giữ nguyên " + ngoaiLe + " người đang đánh vắng / phép / ½ ngày / muộn" : "") + " và lưu ngay?", "Chấm đủ & lưu").then(function (co) {
            if (!co || !st) return; st.daHoi = 1; luuDiemDanh(); st.daHoi = 0;
        });
    }
    // 07/12 đợt 1: QUÉT THẺ QR người lao động liên tục (html5-qrcode sẵn có) — thẻ hợp lệ của dự án = có mặt; xong thì về danh sách, bấm Lưu
    function napQr() {
        if (window.Html5Qrcode) return $.Deferred().resolve().promise();
        var dfd = $.Deferred(), s = document.createElement("script"); s.src = "/lib/html5-qrcode/html5-qrcode.min.js";
        s.onload = function () { dfd.resolve(); }; s.onerror = function () { dfd.reject("Không nạp được bộ quét mã."); }; document.head.appendChild(s); return dfd.promise();
    }
    function quetTheDd() {
        var da = st.el.querySelector(".da").value, dd = st.dd, theo = {}, daQuet = {}, sc = null;
        var nen = document.createElement("div"); nen.className = "cn-quet"; nen.setAttribute("role", "dialog"); nen.setAttribute("aria-label", "Quét thẻ người lao động");
        nen.innerHTML = "<div class='dau'><b>Quét thẻ người lao động · <span data-so>0</span> người</b><button type='button' data-x aria-label='Đóng'>✕</button></div>" +
            "<div class='cam'><div id='cnQuetCam'></div></div><div class='ds' data-ds><div>Đưa thẻ QR vào khung — quét liên tục, không cần bấm.</div></div><button type='button' class='xong' data-xong>Xong — về danh sách để Lưu</button>";
        document.body.appendChild(nen);
        var dsEl = nen.querySelector("[data-ds]");
        function dong() { try { if (sc) sc.stop().catch(function () { }); } catch (z) { } nen.remove(); document.removeEventListener("keydown", phim, true); if (st) veDs(); }
        function phim(e) { if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(); } }
        document.addEventListener("keydown", phim, true);
        nen.querySelector("[data-x]").onclick = dong; nen.querySelector("[data-xong]").onclick = dong;
        function dong1(chu, loi) { var r = document.createElement("div"); if (loi) r.className = "loi"; r.textContent = chu; dsEl.insertBefore(r, dsEl.firstChild); }
        function doc(txt) {
            var m = /[?&]t=([^&#\s]+)/.exec(txt || ""), tk = m ? decodeURIComponent(m[1]) : String(txt || "").trim();
            var ns = theo[tk]; if (!ns) { if (!daQuet["x" + tk]) { daQuet["x" + tk] = 1; dong1("✕ Thẻ không thuộc nhân lực dự án này (hoặc đã thu hồi)", true); } return; }
            if (daQuet[ns.NhanSuId]) return; daQuet[ns.NhanSuId] = 1;
            var id = Object.keys(dd.tt).filter(function (k) { return k.toLowerCase() === String(ns.NhanSuId).toLowerCase(); })[0];
            if (!id) { dong1("✕ " + ns.HoTen + " — không có trong danh sách ngày này", true); return; }
            if (dd.tt[id] !== "M") dd.tt[id] = "CM";
            if (navigator.vibrate) navigator.vibrate(40);
            dong1("✓ " + ns.HoTen + " — có mặt"); nen.querySelector("[data-so]").textContent = Object.keys(daQuet).filter(function (k) { return k[0] !== "x"; }).length;
        }
        $.when(api("the-ds", { DuAnId: da }), napQr()).then(function (ds) {
            (ds || []).forEach(function (x) { if (x.Token) theo[x.Token] = x; });
            if (!nen.isConnected) return;
            sc = new window.Html5Qrcode("cnQuetCam");
            sc.start({ facingMode: "environment" }, { fps: 10, qrbox: 240 }, doc, function () { }).catch(function () { dong1("Máy này không mở được camera.", true); });
        }, function (m) { dong1(m || "Không tải được danh sách thẻ.", true); });
    }
    // 07/12 Đợt 3: tăng ca / nghỉ ĐÃ DUYỆT (đề xuất của người lao động) phủ ngày đang điểm danh → ĐIỀN SẴN (chưa ghi cho đến khi bấm Lưu)
    function dienDeXuat(tham) {
        var dd = st.dd;
        api("dx-ds", { DuAnId: tham.DuAnId, Ngay: tham.Ngay }).then(function (r) {
            if (!st || st.dd !== dd || !r) return;
            var map = {}; Object.keys(dd.tt).forEach(function (k) { map[k.toLowerCase()] = k; });
            dd.dx = {}; dd.soCho = r.SoCho || 0;
            (r.DaDuyetNgay || []).forEach(function (x) {
                var id = map[String(x.NhanSuId).toLowerCase()]; if (!id) return;
                if (x.Loai === "NGHI") { dd.dx[id] = (dd.dx[id] ? dd.dx[id] + ", " : "") + "nghỉ"; if (!dd.goc[id]) dd.tt[id] = "P"; }
                if (x.Loai === "OT") { dd.dx[id] = (dd.dx[id] ? dd.dx[id] + ", " : "") + "tăng ca " + so(x.GioOT) + "h"; if (!dd.ot[id] && dd.tt[id] !== "V" && dd.tt[id] !== "P") dd.ot[id] = +x.GioOT || 0; }
            });
            if (st.tab === "dd" && (Object.keys(dd.dx).length || dd.soCho)) veDs();
        }, function () { });   // máy chủ chưa có đề xuất (chưa deploy SQL) → bỏ qua
    }
    function luuDiemDanh() {
        var el = st.el, dd = st.dd, ngay = el.querySelector(".ngay").value;
        // lưu cả danh sách của NHÓM đang lọc (mọi tổ): người chưa từng điểm danh được ghi «có mặt» mặc định; nhóm khác không đụng tới
        var kh = khoiChon();
        var ds = dd.ds.filter(function (x) { return !kh || (x.Khoi || "CHUAXAC") === kh; }).map(function (x) { return { Id: x.Id, TT: dd.tt[x.Id], OT: dd.ot[x.Id] || 0 }; });
        if (ngay !== homNay() && !st.daHoi) { hoi("Lưu điểm danh ngày " + ngayVN(ngay) + " cho " + ds.length + " người?", "Lưu").then(function (co) { if (co && st) { st.daHoi = 1; luuDiemDanh(); st.daHoi = 0; } }); return; }
        el.querySelectorAll(".cn-chan button").forEach(function (b) { b.disabled = true; });
        var g = st.gps;
        // 07/12 Đợt 3: qua hàng đợi offline — mất mạng thì cất trên máy (KhoaCl + lúc tải dữ liệu), tự gửi khi có mạng
        var duL = { DuAnId: el.querySelector(".da").value, Ngay: ngay, CaId: el.querySelector(".ca").value || null, Ds: ds, Lat: g ? g.latitude : null, Lon: g ? g.longitude : null, DoChinhXac: g ? Math.round(g.accuracy) : null };
        if (CFG && CFG.them) duL = $.extend({}, duL, CFG.them());
        HD.gui(API + "dd-luu", duL, "Điểm danh " + ngayVN(ngay) + " · " + ((duAn() || {}).MaDuAn || "dự án") + " · " + ds.length + " người", dd.taiLuc)
            .then(function (r) {
                if (r && r.XepHang) { thongBao("Mất mạng — điểm danh " + ds.length + " người đã lưu trên máy, có mạng sẽ tự gửi (nút «chờ gửi» góc dưới)."); ds.forEach(function (x) { dd.goc[x.Id] = x.TT; dd.gocOt[x.Id] = x.OT; }); st.chon = {}; veDs(); return; }
                if (r && r.Trung) { thongBao("Điểm danh này đã được ghi trước đó."); st.chon = {}; taiLai(); return; }
                // 09/12: rung xác nhận khi lưu điểm danh · 10/12: cả tổ (nhóm đang lọc) đã chấm đủ 100% quân số → mừng 1 lần / tổ / ngày
                if (window.SBHieuUng) { if (ds.length && r.SoNguoi >= ds.length) SBHieuUng.mung("chamcong", "Đã chấm công đủ " + ds.length + "/" + ds.length + " người" + (kh ? " của tổ" : "") + " ngày " + ngayVN(ngay) + ".", { khoa: duL.DuAnId + "." + ngay + "." + (kh || "") }) || SBHieuUng.rung("ok"); else SBHieuUng.rung("ok"); }
                thongBao("Đã lưu điểm danh " + r.SoNguoi + " người: " + r.CM + " có mặt" + (r.M ? " (" + r.M + " muộn)" : "") + ", " + r.NN + " ½ ngày, " + r.V + " vắng, " + r.P + " phép" + (r.SoOT ? ", " + r.SoOT + " tăng ca" : "") + "."); st.chon = {}; taiLai(); },
                  function (m) { thongBao(m, true); veChan(); });
    }

    /* ---------- DUYỆT: nhân sự mới + tự chấm / tự khai chờ kiểm tra ---------- */
    function so(x) { return x == null ? "" : (+x).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    /* 07/12: bổ sung CCCD / SĐT người lao động tại chỗ (sb-cc-suanhanh.js) — phiếu đăng ký: chip «thiếu / sai» hoặc nút «Sửa CCCD · SĐT» */
    function lhNut(duAnId, k, loai) {
        if (!window.SBCcSua || !SBCcSua.chipThieu) return "";
        var c = SBCcSua.chuanSo(k.CCCD, "CCCD"), t = SBCcSua.chuanSo(k.SDT, "SDT");
        var r = { Id: k.Id, HoTen: k.HoTen, ThieuCCCD: !c, ThieuSDT: !t, SaiCCCD: !!c && !/^(\d{12}|\d{9})$/.test(c), SaiSDT: !!t && !/^0\d{9}$/.test(t) };
        var chip = SBCcSua.chipThieu(duAnId, r, loai);
        return "<div class='hang2 cn-lh'>" + (chip || "<button type='button' class='cn-nut' data-lh-da='" + esc(duAnId) + "' data-lh-dk='" + esc(k.Id) + "' data-lh-ten='" + esc(k.HoTen) + "' title='Sửa số CCCD / điện thoại người đăng ký khai sai'><i class='fa fa-id-card'></i> Sửa CCCD · SĐT</button>") + "</div>";
    }
    function taiLh(duAnId) {
        if (!window.SBCcSua || !SBCcSua.lienHeDs) return;
        var ids = (st.ds || []).map(function (n) { return n.NhanSuId; }).filter(Boolean);
        SBCcSua.lienHeDs(duAnId, ids.filter(function (x, i) { return ids.indexOf(x) === i; })).then(function (m) { if (st && st.tab === "duyet") { st.lh = m || {}; veDs(); } });
    }
    document.addEventListener("sb:hangdoi-gui", function () { if (st && st.el && st.el.isConnected && st.tab === "dd") taiLai(); });   // 07/12 Đợt 3: gửi xong hàng đợi → tải lại
    document.addEventListener("sb:lienhe", function () { if (st && st.tab === "duyet" && st.el && st.el.isConnected) taiLai(); });
    /* 07/12 Đợt 3: ĐỀ XUẤT tăng ca / nghỉ / chuyển tổ của người lao động (gửi từ trang quét mã) — duyệt / từ chối, nhiều cái một lần */
    var DX_TEN = { OT: "Tăng ca", NGHI: "Nghỉ", CHUYENTO: "Chuyển tổ" }, DX_TT = { 0: "Chờ duyệt", 1: "Đã duyệt", 9: "Từ chối", 8: "Người gửi huỷ" };
    function dxMoTa(x) {
        var ng = function (d) { return d ? d.slice(8, 10) + "/" + d.slice(5, 7) : ""; };
        return x.Loai === "OT" ? "+" + so(x.GioOT) + " giờ ngày " + ng(x.TuNgay)
             : x.Loai === "NGHI" ? ng(x.TuNgay) + (x.DenNgay && x.DenNgay !== x.TuNgay ? " → " + ng(x.DenNgay) : "")
             : esc(x.ToCu || "chưa phân tổ") + " → " + esc(x.ToMoi || "?") + " (từ " + ng(x.TuNgay) + ")";
    }
    function dxHtml() {
        var d = st.dx; if (!d || !d.Ds || !d.Ds.length) return "";
        var cho = d.Ds.filter(function (x) { return x.TrangThai === 0; }), xong = d.Ds.filter(function (x) { return x.TrangThai !== 0; });
        var ktk = !!(_duan && _duan.KhongTaiKhoan), duoc = !!d.DuocDuyet;
        var the = function (x, coNut) {
            return "<div class='cn-the cn-dx' data-dx='" + esc(x.Id) + "'><div class='dau2'><b>" + esc(x.HoTen) + "</b><span class='nhan'>" + DX_TEN[x.Loai] + "</span></div>" +
                "<small><b>" + dxMoTa(x) + "</b>" + (x.LyDo ? " · " + esc(x.LyDo) : "") + "</small>" +
                "<small>Gửi " + esc(luc(x.NgayGui).slice(3)) + (x.TrangThai !== 0 ? " · " + DX_TT[x.TrangThai] + (x.NguoiDuyet ? " bởi " + esc(x.NguoiDuyet) : "") + esc(luc(x.NgayDuyet)) + (x.YKien ? " — " + esc(x.YKien) : "") : "") + "</small>" +
                (coNut ? "<div class='hang2'>" + (ktk ? "" : "<button type='button' class='cn-nut do dx-tc'><i class='fa fa-ban'></i> Từ chối</button>") +
                    "<button type='button' class='cn-nut chinh dx-dy'" + (ktk && x.Loai === "CHUYENTO" ? " disabled title='Chuyển tổ cần người có tài khoản duyệt'" : "") + "><i class='fa fa-check'></i> Duyệt</button></div>" : "") + "</div>";
        };
        var h = cho.length ? "<div class='cn-bao cn-dxbao'><i class='fa fa-file-signature'></i><span style='flex:1 1 160px'>" + cho.length + " đề xuất tăng ca / nghỉ / chuyển tổ chờ duyệt</span>" +
                (duoc && cho.length > 1 ? "<button type='button' class='cn-nut chinh dx-het'><i class='fa fa-check-double'></i> Duyệt cả " + cho.length + "</button>" : "") + "</div>" +
                cho.map(function (x) { return the(x, duoc); }).join("") : "";
        if (xong.length) h += "<details class='cn-dxxong'><summary>Đề xuất đã xử lý 14 ngày qua (" + xong.length + ")</summary>" + xong.map(function (x) { return the(x, false); }).join("") + "</details>";
        return h;
    }
    function ganDx(than) {
        var da = st.el.querySelector(".da").value;
        function lam(lenh, ids, yk) {
            api(lenh, { DuAnId: da, Ids: ids, YKien: yk || null }).then(function (r) {
                thongBao((lenh === "dx-duyet" ? "Đã duyệt " : "Đã từ chối ") + (r.SoXong || 0) + " đề xuất" + (lenh === "dx-duyet" ? " — tăng ca / nghỉ đã duyệt tự điền sẵn ở Điểm danh ngày đó." : "."));
                taiLai();
            }, function (m) { thongBao(m, true); });
        }
        than.querySelectorAll(".cn-dx[data-dx]").forEach(function (o) {
            var id = o.dataset.dx, dy = o.querySelector(".dx-dy"), tc = o.querySelector(".dx-tc");
            if (dy) dy.onclick = function () { lam("dx-duyet", [id]); };
            if (tc) tc.onclick = function () { nhap("Lý do từ chối (người lao động thấy khi quét mã):", "Không phù hợp kế hoạch thi công", "Từ chối", true).then(function (ly) { if (ly) lam("dx-tuchoi", [id], ly); else if (ly === "") thongBao("Nhập lý do từ chối.", true); }); };
        });
        var het = than.querySelector(".dx-het"); if (het) het.onclick = function () {
            var cho = st.dx.Ds.filter(function (x) { return x.TrangThai === 0 && !(_duan && _duan.KhongTaiKhoan && x.Loai === "CHUYENTO"); });
            hoi("Duyệt " + cho.length + " đề xuất?" + (cho.some(function (x) { return x.Loai === "CHUYENTO"; }) ? " Chuyển tổ sẽ đổi tổ của người lao động trong dự án ngay." : ""), "Duyệt").then(function (co) { if (co) lam("dx-duyet", cho.map(function (x) { return x.Id; })); });
        };
    }
    // 08/12 — popup trao đổi 2 chiều (ph-ds/ph-gui) + đình chỉ (dk-dinhchi) / mở lại (dk-mo) người lao động thời vụ
    function moTraoDoi(o) {
        var daId = st.el.querySelector(".da").value, ten = o.hoTen || "người lao động", ns = o.nhanSuId || null, dk = o.dangKyId || null, tt = o.trangThai;
        var box = document.createElement("div"); box.className = "cn-xem cn-hoi"; box.style.zIndex = 1090; box.setAttribute("role", "dialog");
        box.innerHTML = "<div style='background:var(--color-white,#fff);border-radius:10px;padding:16px;max-width:560px;width:100%;max-height:90vh;display:flex;flex-direction:column'>" +
            "<div style='display:flex;align-items:center;gap:8px;margin-bottom:8px'><b style='flex:1'><i class='fa fa-comment-dots'></i> Trao đổi với " + esc(ten) + "</b>" +
            "<button type='button' class='cn-nut cn-dong' style='width:41px;min-width:41px;padding:0' aria-label='Đóng'>✕</button></div>" +
            "<div class='td-tt phu' style='font-size:13px;margin-bottom:6px'></div>" +
            "<div class='td-ds phu' style='display:flex;flex-direction:column;gap:6px;overflow:auto;flex:1;min-height:120px;max-height:46vh'></div>" +
            "<textarea class='td-nd' maxlength='1000' rows='2' placeholder='Nhắn cho " + esc(ten) + "…' style='width:100%;margin-top:8px;border:1px solid var(--border-color);border-radius:8px;padding:8px;font:inherit'></textarea>" +
            "<div class='hang2' style='margin-top:8px'><button type='button' class='cn-nut chinh td-gui'><i class='fa fa-paper-plane'></i> Gửi</button>" +
            "<button type='button' class='cn-nut do td-dc'></button></div></div>";
        var dong = function () { box.remove(); document.removeEventListener("keydown", esc1); }, esc1 = function (e) { if (e.key === "Escape") dong(); };
        box.querySelector(".cn-dong").onclick = dong; box.addEventListener("click", function (e) { if (e.target === box) dong(); }); document.addEventListener("keydown", esc1);
        document.body.appendChild(box);
        var dsEl = box.querySelector(".td-ds"), ttEl = box.querySelector(".td-tt"), dcEl = box.querySelector(".td-dc");
        function veTt() {
            dcEl.textContent = tt === 8 ? "Mở lại cho làm việc" : "Đình chỉ / cho nghỉ việc";
            dcEl.className = "cn-nut " + (tt === 8 ? "chinh" : "do") + " td-dc";
            ttEl.innerHTML = tt === 8 ? "<span style='color:var(--color-danger-text,#c0392b)'><i class='fa fa-ban'></i> Đang bị đình chỉ — không chấm công được. Mở lại để tiếp tục.</span>" : "Đang làm việc chính thức.";
        }
        function veDs(ds) {
            ds = Array.isArray(ds) ? ds : [];
            dsEl.innerHTML = ds.length ? ds.map(function (m) {
                var ql = m.VaiTro === "QL";
                return "<div style='align-self:" + (ql ? "flex-end" : "flex-start") + ";max-width:88%;padding:8px 10px;border-radius:10px;white-space:pre-wrap;word-break:break-word;background:" + (ql ? "var(--primary-subtle,#eef2ff)" : "var(--bg-body,#f3f4f6)") + "'>" +
                    esc(m.NoiDung) + "<small style='display:block;opacity:.75;margin-top:2px'>" + (ql ? esc(m.Nguoi || "Tôi") : esc(ten)) + luc(m.NgayGui) + "</small></div>";
            }).join("") : "Chưa có trao đổi. Nhắn cho " + esc(ten) + " — họ xem được khi quét mã chấm công.";
            dsEl.scrollTop = dsEl.scrollHeight;
        }
        function tai() { api("ph-ds", { DuAnId: daId, NhanSuId: ns, DangKyId: dk }).then(veDs, function (m) { dsEl.textContent = m; }); }
        veTt(); tai();
        box.querySelector(".td-gui").onclick = function () {
            var ta = box.querySelector(".td-nd"), nd = ta.value.trim(), b = this; if (nd.length < 2) { ta.focus(); return; }
            b.disabled = true;
            api("ph-gui", { DuAnId: daId, NhanSuId: ns, DangKyId: dk, NoiDung: nd }).then(function (d) { ta.value = ""; veDs(d); }, function (m) { thongBao(m, true); }).always(function () { b.disabled = false; });
        };
        dcEl.onclick = function () {
            if (tt === 8) {
                hoi("Mở lại cho " + esc(ten) + " tiếp tục làm việc và chấm công?", "Mở lại").then(function (co) {
                    if (!co) return;
                    api("dk-mo", { DuAnId: daId, NhanSuId: ns, Id: dk }).then(function () { tt = 1; veTt(); thongBao("Đã mở lại — " + ten + " chấm công được trở lại."); napDuAn(); taiLai(); }, function (m) { thongBao(m, true); });
                });
            } else {
                nhap("Đình chỉ / cho " + esc(ten) + " nghỉ việc ở dự án này. Họ sẽ không chấm công được và thẻ QR bị thu hồi (mở lại được sau). Lý do:", "Vi phạm quy định làm việc", "Đình chỉ", true).then(function (ly) {
                    if (ly === null || ly === false) return; if (!String(ly).trim()) { thongBao("Nhập lý do đình chỉ.", true); return; }
                    api("dk-dinhchi", { DuAnId: daId, NhanSuId: ns, Id: dk, LyDo: ly }).then(function () { tt = 8; veTt(); thongBao("Đã đình chỉ " + ten + "."); napDuAn(); taiLai(); }, function (m) { thongBao(m, true); });
                });
            }
        };
    }
    // 16/12: «VAO: / RA:» máy chủ ghi → chữ có dấu; nhiều lượt cùng lý do chỉ nêu một lần
    function chuCo(s) {
        var co = {}; return String(s || "").split(" · ").map(function (x) { return x.replace(/^VAO:/, "Vào ca:").replace(/^RA:/, "Ra ca:").replace("Thiếu check-out", "Thiếu giờ ra"); })
            .filter(function (x) { if (co[x]) return false; co[x] = 1; return true; }).join(" · ");
    }
    // 16/12: chia thẻ đều các hàng (5 thẻ, tối đa 4 cột → 3 + 2) — hàng nào cũng kín bề ngang, đổi cỡ khung thì xếp lại
    function xepDeu(dl) {
        if (!dl) return;
        var xep = function () {
            var the = dl.children, n = the.length, toiDa = Math.max(1, Math.floor((dl.clientWidth + 12) / 345)), hang = Math.ceil(n / toiDa), i = 0;
            for (var h = 0; h < hang; h++) { var k = Math.floor(n / hang) + (h < n % hang ? 1 : 0); for (var c = 0; c < k; c++) the[i++].style.setProperty("--k", k); }
        };
        xep();
        if (window.ResizeObserver) { var rong = dl.clientWidth; new ResizeObserver(function () { if (dl.clientWidth !== rong) { rong = dl.clientWidth; xep(); } }).observe(dl); }
    }
    // 16/12: máy tính — ô Tìm nằm cùng hàng ô Dự án (đỡ một hàng); ô Dự án ẩn hoặc màn hẹp thì về chỗ cũ
    function datTim() {
        var loc = st.el.querySelector(".cn-loc"), tim = st.el.querySelector(".cn-tim"), gps = st.el.querySelector(".cn-gps");
        var chung = window.matchMedia("(min-width:992px)").matches && loc.style.display !== "none" && tim.style.display !== "none";
        if (chung) { if (tim.parentNode !== loc) loc.appendChild(tim); } else if (tim.parentNode === loc) gps.parentNode.insertBefore(tim, gps.nextSibling);
    }
    function km(m) { m = +m || 0; return m >= 1000 ? (m / 1000).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " km" : so(Math.round(m)) + " m"; }
    /* 16/12 (chủ dự án «cách xa điểm thi công thì hiện vị trí hiện tại, cho người quản lý biết luôn»): nhãn vị trí → bấm mở bản đồ tại chỗ */
    function viTriNut(v, ten) {
        if (!v || v.Lat == null) return "";
        return "<button type='button' class='cn-cb cn-vtri" + (v.Xa ? " xa" : " tin") + "' data-lat='" + esc(v.Lat) + "' data-lon='" + esc(v.Lon) + "' data-ten='" + esc(ten || "") + "' data-chu='" + esc((v.Loai === "RA" ? "Lúc ra ca " : "Lúc vào ca ") + (v.Gio || "") + (v.KhoangCachM != null ? " · cách điểm thi công " + km(v.KhoangCachM) : "") + (v.DoChinhXacM != null ? " · sai số ±" + v.DoChinhXacM + " m" : "")) +
            "'><i class='fa fa-map-marker-alt' aria-hidden='true'></i> " + (v.KhoangCachM != null ? (v.Xa ? "Xa điểm thi công " : "Cách điểm thi công ") + km(v.KhoangCachM) : "Vị trí") + "</button>";
    }
    function ganViTri(than) { than.querySelectorAll(".cn-vtri").forEach(function (b) { b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); moBanDo(b.dataset); }; }); }
    function moBanDo(d) {
        var q = encodeURIComponent(d.lat + "," + d.lon), o = document.createElement("div"); o.className = "cn-xem"; o.style.zIndex = 1080; o.setAttribute("role", "dialog"); o.setAttribute("aria-label", "Vị trí " + d.ten);
        o.innerHTML = "<div class='cn-bando'><div class='dau'><b>" + esc(d.ten) + "</b><button type='button' class='cn-nut cn-dongbd' aria-label='Đóng'><i class='fa fa-times'></i></button></div>" +
            "<div class='cn-bdmot' style='height:300px;border-radius:8px;overflow:hidden;position:relative'></div>" +   // 17/12/2026: bản đồ OSM chung thay khung Google (P1 «một cách vẽ»)
            "<div style='margin:8px 0;font-size:14px'>" + esc(d.chu) + "</div><a class='cn-nut' style='text-decoration:none;width:100%' target='_blank' rel='noopener' href='https://www.google.com/maps?q=" + q + "'><i class='fa fa-map'></i> Mở Google Maps</a></div>";
        var dong = function () { o.remove(); document.removeEventListener("keydown", phim, true); }, phim = function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } };
        o.querySelector(".cn-dongbd").onclick = dong; o.addEventListener("click", function (e) { if (e.target === o) dong(); }); document.addEventListener("keydown", phim, true);
        document.body.appendChild(o); o.querySelector(".cn-dongbd").focus();
        var k = o.querySelector(".cn-bdmot");
        if (window.SBBanDo && SBBanDo.mot && window.kendo && jQuery.fn.kendoMap) SBBanDo.mot(jQuery(k), { lat: +d.lat, lon: +d.lon, z: 16, ten: d.ten }); else k.innerHTML = anhTinh(+d.lat, +d.lon, 16);
    }
    // Ảnh bản đồ tĩnh ghép ô OSM (/api/map/tiles, không cần đăng nhập) — trang quét QR không nạp Kendo Map
    function anhTinh(lat, lon, z) {
        var n = 256 * Math.pow(2, z), r = lat * Math.PI / 180, x = (lon + 180) / 360 * n, y = (1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * n, h = "", tx = Math.floor(x / 256), ty = Math.floor(y / 256);
        for (var i = tx - 2; i <= tx + 2; i++) for (var j = ty - 1; j <= ty + 1; j++) h += "<img alt='' src='/api/map/tiles/" + z + "/" + i + "/" + j + ".png' style='position:absolute;width:256px;height:256px;max-width:none;left:calc(50% + " + Math.round(i * 256 - x) + "px);top:calc(50% + " + Math.round(j * 256 - y) + "px)'>";
        return h + "<i class='fa fa-map-marker-alt' aria-hidden='true' style='position:absolute;left:50%;top:50%;transform:translate(-50%,-100%);font-size:34px;color:var(--color-danger,#d9534f);text-shadow:0 2px 4px rgba(0,0,0,.35)'></i><small style='position:absolute;right:4px;bottom:2px;background:rgba(255,255,255,.8);padding:0 4px;font-size:10px'>© OpenStreetMap</small>";
    }
    function coSo(n) { return (n.Dong || []).some(function (x) { return +x.TGian || +x.OT_TGian || +x.KLuong || +x.OT_KLuong; }); }
    function thieuGio(n) { return n.GioVao && !n.GioRa && !coSo(n) && !(n.DoiChieu && +n.DoiChieu.BcGio); }
    // cảnh báo của một ngày → danh sách câu ngắn, không trùng (dùng chung nhãn trên thẻ, hộp xác nhận duyệt, tab Điểm danh)
    function canhBao(n) {
        var r = [], co = {}, them = function (x) { x = x.trim(); if (!x) return; x = x.charAt(0).toUpperCase() + x.slice(1); if (!co[x]) { co[x] = 1; r.push(x); } };
        chuCo(n.CanhBao).split(" · ").forEach(function (l) {
            var m = /^(Vào ca|Ra ca): (.*)$/.exec(l);
            (m ? m[2] : l).split("; ").forEach(function (x) { if (/^ngoài bán kính/.test(x) && n.ViTri || /^Thiếu giờ ra$/.test(x) && !n.GioRa) return;   /* đã thấy ở nhãn vị trí / ô Giờ ra */ them(/^không có vị trí/.test(x) ? "Không có vị trí GPS" : x); });
        });
        if (n.KhongGps) them("Không có vị trí GPS");
        if (n.ThietBiLech) them("Mã thiết bị khác lúc kích hoạt");
        return r;
    }
    function nhanCb(ds) { return ds.map(function (x) { return "<span class='cn-cb'><i class='fa fa-exclamation-triangle' aria-hidden='true'></i> " + esc(x) + "</span>"; }).join(""); }
    function ngayTh(iso) { return ["CN", "T2", "T3", "T4", "T5", "T6", "T7"][new Date(iso + "T00:00:00").getDay()] + " " + iso.slice(8, 10) + "/" + iso.slice(5, 7); }
    /* 16/12 (chủ dự án «cho phép luôn, không chặn nhưng cảnh báo» + «làm lại màn hình này cho dễ dùng trên các thiết bị»):
       mỗi người chưa duyệt hồ sơ = MỘT thẻ gồm hồ sơ + các ngày công của họ; mọi ngày đều tích / duyệt được, chọn ngày của người chưa duyệt hồ sơ thì duyệt luôn hồ sơ. */
    function veDuyet(than) {
        var da = duAn() || {}, kh = khoiChon(), tim = oTim(), hDc = "";
        var dk = (st.dk || []).filter(function (k) { return (k.TrangThai === 0 || k.TrangThai === 3) && (!kh || kh === "THOIVU") && khopTim(k, tim); });
        var ktk = !!(_duan && _duan.KhongTaiKhoan);
        // 08/12 — người lao động ĐÃ bị đình chỉ / đuổi việc (TrangThai 8): mở lại được + trao đổi
        var dc = (st.dk || []).filter(function (k) { return k.TrangThai === 8; });
        if (dc.length) hDc = "<div class='cn-bao' style='color:var(--color-danger-text,#c0392b)'><i class='fa fa-ban'></i> " + dc.length + " người đang bị đình chỉ / cho nghỉ việc</div>" +
            dc.map(function (k) {
                return "<div class='cn-the' style='border-color:color-mix(in srgb,var(--danger-color,#c0392b) 30%,#fff)'><div class='dau2'><b>" + esc(k.HoTen) + "</b><span class='nhan' style='background:var(--danger-color,#c0392b)'>Đình chỉ</span>" + (k.NhanSuId ? qrNguoiHtml(k.NhanSuId, da.Id) : "") + "</div>" +
                    "<small>SĐT " + esc(k.SDT || "") + zl(k.SDT) + (k.CCCD ? " · CCCD " + esc(k.CCCD) : "") + "</small>" +
                    "<small class='canh'>Đình chỉ" + (k.NgayDinhChi ? " " + esc((k.NgayDinhChi || "").slice(8, 10) + "/" + (k.NgayDinhChi || "").slice(5, 7)) : "") + (k.NguoiDinhChi ? " bởi " + esc(k.NguoiDinhChi) : "") + " — " + esc(k.LyDoDinhChi || "") + "</small>" +
                    "<div class='hang2'><button type='button' class='cn-nut dk-td' data-id='" + esc(k.NhanSuId || "") + "' data-dk='" + esc(k.Id) + "' data-ten='" + esc(k.HoTen) + "'><i class='fa fa-comment-dots'></i> Trao đổi</button>" +
                    "<button type='button' class='cn-nut chinh dk-mo2' data-id='" + esc(k.NhanSuId || "") + "' data-dk='" + esc(k.Id) + "' data-ten='" + esc(k.HoTen) + "'><i class='fa fa-rotate-left'></i> Mở lại</button></div></div>";
            }).join("");
        function mucLech(n) { return (n.NgoaiPhamVi || n.KhongGps ? 4 : 0) + (n.ThietBiLech ? 2 : 0) + (n.CanhBao ? 2 : 0) + ((n.Dong || []).some(function (x) { return x.PhatSinh; }) ? 1 : 0); }
        var ds = locDs().map(function (n, i) { return { n: n, m: mucLech(n), i: i }; }).sort(function (a, b) { return b.m - a.m || a.i - b.i; }).map(function (x) { return x.n; });
        // 07/12 (chủ dự án «có phát sinh dữ liệu mới nhất thì cho mặc định chọn»): bản BÌNH THƯỜNG (không sai lệch, đủ hồ sơ) tích sẵn; bản có cảnh báo / chưa duyệt hồ sơ để trống
        st.boChon = st.boChon || {};
        ds.forEach(function (n) { if (mucLech(n) === 0 && n.NhanSuId && n.TrangThai !== 2 && !st.boChon[n.Id]) st.chon[n.Id] = 1; });
        // 09/12 (chủ dự án «không có khai báo thì người quản lý tự cập nhật luôn»): nhập thay người chưa khai = Nhập nhanh sản lượng (lưới người × việc × ngày)
        var bsl = st.el.querySelector(".cn-sln"), coSln = !!(bsl && !bsl.classList.contains("cn-anq"));
        function theNgay(n, trong) {
            var c = !!st.chon[n.Id], lh = n.NhanSuId && st.lh && st.lh[String(n.NhanSuId).toLowerCase()];
            return "<div class='cn-the" + (c ? " chon" : "") + "' data-ng='" + esc(n.Id) + "'><div class='c1'><div class='dau2'><label class='tick'><input type='checkbox' data-id='" + esc(n.Id) + "'" + (c ? " checked" : "") + " aria-label='Chọn " + esc(n.HoTen + " " + ngayTh(n.Ngay)) + "'></label>" + (trong ? "" : ava(n.HoTen)) +
                "<b>" + (trong ? esc(ngayTh(n.Ngay)) : esc(n.HoTen)) + "</b>" + (trong ? "<span class='nguon'>" + nguon(n) + "</span>" : "<span class='ngay2'>" + esc(ngayTh(n.Ngay)) + "</span>") + (n.NhanSuId ? qrNguoiHtml(n.NhanSuId, da.Id) : "") + "</div>" +   // 07/12: thẻ QR riêng
                (lh && lh.CoQuyen && window.SBCcSua ? "<small>" + SBCcSua.chipThieu(da.Id, lh, "NS") + "</small>" : "") + (trong ? "" : hDaQl) +
                "</div><div class='c2'><div class='cn-gio'>" + (n.GioVao || n.GioRa ? "<span class='o-gio" + (n.GioVao ? "" : " thieu") + "'>Giờ vào<b>" + esc(n.GioVao || "Chưa chấm") + "</b></span><span class='o-gio" + (n.GioRa ? "" : " thieu") + "'>Giờ ra<b>" + esc(n.GioRa || "Chưa chấm") + "</b></span>" : "<span class='o-gio ca2'>Không chấm vào / ra, chỉ khai sản lượng</span>") + "</div>" +
                "<div class='cn-cbs'>" + nhanCb(canhBao(n)) + viTriNut(n.ViTri, n.HoTen + " · " + ngayTh(n.Ngay)) +
                (n.DungChungMay ? "<span class='cn-cb tin' title='Chấm / khai trên điện thoại vừa dùng cho người khác (được phép). Xem tab Nhật ký.'>👥 Dùng chung máy</span>" : "") + "</div>" +   // 12/12 dùng chung điện thoại: chỉ hiển thị
                "</div><div class='c3'>" + (n.TuGhiNhan ? "<small class='cn-tgn'><i class='fa fa-circle-check'></i> <b>Đã tự vào bảng công</b> dù có cảnh báo — bấm «Duyệt» là đã xem; không đúng thì «Từ chối» để hoàn số.</small>" : "") /* TUGHINHAN-1612 */ + (thieuGio(n) ? "<small><b>Chưa có giờ công</b> — duyệt luôn thì tính 0 giờ.</small>" : "") +
                (/Bảng công đã có số quản lý nhập/.test(n.CanhBao || "") ? "<small>Duyệt sẽ cộng thêm số tự khai vào bảng công. Số quản lý nhập đã đủ thì bấm «Từ chối» bản này.</small>" : "") +
                dongDuyet("Đã kiểm tra", n.NguoiKiemTraTT || n.NguoiKiemTra, n.NgayKiemTra) + doiChieu(n.DoiChieu, false) +
                (n.Dong || []).map(function (x) {
                    // 09/12: data-goc = số người lao động tự khai (lần sửa trước đã lưu lịch sử thì lấy số gốc) → ô khác số khai tô màu, Duyệt tự ghi lịch sử
                    var ls = x.DaSua || [], goc = function (f, v) { for (var i = 0; i < ls.length; i++) if (ls[i].Truong === f) return ls[i].Cu == null ? "" : String(ls[i].Cu); return v != null ? String(v) : ""; };
                    var o = function (f, v, cls, nhan, ph, buoc) {
                        var g = goc(f, v), hv = v != null ? String(v) : "", khac = g !== hv;
                        return "<input type='number'" + (buoc ? " step='0.25'" : "") + " min='0' class='" + cls + (khac ? " cn-khac" : "") + "' aria-label='" + nhan + "' placeholder='" + esc(ph) + "' data-goc='" + esc(g) + "' title='" + esc(nhan + (khac || g !== "" ? " — người lao động khai: " + (g === "" ? "trống" : g) : "")) + "' value='" + esc(hv) + "'>";
                    };
                    var TEN = { TGian: "Giờ", OT_TGian: "Giờ OT", KLuong: "Sản lượng", OT_KLuong: "SL OT", CongViec: "Việc" };
                    return "<div class='cn-dk' data-dong='" + esc(x.Id) + "' data-cv='" + esc(x.CongViecId || "") + "'><span>" + esc(x.TenGoi || "Việc chưa chọn") + (x.TuDong ? " (tự tính giờ)" : "") + (x.PhatSinh ? "<span class='cn-ps' title='Việc ngoài danh sách được giao — người lao động đề xuất'>Phát sinh – đề xuất</span>" : "") + "</span>" +
                        o("TGian", x.TGian, "tg", "Giờ", "Giờ", 1) + o("KLuong", x.KLuong, "kl", "Sản lượng", x.DonViTinh || "SL") +
                        o("OT_TGian", x.OT_TGian, "otg", "Giờ OT", "Giờ OT", 1) + o("OT_KLuong", x.OT_KLuong, "okl", "Sản lượng OT", "SL OT") + "</div>" +
                        (ls.length ? "<small class='cn-dasua'><i class='fa fa-pen'></i> Đã sửa so với tự khai: " + ls.map(function (l) {
                            return esc((TEN[l.Truong] || l.Truong) + " " + (l.Cu == null ? "trống" : l.Cu) + " → " + (l.Moi == null ? "trống" : l.Moi) + (l.Nguoi ? " (" + l.Nguoi + (l.Luc ? " " + l.Luc.slice(11, 16) + " " + l.Luc.slice(8, 10) + "/" + l.Luc.slice(5, 7) : "") + ")" : ""));
                        }).join("; ") + "</small>" : "") +
                        // 06/12/2026: lý do phát sinh + «Không nhận» (xoá giờ / sản lượng dòng này → khi duyệt không ghi bảng công)
                        (x.PhatSinh ? "<div class='cn-psly' data-ps='" + esc(x.Id) + "'><span>" + (x.NoiDung ? "Lý do phát sinh: " + esc(x.NoiDung) : "<i>Không ghi lý do phát sinh</i>") + "</span>" +
                            "<button type='button' class='tk-bo' title='Không chấp nhận việc phát sinh: xoá giờ / sản lượng dòng này, duyệt ngày công không tính dòng này'>Không nhận</button></div>" : "") +
                        (Number(x.ChungTu) === 2 && !x.SoChungTu ? "<small class='canh'>⚠ " + esc(x.TenGoi || "Khoản") + ": bắt buộc chứng từ nhưng chưa đính kèm</small>" : "");
                }).join("") +
                // 05/12/2026: chứng từ người lao động gửi kèm tự khai (hoá đơn mua sắm, thuê mướn, phí…) — duyệt xong tự chuyển sang 📎 dòng chấm công
                ((n.Dong || []).some(function (x) { return x.SoChungTu; }) ? "<div class='nutd'><button type='button' class='cn-nut tk-ct' data-id='" + esc(n.Id) + "'><i class='fa fa-paperclip'></i> Xem chứng từ (" +
                    (n.Dong || []).reduce(function (t, x) { return t + (x.SoChungTu || 0); }, 0) + ")</button></div><div class='anh2 tk-ct-o'></div>" : "") +
                "</div>" + (n.SoAnh || n.CanhBao || (coSln && thieuGio(n)) ? "<div class='nutd'>" + (coSln && thieuGio(n) ? "<button type='button' class='cn-nut cn-nhapthay'><i class='fa fa-plus'></i> Nhập giờ công</button>" : "") +
                    (n.SoAnh || n.CanhBao ? "<button type='button' class='cn-nut tk-anh' data-id='" + esc(n.Id) + "'><i class='fa fa-camera'></i> Ảnh & vị trí" + (n.SoAnh ? " (" + n.SoAnh + ")" : "") + "</button>" : "") + "</div><div class='anh2 tk-anh-o'></div>" : "") + "</div>";
        }
        /* 16/12 DUYET-QL-1612 (chủ dự án «trong mỗi thành phần ghi thông tin tên dự án và người quản lý; có tên mình thì đánh dấu để dễ nhận biết»):
           chủ trì + người quản lý chấm công còn hiệu lực của dự án (lệnh duan → QuanLy, LaToi = người đang đăng nhập) */
        function dongDaQl() {
            var ql = da.QuanLy || [], vt = function (x) { return x.ChuTri ? "Chủ trì dự án" : x.UyQuyen ? "Được uỷ quyền quản lý chấm công" : "Quản lý chấm công"; };
            return "<div class='cn-daql'><i class='fa fa-hard-hat' aria-hidden='true'></i><span class='cn-daql__da' title='" + esc((da.MaDuAn || "") + " — " + (da.TenDuAn || "")) + "'>" + esc(da.MaDuAn || "") + (da.TenDuAn ? " · " + esc(ngan(da.TenDuAn, 48)) : "") + "</span>" +
                (da.QuanLy === undefined ? "" : "<span class='cn-daql__ql' aria-label='Người quản lý dự án'><i class='fa fa-user-tie' aria-hidden='true' title='Người quản lý'></i>" + (ql.length ? ql.map(function (x) {
                    return "<span class='cn-qlten" + (x.LaToi ? " toi" : "") + "' title='" + esc(vt(x) + (x.LaToi ? " — là bạn" : "")) + "'>" + (x.LaToi ? "<i class='fa fa-star' aria-hidden='true'></i>" : "") + esc(x.HoTen) + (x.LaToi ? " (bạn)" : "") + "</span>";
                }).join("") : "<span class='trong'>Chưa giao người quản lý chấm công</span>") + "</span>") + "</div>";   // máy chủ chưa có cột QuanLy → chỉ tên dự án
        }
        var hDaQl = dongDaQl();
        function nguon(n) { return { QR: "Thẻ QR", THAY: "Chấm thay", DIEM: "Điện thoại", TK: "Tài khoản" }[n.Nguon] || esc(n.Nguon || ""); }
        function ava(ten) { var t = String(ten || "").trim().split(/\s+/).pop() || "?"; return "<span class='cn-ava' aria-hidden='true'>" + esc(t.charAt(0).toUpperCase()) + "</span>"; }
        function theHoSo(k) {
            var ngay = ds.filter(function (n) { return !n.NhanSuId && cung(n.DangKyId, k.Id); }), t = k.NgayTao || "", h1 = k.HoSoCoSan;
            return "<div class='cn-the' data-dk='" + esc(k.Id) + "'><div class='hs1'><div class='dau2'>" + ava(k.HoTen) + "<b>" + esc(k.HoTen) + "</b><span class='nhan" + (k.TrangThai === 3 ? " tra" : "") + "'>" + (k.TrangThai === 3 ? "Đã trả lại sửa" : "Hồ sơ mới") + "</span></div>" +
                "<div class='cn-meta'><span><i class='fa fa-phone' aria-hidden='true'></i> " + esc(k.SDT) + zl(k.SDT) + "</span><span title='Số CCCD'><i class='fa fa-id-card' aria-hidden='true'></i> " + esc(k.CCCD) + "</span><span title='Lúc đăng ký'><i class='fa fa-clock' aria-hidden='true'></i> " + esc(t.slice(8, 10) + "/" + t.slice(5, 7) + " " + t.slice(11, 16)) + "</span>" + (k.ToTruong ? "<span title='Người phụ trách'><i class='fa fa-user-tie' aria-hidden='true'></i> " + esc(k.ToTruong) + "</span>" : "") + "</div>" + hDaQl +
                "<div class='cn-cbs'>" + (k.Lat == null ? nhanCb(["Đăng ký không có vị trí"]) : viTriNut({ Lat: k.Lat, Lon: k.Lon, KhoangCachM: k.KhoangCachM, DoChinhXacM: k.DoChinhXacM, Xa: k.KhoangCachM > (da.BanKinhM || 300) ? 1 : 0, Gio: t.slice(11, 16) }, k.HoTen + " · lúc đăng ký").replace("Lúc vào ca", "Lúc đăng ký")) + "</div>" +
                (k.TrangThai === 3 ? "<small title='Vẫn duyệt được luôn nếu thông tin đã đúng'><i class='fa fa-reply' aria-hidden='true'></i> Trả lại: " + esc(k.LyDo || "không ghi lý do") + (k.NguoiDuyet ? " (" + esc(k.NguoiDuyet) + esc(luc(k.NgayDuyet)) + ")" : "") + "</small>" : "") +
                // CCCD đã có hồ sơ (quản lý nhập tay sau lúc người này tự đăng ký) → duyệt sẽ ghép, không tạo trùng
                (h1 ? "<small title='" + esc("Trùng số CCCD" + (h1.NguoiTao ? ", " + h1.NguoiTao + " nhập" + luc(h1.NgayTao) : "") + ". Không tạo hồ sơ trùng.") + "'><i class='fa fa-link' aria-hidden='true'></i> Duyệt sẽ ghép vào hồ sơ có sẵn <b>" + esc(h1.MaNhanSu || "") + (String(h1.HoTen || "").toLowerCase() === String(k.HoTen || "").toLowerCase() ? "" : " · " + esc(h1.HoTen)) + "</b></small>" : "") +
                "</div><div class='hs2'>" + ngay.map(function (n) { return theNgay(n, true); }).join("") + (ngay.length ? "" : "<small>Chưa có ngày công nào.</small>") +
                "</div><div class='hs3'><div class='nutd'><button type='button' class='cn-nut dk-anh'><i class='fa fa-id-card'></i> Ảnh CCCD</button>" +
                (ktk ? "" : "<button type='button' class='cn-nut chinh dk-duyet'><i class='fa fa-check'></i> Duyệt hồ sơ" + (ngay.length ? " + " + ngay.length + " ngày" : "") + "</button>") + "</div>" +
                (ktk ? "" : "<details class='khac'><summary>Sửa thông tin · trả lại · từ chối</summary>" + lhNut(da.Id, k, "DK") +
                    "<label style='display:block;font-size:13px'>Họ tên<input class='o dk-ten' style='height:41px' value='" + esc(k.HoTen) + "'></label>" +
                    "<div class='nutd'><button type='button' class='cn-nut dk-tralai'><i class='fa fa-reply'></i> Trả lại sửa</button><button type='button' class='cn-nut do dk-tuchoi'><i class='fa fa-ban'></i> Không cho tham gia</button></div>" +
                    "<small>Người đăng ký thấy lý do khi quét mã. «Không cho tham gia» sẽ huỷ công tạm tính.</small></details>") + "</div><div class='anh2 dk-anh-o'></div></div>";
        }
        function cung(a, b) { return String(a || "").toLowerCase() === String(b || "").toLowerCase(); }
        var le = ds.filter(function (n) { return n.NhanSuId || !dk.some(function (k) { return cung(k.Id, n.DangKyId); }); }), can = le.filter(function (n) { return mucLech(n) > 0; }).length, thuong = le.length - can;
        var h = huongDan("duyet") + dxHtml() + "<div class='cn-dl-dau'>" + (st.ds.some(function (x) { return (x.Khoi || "CHUAXAC") !== (st.ds[0].Khoi || "CHUAXAC"); }) ? khoiBar() : "") + "<span class='tom'>" +
            [dk.length ? "<b>" + dk.length + " hồ sơ mới</b>" : "", can ? "<b>" + can + " ngày có cảnh báo</b>" : "", thuong ? thuong + " ngày bình thường (đã tích sẵn)" : ""].filter(Boolean).join(" · ") + "</span>" +
            (coSln ? "<button type='button' class='cn-nut cn-nhapthay' title='Người chưa tự khai → bạn nhập thay'><i class='fa fa-plus'></i> Nhập thay</button>" : "") +
            (dk.length > 1 && !ktk ? "<button type='button' class='cn-nut dk-het dk-duyet'><i class='fa fa-check-double'></i> Duyệt cả " + dk.length + " hồ sơ</button>" : "") + "</div>" +
            (dk.length || le.length ? "<div class='cn-dl'>" + dk.map(theHoSo).join("") + le.map(function (n) { return theNgay(n); }).join("") + "</div>" : "<div class='cn-rong'>Không có bản tự chấm / tự khai nào chờ kiểm tra.</div>") + hDc;
        than.innerHTML = h; ganHuongDan(than); ganKhoi(than); ganDx(than); ganViTri(than); xepDeu(than.querySelector(".cn-dl"));
        var bHet = than.querySelector(".dk-het"); if (bHet) bHet.onclick = function () { duyetHoSo(dk.map(function (k) { return k.Id; }), []); };
        than.querySelectorAll(".dk-td").forEach(function (b) { b.onclick = function () { moTraoDoi({ nhanSuId: b.dataset.id || null, dangKyId: b.dataset.dk, hoTen: b.dataset.ten, trangThai: 8 }); }; });
        than.querySelectorAll(".dk-mo2").forEach(function (b) { b.onclick = function () {
            hoi("Mở lại cho " + esc(b.dataset.ten) + " tiếp tục làm việc và chấm công?", "Mở lại").then(function (co) {
                if (!co) return;
                api("dk-mo", { DuAnId: st.el.querySelector(".da").value, NhanSuId: b.dataset.id || null, Id: b.dataset.dk }).then(function () { thongBao("Đã mở lại " + b.dataset.ten + "."); napDuAn(); taiLai(); }, function (m) { thongBao(m, true); });
            });
        }; });
        than.querySelectorAll(".cn-the[data-ng] input[type=checkbox]").forEach(function (cb) {
            cb.onchange = function () { st.boChon = st.boChon || {}; if (cb.checked) { st.chon[cb.dataset.id] = 1; delete st.boChon[cb.dataset.id]; } else { delete st.chon[cb.dataset.id]; st.boChon[cb.dataset.id] = 1; } cb.closest(".cn-the").classList.toggle("chon", cb.checked); veChan(); };
        });
        than.querySelectorAll(".tk-bo").forEach(function (b) { b.onclick = function () {   // 06/12/2026: không nhận / nhận lại dòng phát sinh
            var r = than.querySelector(".cn-dk[data-dong='" + b.closest(".cn-psly").dataset.ps + "']"); if (!r) return;
            var bo = !r.classList.contains("cn-bo"); r.classList.toggle("cn-bo", bo); b.textContent = bo ? "Nhận lại" : "Không nhận";
            r.querySelectorAll("input").forEach(function (i) { if (bo) { i.dataset.goc = i.value; i.value = ""; } else i.value = i.dataset.goc || ""; i.disabled = bo; });
        }; });
        than.querySelectorAll(".tk-ct").forEach(function (b) { b.onclick = function () {
            var o = b.closest(".cn-the").querySelector(".tk-ct-o"); b.disabled = true;
            api("tk-ct", { DuAnId: st.el.querySelector(".da").value, NgayId: b.dataset.id }).then(function (ds) {
                o.style.flexDirection = "column";
                o.innerHTML = (ds || []).map(function (f) {
                    var url = "data:" + (f.Loai || "application/octet-stream") + ";base64," + f.Data, anh = /^image\//.test(f.Loai || "");
                    return "<div style='border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px'><small><b>" + esc(f.CongViec || "Chứng từ") + "</b> · " + esc(f.Ten) + "</small>" +
                        (anh ? "<a href='" + url + "' download='" + esc(f.Ten) + "'><img alt='" + esc(f.Ten) + "' src='" + url + "' style='width:100%;max-height:320px;object-fit:contain;margin-top:4px'></a>"
                             : "<small><a href='" + url + "' download='" + esc(f.Ten) + "'>Tải tệp PDF</a></small>") + "</div>";
                }).join("") || "<small>Không có chứng từ.</small>";
            }, function (m) { b.disabled = false; thongBao(m, true); });
        }; });
        than.querySelectorAll(".tk-anh").forEach(function (b) { b.onclick = function () {
            var o = b.closest(".cn-the").querySelector(".tk-anh-o"); b.disabled = true;
            api("anh-ngay", { DuAnId: st.el.querySelector(".da").value, Id: b.dataset.id }).then(function (ds) {
                o.style.flexDirection = "column";
                o.innerHTML = (ds || []).map(function (l) {
                    return "<div style='border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px'>" +
                        "<small><b>" + (l.Loai === "RA" ? "Ra ca" : "Vào ca") + " " + esc(l.Gio) + "</b>" + (l.LucGui ? " · gửi lên lúc " + esc(l.LucGui.slice(11, 16)) + " " + esc(l.LucGui.slice(8, 10) + "/" + l.LucGui.slice(5, 7)) : "") +
                        (l.HopLe ? " · <span style='color:var(--color-success-text,#1f9d55)'>hợp lệ</span>" : "") + "</small>" +
                        (l.Lat != null ? "<small><a target='_blank' rel='noopener' href='https://www.google.com/maps?q=" + l.Lat + "," + l.Lon + "'>Vị trí trên Google Maps</a>" + (l.DoChinhXacM != null ? " ±" + l.DoChinhXacM + " m" : "") + (l.KhoangCachM != null ? " · cách công trường " + so(l.KhoangCachM) + " m" : "") + "</small>" : "<small class='canh'>Không có vị trí</small>") +
                        (l.CanhBao ? "<small class='canh'>⚑ " + esc(l.CanhBao) + "</small>" : "") +
                        (l.B64 ? "<img alt='Ảnh chụp lúc " + (l.Loai === "RA" ? "ra" : "vào") + " ca' src='data:image/jpeg;base64," + l.B64 + "' style='width:100%;max-height:260px;margin-top:4px'>" : "<small class='canh'>Không có ảnh chụp</small>") + "</div>";
                }).join("") || "<small>Không có lượt chấm nào.</small>";
            }, function (m) { b.disabled = false; thongBao(m, true); });
        }; });
        than.querySelectorAll(".cn-the[data-dk]").forEach(function (o) {
            var id = o.dataset.dk;
            o.querySelector(".dk-anh").onclick = function () {
                var b = this; b.disabled = true;
                api("dk-anh", { DuAnId: st.el.querySelector(".da").value, Id: id }).then(function (a) {
                    o.querySelector(".dk-anh-o").innerHTML = (a || []).map(function (x) { return "<img alt='" + (x.Loai === "CCCD" ? "Ảnh CCCD" : "Ảnh chân dung") + "' src='data:image/jpeg;base64," + x.B64 + "'>"; }).join("") || "<small>Không có ảnh.</small>";
                }, function (m) { b.disabled = false; thongBao(m, true); });
            };
            if (ktk) return;
            o.querySelector(".dk-duyet").onclick = function () { duyetHoSo([id], []); };
            o.querySelector(".dk-tralai").onclick = function () {
                nhap("Trả lại để người đăng ký SỬA (họ thấy lý do khi quét mã). Cần sửa gì?", "Ảnh CCCD mờ, chụp lại", "Trả lại sửa").then(function (ly) {
                if (ly !== null) api("dk-tuchoi", { DuAnId: st.el.querySelector(".da").value, Id: id, LyDo: ly, Kieu: "SUA" }).then(function () { thongBao("Đã trả lại — người đăng ký sẽ thấy lý do khi quét mã."); napDuAn(); taiLai(); }, function (m) { thongBao(m, true); }); });
            };
            o.querySelector(".dk-tuchoi").onclick = function () {
                nhap("KHÔNG cho tham gia (đăng ký ảo / sai người) — huỷ công / sản lượng tạm tính; người đăng ký quét mã sẽ thấy lý do. Lý do:", "Không đúng người", "Không cho tham gia", true).then(function (ly) {
                if (ly !== null) api("dk-tuchoi", { DuAnId: st.el.querySelector(".da").value, Id: id, LyDo: ly, Kieu: "KHONG" }).then(function () { thongBao("Đã từ chối tham gia và huỷ dữ liệu."); napDuAn(); taiLai(); }, function (m) { thongBao(m, true); }); });
            };
        });
        veChan();
    }
    function suaDuyet(tap) {   // giờ / sản lượng người duyệt sửa trên các dòng đã chọn (tap: đúng các ngày này)
        var sua = [];
        st.el.querySelectorAll(".cn-the[data-ng]").forEach(function (o) {
            if (tap ? tap.indexOf(o.dataset.ng) < 0 : !st.chon[o.dataset.ng]) return;
            o.querySelectorAll(".cn-dk").forEach(function (r) {
                var v = function (c) { var x = r.querySelector(c).value; return x === "" ? null : +x; };
                sua.push({ Id: r.dataset.dong, CongViecId: r.dataset.cv || null, TGian: v(".tg"), KLuong: v(".kl"), OT_TGian: v(".otg"), OT_KLuong: v(".okl") });
            });
        });
        return sua;
    }
    /* 16/12 — duyệt hồ sơ (và ngày công) trong một lần bấm, KHÔNG chặn vì cảnh báo, chỉ hỏi lại:
       (1) lưu số người quản lý vừa sửa + duyệt ngày của người đã có hồ sơ → (2) duyệt hồ sơ từng người (ghép nếu trùng CCCD; máy chủ trả «CẢNH BÁO: …» thì hỏi «Vẫn duyệt») → (3) duyệt nốt ngày đã tích còn chờ */
    function duyetHoSo(dkIds, ngIds) {
        var da = st.el.querySelector(".da").value, ten = {}, thieu = [], loi = [], kq = { hs: 0, ng: 0 };
        dkIds.forEach(function (id) {
            var k = (st.dk || []).filter(function (x) { return String(x.Id).toLowerCase() === String(id).toLowerCase(); })[0] || {}, o = st.el.querySelector(".cn-the[data-dk='" + id + "'] .dk-ten");
            ten[id] = (o && o.value.trim()) || k.HoTen || "";
        });
        var trong = (st.ds || []).filter(function (n) { return !n.NhanSuId && dkIds.some(function (d) { return String(d).toLowerCase() === String(n.DangKyId).toLowerCase(); }); });
        var tatNg = ngIds.concat(trong.map(function (n) { return n.Id; })).filter(function (x, i, a) { return a.indexOf(x) === i; }), sua = suaDuyet(tatNg);
        (st.ds || []).filter(function (n) { return tatNg.indexOf(n.Id) >= 0; }).forEach(function (n) {
            var c = canhBao(n); if (n.ViTri && n.ViTri.Xa) c.push("Xa điểm thi công " + km(n.ViTri.KhoangCachM));
            if (thieuGio(n)) c = c.filter(function (x) { return x !== "Thiếu giờ ra"; }).concat(ngIds.indexOf(n.Id) >= 0 ? "thiếu giờ ra, tính 0 giờ" : "thiếu giờ ra, giữ lại chờ nhập giờ");
            if (c.length) thieu.push("• " + n.HoTen + " " + ngayTh(n.Ngay) + ": " + c.join("; "));
        });
        var cau = "Duyệt " + [dkIds.length ? (dkIds.length === 1 ? "hồ sơ «" + ten[dkIds[0]] + "»" : dkIds.length + " hồ sơ") : "", tatNg.length ? tatNg.length + " ngày công" : ""].filter(Boolean).join(" và ") + "?" +
            (thieu.length ? "\n\nCảnh báo:\n" + thieu.slice(0, 8).join("\n") + (thieu.length > 8 ? "\n… và " + (thieu.length - 8) + " ngày khác" : "") : "");
        return hoi(cau, thieu.length ? "Vẫn duyệt" : "Duyệt").then(function (co) {
            if (!co || !st) return;
            st.el.querySelectorAll(".cn-chan button,.dk-duyet").forEach(function (b) { b.disabled = true; });
            var b1 = tatNg.length && (sua.length || tatNg.length > trong.length), b3 = dkIds.length && ngIds.length;
            var suaMap = {}; tatNg.forEach(function (x) { suaMap[x] = suaDuyet([x]); });   // chụp số đã sửa trước khi chạy (danh sách có thể vẽ lại giữa chừng)
            var tt = tienTrinh("Đang duyệt " + [dkIds.length ? dkIds.length + " hồ sơ" : "", tatNg.length ? tatNg.length + " ngày công" : ""].filter(Boolean).join(", "), (b1 ? tatNg.length : 0) + dkIds.length + (b3 ? ngIds.length : 0), "bước"), thuTu = 0;
            var goi = function (l, d) { return new Promise(function (ok, ko) { api(l, d).then(ok, function (m) { ko(String(m)); }); }); };
            var motHs = function (id, cho) {
                if (!cho) thuTu++;
                tt.viec("Hồ sơ " + (dkIds.length > 1 ? thuTu + " / " + dkIds.length + ": " : "") + ten[id] + "…");
                return goi("dk-duyet", { DuAnId: da, Id: id, HoTen: ten[id], ChoPhep: cho ? 1 : 0 }).then(function (r) { kq.hs++; kq.ng += r.SoNgay || 0; kq.ghep = r.GhepVao; kq.cho = (kq.cho || 0) + (r.SoNgayCho || 0); }, function (m) {
                    if (cho || !/^CẢNH BÁO:/.test(m)) { loi.push(ten[id] + ": " + m); return; }
                    return hoi(ten[id] + "\n\n" + m, "Vẫn duyệt").then(function (c2) { if (c2) return motHs(id, true); });
                });
            };
            return (b1 ? chayTheoDot({ da: da, lenh: "tk-duyet", ids: tatNg, sua: function (ds) { return [].concat.apply([], ds.map(function (x) { return suaMap[x]; })); }, tt: tt, nhan: dkIds.length ? "Lưu số ngày công" : "Ngày công" })
                .then(function (r) { kq.ng += r.SoDuyet; if (r.loi.length) { loi = loi.concat(r.loi); if (dkIds.length) throw null; } }) : Promise.resolve())   // số vừa sửa chưa lưu được thì không duyệt hồ sơ tiếp (sẽ ghi số cũ)
                .then(function () { return dkIds.reduce(function (p, id) { return p.then(function () { return motHs(id); }).then(function () { tt.them(1); }); }, Promise.resolve()); })
                .then(function () { if (b3) return chayTheoDot({ da: da, lenh: "tk-duyet", ids: ngIds, tt: tt, boQuaLoi: /Chưa chọn bản ghi/ }).then(function (r) { kq.ng += r.SoDuyet; kq.cho = Math.max(0, (kq.cho || 0) - r.SoDuyet); loi = loi.concat(r.loi); }); })
                .then(null, function (m) { if (m) loi.push(String(m.message || m)); })
                .then(function () {
                    if (window.SBHieuUng && (kq.hs || kq.ng) && !loi.length) SBHieuUng.rung("ok");
                    if (!loi.length && !kq.hs && !kq.ng && !kq.cho) tt.dong();   // người duyệt chọn «Không» ở câu hỏi
                    else tt.xong((kq.hs || kq.ng ? "Đã duyệt " + [kq.hs ? kq.hs + " hồ sơ" + (kq.hs === 1 && kq.ghep ? " (ghép vào " + kq.ghep + ")" : "") : "", kq.ng + " ngày công"].filter(Boolean).join(", ") + (kq.cho ? ", còn " + kq.cho + " ngày chờ nhập giờ / xem lại" : "") + "." : ""), loi);
                    if (st) { st.chon = {}; napDuAn(); taiLai(); }
                });
        });
    }
    function duyet(lenh, lyDo) {
        var ids = chonIds(); if (!ids.length) return;
        // 16/12: có ngày của người chưa duyệt hồ sơ, hoặc ngày có cảnh báo → một lần hỏi nêu cảnh báo rồi duyệt luôn
        if (lenh === "tk-duyet" && !(_duan && _duan.KhongTaiKhoan)) {
            var chonN = (st.ds || []).filter(function (n) { return ids.indexOf(n.Id) >= 0; }), hs = [];
            chonN.forEach(function (n) { if (!n.NhanSuId && n.DangKyId && hs.indexOf(n.DangKyId) < 0) hs.push(n.DangKyId); });
            if (hs.length || chonN.some(function (n) { return canhBao(n).length || thieuGio(n) || (n.ViTri && n.ViTri.Xa); })) { duyetHoSo(hs, ids); return; }
        }
        var ly = lyDo == null ? null : lyDo;
        if (lenh === "tk-tuchoi" && lyDo == null) { nhap("Từ chối " + ids.length + " bản tự chấm / tự khai. Lý do:", "Không đúng thực tế", "Từ chối", true).then(function (x) { if (x !== null) duyet(lenh, x); }); return; }
        var hetCho = (st.ds || []).filter(function (x) { return x.NhanSuId; }).every(function (x) { return ids.indexOf(String(x.Id)) >= 0 || ids.indexOf(x.Id) >= 0; });
        var daId = st.el.querySelector(".da").value, suaMap = {}, la = lenh === "tk-duyet";
        if (la) ids.forEach(function (x) { suaMap[x] = suaDuyet([x]); });
        st.el.querySelectorAll(".cn-chan button,.dk-duyet").forEach(function (b) { b.disabled = true; });
        var tt = tienTrinh((la ? "Đang duyệt " : "Đang từ chối ") + ids.length + " ngày công", ids.length, "ngày");
        chayTheoDot({ da: daId, lenh: lenh, ids: ids, ly: ly, tt: tt, sua: la ? function (ds) { return [].concat.apply([], ds.map(function (x) { return suaMap[x]; })); } : null }).then(function (r) {
            // 09/12: hiệu ứng vi mô — duyệt hết hàng chờ của dự án → pháo giấy, còn lại → rung xác nhận
            var mung = false;
            if (window.SBHieuUng && la && !r.loi.length && (r.SoDuyet || r.SoKiemTra)) { mung = hetCho && SBHieuUng.mung("donsach", "Đã duyệt hết — không còn ngày công chờ duyệt.", { khoa: "tk." + daId }); if (!mung) SBHieuUng.rung("ok"); }   // 10/12: dọn sạch hàng chờ → mừng
            tt.xong(r.SoKiemTra ? "Đã kiểm tra " + r.SoKiemTra + " ngày công." : r.SoDuyet || r.SoBoQua || !r.loi.length ? (la ? "Đã duyệt " : "Đã từ chối ") + r.SoDuyet + " ngày công" + (r.SoBoQua ? " (" + r.SoBoQua + " của nhân sự mới — duyệt hồ sơ trước)" : "") + "." : "", r.loi);
            if (st) { st.chon = {}; napDuAn(); taiLai(); }
        });
    }
    // in mã điểm để dán tại điểm thi công: A4 (dán tường / bảng tin) hoặc A5 (dán cửa, cột, bàn điểm danh)
    function inDiem(kho, daX, tokX, nhieu) {
        var da = daX || duAn() || {}, tok = tokX || (st.diem && st.diem.Token); if (!tok && !nhieu) return;
        var a5 = kho === "A5", url = location.origin + "/ChamCongNhanVien/Qr?d=" + tok;
        var hanCua = function (d0, t0) { return d0 && d0.Token === t0 && (d0.HetHan || d0.HieuLucTu) ? d0 : st && st.diem && st.diem.Token === t0 ? st.diem : null; };   // 06/12: thời hạn in kèm mã
        var html = "<!DOCTYPE html><html><head><meta charset='utf-8'><title>Mã chấm công " + esc(da.MaDuAn || "") + " (" + (a5 ? "A5" : "A4") + ")</title><style>@page{size:" + (a5 ? "A5" : "A4") + ";margin:" + (a5 ? "10mm" : "15mm") + "}" +
            "body{margin:0;font-family:Arial,sans-serif;text-align:center;color:var(--text-main, #222)}" +
            "h1{font-size:" + (a5 ? "20pt" : "28pt") + ";margin:" + (a5 ? "4mm 0 2mm" : "10mm 0 4mm") + "}h2{font-size:" + (a5 ? "12pt" : "15pt") + ";font-weight:normal;margin:0 0 " + (a5 ? "4mm" : "8mm") + "}" +
            ".q svg{width:" + (a5 ? "85mm" : "120mm") + ";height:" + (a5 ? "85mm" : "120mm") + "}ol{text-align:left;font-size:" + (a5 ? "10.5pt" : "13pt") + ";line-height:1.5;max-width:" + (a5 ? "110mm" : "150mm") + ";margin:" + (a5 ? "4mm" : "8mm") + " auto 0}" +
            ".lk{font-size:" + (a5 ? "8pt" : "9pt") + ";color:#666;margin-top:3mm;word-break:break-all}.hh{font-size:" + (a5 ? "11pt" : "13pt") + ";font-weight:bold;margin-top:4mm}</style></head><body>" +
            (nhieu || []).concat(nhieu ? [] : [{ da: da, tok: tok }]).map(function (x, i) {
                var u = location.origin + "/ChamCongNhanVien/Qr?d=" + x.tok;
                return "<section style='" + (i ? "page-break-before:always;break-before:page" : "") + "'><h1>QUÉT ĐỂ CHẤM CÔNG</h1><h2>" + esc(x.da.TenDuAn || "") + " · " + esc(x.da.MaDuAn || "") + "</h2><div class='q'>" + qrSvg(u) + "</div>" +
            "<ol><li>Mở camera điện thoại, quét mã.</li><li>Lần đầu: nhập số điện thoại + 4 số cuối CCCD, xác nhận và chụp ảnh chân dung. Người mới: bấm «Đăng ký nhân sự mới».</li>" +
            "<li>Các lần sau: quét mã → bấm Vào ca / Ra ca → khai kết quả làm việc.</li></ol>" + hanIn(hanCua(x.da, x.tok)) + "<div class='lk'>" + esc(u) + "</div></section>";
            }).join("") +
            "<script>window.onload=function(){setTimeout(function(){window.print()},300)}<\/script></body></html>";
        var w = window.open("", "_blank"); if (w) { w.document.open(); w.document.write(html); w.document.close(); }
    }
    function hanIn(x) {   // 06/12: dòng thời hạn trên mã / thẻ in
        if (!x || (!x.HetHan && !x.HieuLucTu)) return "";
        return "<div class='hh'>" + (x.HieuLucTu ? "Hiệu lực từ " + ngayVN(x.HieuLucTu) + (x.HetHan ? " đến hết " + ngayVN(x.HetHan) : "") : "Hiệu lực đến hết ngày " + ngayVN(x.HetHan)) + "</div>";
    }
    function hanChuAnh(x) { return !x || (!x.HetHan && !x.HieuLucTu) ? "" : (x.HieuLucTu ? "Hiệu lực " + ngayVN(x.HieuLucTu) + (x.HetHan ? " – " + ngayVN(x.HetHan) : "") : "Hiệu lực đến hết " + ngayVN(x.HetHan)); }
    function chonIds() { return Object.keys(st.chon); }
    // quyền theo PHÂN QUYỀN CHỨC NĂNG «Chấm công lao động» (máy chủ kiểm lại): 2 = chấm hộ / điểm danh / thẻ, 4 = duyệt
    var NUT_CAPNHAT = ".cn-suagio,.dd-suagio,.cn-ddxoa,.dd-xoa,.dd-suacong,.dd-hlb,.cn-ot,.cn-du,.cn-quetthe,.cn-anhtt,.cn-ly,.lh-ho,.cn-1,.cn-vao,.cn-ra,.cn-luu,.cn-dat,.cn-tt,.cn-cap,.cn-caplai,.cn-thuhoi,.cn-go,.cn-doidiem,.cn-vt,.cn-hanthe", NUT_DUYET = ".cn-duyet,.cn-tuchoi,.dk-duyet,.dk-tuchoi,.dk-tralai,.dk-mo2";
    // 07/12 nguyên tắc chung «ai có quyền gì chỉ hiện chức năng đó»: nút không có quyền → ẨN hẳn (trước chỉ làm mờ + báo khi trỏ chuột); máy chủ vẫn kiểm lại
    function khoaTheoQuyen() {
        if (!st) return;
        var da0 = duAn(), q = (da0 ? da0.Quyen : (_duan && _duan.Quyen)) || 0;
        if (!(q & 2)) st.el.querySelectorAll(NUT_CAPNHAT).forEach(function (b) { b.disabled = true; b.classList.add("cn-anq"); });
        if (!(q & 4)) st.el.querySelectorAll(NUT_DUYET).forEach(function (b) { b.disabled = true; b.classList.add("cn-anq"); });
        // «Chọn tất cả» chỉ để thao tác hàng loạt — thanh dưới không còn nút thao tác nào thì ẩn luôn
        var ch = st.el.querySelector(".cn-chan"), tc = ch && ch.querySelector(".cn-tatca");
        if (tc) tc.classList.toggle("cn-anq", !ch.querySelector("button:not(.cn-anq):not(.cn-tatca):not(.cn-in):not(.cn-tai)"));
    }
    // 07/12: tab chỉ để thao tác chấm hộ (Điểm danh, Vào / ra) ẩn khi dự án đang chọn không có quyền chấm hộ (bit 2); xem số dùng «Tổng quan»
    function tabTheoQuyen() {
        if (!st || !_duan || !(_duan.DuAn || []).length) return;
        var da0 = duAn(), q = (da0 ? da0.Quyen : _duan.Quyen) || 0, khong = !(q & 2);
        ["dd", "ho"].forEach(function (t) { var b = st.el.querySelector(".cn-tab button[data-tab=" + t + "]"); if (b) b.classList.toggle("cn-anq", khong); });
        var bs = st.el.querySelector(".cn-sln"); if (bs) bs.classList.toggle("cn-anq", khong || !!_duan.KhongTaiKhoan || !!CFG);   // Nhập nhanh sản lượng cần tài khoản + quyền nhập (máy chủ kiểm lại bằng fn_CL_SL_Quyen)
        if (khong && (st.tab === "dd" || st.tab === "ho")) st.tab = "tq";
    }
    function veChan() { veChan0(); khoaTheoQuyen(); }
    function veChan0() {
        var ch = st.el.querySelector(".cn-chan"), n = chonIds().length, ds = locDs(), h;
        ch.style.display = st.tab === "dd" && st.ddBang ? "none" : "";   // 10/12: bảng tháng điểm danh ẩn thanh Lưu
        var tatCa = ds.length && ds.every(function (x) { return st.chon[khoa(x)]; });
        ch.classList.toggle("deu", st.tab === "dd" || st.tab === "duyet" || st.tab === "the" || st.tab === "tq");
        ch.classList.remove("phai");
        ch.classList.toggle("ma", st.tab === "ma");   // 06/12: ma — điện thoại: chữ một hàng, nút «In mã» một hàng riêng đủ rộng (không tràn chữ); máy tính giữ một hàng   // 04/12: tq — chữ hậu kiểm 1 hàng riêng, nút chia đều (không đè nút)
        ch.classList.toggle("ba", st.tab === "the");
        ch.classList.toggle("nam", st.tab === "dd" && !!st.dd && !n);   // 07/12 Đợt 2: 5 nút (thêm «Ảnh» tập thể) → điện thoại 2 hàng 3 + 2, cao 48px
        if (st.tab === "dd" && st.dd) {
            var doi = st.dd.ds.filter(function (x) { return ddDoi(x.Id); }).length;
            ch.innerHTML = "<span class='dem'>" + (n ? "Đã chọn " + n + " — đặt trạng thái:" : "Chạm ô trạng thái để đổi; chọn nhiều người / cả tổ để đặt một lần.") + "</span>" +
                (n ? ["CM", "M", "V", "P", "NN"].map(function (t) { return "<button type='button' class='cn-nut cn-dat' data-tt='" + t + "'>" + TT_TEN[t] + "</button>"; }).join("")
                   : "<button type='button' class='cn-nut cn-tatca'>" + (st.to ? "Chọn cả tổ" : "Chọn hết") + "</button>" +
                   "<button type='button' class='cn-nut cn-quetthe' title='Mở camera, quét liên tục thẻ QR người lao động — mỗi thẻ quét được = có mặt'><i class='fa fa-qrcode'></i> Quét thẻ</button>" +
                   "<button type='button' class='cn-nut cn-du' title='Một chạm: mọi người chưa đánh vắng / phép / ½ ngày / muộn = đủ công, rồi lưu luôn'><i class='fa fa-check-double'></i> Đủ công</button>" +
                   "<button type='button' class='cn-nut cn-anhtt' title='Ảnh tập thể: chụp một ảnh cả tổ làm minh chứng điểm danh — tự đóng dấu giờ máy chủ + GPS + dự án, lưu vào Nhật ký'><i class='fa fa-camera'></i> Ảnh tập thể</button>" +
                   "<button type='button' class='cn-nut cn-noi' title='Nói để điểm danh: «Hoa vắng, Nam muộn, Tuấn tăng ca 2 tiếng, còn lại đủ công» — xem trước rồi Xác nhận'><i class='fa fa-microphone'></i> Nói</button>") +
                "<button type='button' class='cn-nut chinh cn-luu'><i class='fa fa-save'></i> Lưu" + (doi || !st.dd.daLuu ? " (" + (st.dd.daLuu ? doi : st.dd.ds.length) + ")" : "") + "</button>";
            ch.querySelectorAll(".cn-dat").forEach(function (b) { b.onclick = function () { chonIds().forEach(function (id) { st.dd.tt[id] = b.dataset.tt; }); st.chon = {}; veDs(); }; });
            var bt = ch.querySelector(".cn-tatca"); if (bt) bt.onclick = function () { ds.forEach(function (x) { st.chon[x.Id] = 1; }); veDs(); };
            ch.querySelector(".cn-luu").onclick = luuDiemDanh;
            var bdu = ch.querySelector(".cn-du"); if (bdu) bdu.onclick = chamDuTatCa;
            var bq = ch.querySelector(".cn-quetthe"); if (bq) bq.onclick = quetTheDd;
            var ba = ch.querySelector(".cn-anhtt"); if (ba) ba.onclick = anhTapThe;   // 07/12 Đợt 2
            var bn = ch.querySelector(".cn-noi"); if (bn) bn.onclick = noiDiemDanh;   // 07/12 Đợt 3
            return;
        }
        if (st.tab === "tq") {
            var q7 = ((((duAn() || {}).Quyen) || 0) & 4) > 0 && !(_duan && _duan.KhongTaiKhoan);   // quyền Duyệt (tài khoản)
            ch.innerHTML = "<span class='dem'>Hậu kiểm chạy bất cứ lúc nào (tự chạy mỗi giờ): gắn cờ ca thiếu check-out (hôm nay: sau giờ hết ca + 60 phút), tổng hợp công</span>" +
                (q7 ? "<button type='button' class='cn-nut cn-hk' title='Chạy hậu kiểm ngày đang chọn ngay (bình thường tự chạy cuối ngày)'><i class='fa fa-clipboard-check'></i> Hậu kiểm ngay</button>" : "") +
                "<button type='button' class='cn-nut cn-tai'><i class='fa fa-rotate'></i> Tải lại</button>";
            ch.querySelector(".cn-tai").onclick = taiLai;
            var hk = ch.querySelector(".cn-hk"); if (hk) hk.onclick = function () {
                hk.disabled = true;
                api("hau-kiem", { DuAnId: st.el.querySelector(".da").value, Ngay: st.el.querySelector(".ngay").value }).then(function (r) {
                    thongBao("Hậu kiểm " + ngayVN(r.Ngay) + ": " + (r.DaXetThieuRa ? r.SoThieuRa + " ca thiếu check-out (đã gắn cờ, báo quản lý)" : "chưa xét thiếu check-out (hôm nay xét từ " + r.XetThieuTuLuc + ")") + ", " + r.SoTongHop + " ngày được tổng hợp công."); napDuAn(); taiLai();
                }, function (m) { hk.disabled = false; thongBao(m, true); });
            };
            return;
        }
        if (st.tab === "chot") return veChanChot(ch);
        if (st.tab === "pq") { ch.innerHTML = "<span class='dem'>" + st.ds.length + " người được phân công</span><button type='button' class='cn-nut cn-tai'><i class='fa fa-rotate'></i> Tải lại</button>"; ch.querySelector(".cn-tai").onclick = taiLai; return; }
        if (st.tab === "ma") {
            var coMa = ds.filter(function (x) { return x.Token; }), coNguoi = coMa.filter(function (x) { return x.SoNguoi > 0; });
            ch.innerHTML = "<span class='dem'>" + ds.length + " dự án · mã tự phát sinh khi có dự án</span>" +
                "<button type='button' class='cn-nut cn-inall' data-kho='A4'" + (coNguoi.length ? "" : " disabled") + " title='In mã " + coNguoi.length + " dự án đang có nhân lực, mỗi dự án 1 trang'><i class='fa fa-print'></i> In mã " + coNguoi.length + " dự án có nhân lực</button>";
            ch.querySelector(".cn-inall").onclick = function () { inDiem("A4", null, null, coNguoi.map(function (x) { return { da: x, tok: x.Token }; })); };
            return;
        }
        if (st.tab === "duyet") {
            // 16/12: mọi ngày trên màn đều chọn / duyệt được (kể cả người chưa duyệt hồ sơ — duyệt ngày là duyệt luôn hồ sơ)
            var coThe = ds, tatCa2 = coThe.length && coThe.every(function (x) { return st.chon[x.Id]; });
            var ktk = !!(_duan && _duan.KhongTaiKhoan);   // quản lý không tài khoản: chỉ xác nhận ĐÃ KIỂM TRA, người có tài khoản duyệt
            ch.classList.add("phai");
            ch.innerHTML = "<span class='dem'>" + (n ? "Đã chọn " + n + " / " + coThe.length + " ngày" : coThe.length ? coThe.length + " ngày chờ duyệt — chọn ngày rồi bấm Duyệt" : "Không còn ngày nào chờ duyệt") + "</span>" +
                "<button type='button' class='cn-nut cn-tatca'" + (coThe.length ? "" : " disabled") + ">" + (tatCa2 ? "Bỏ chọn" : "Chọn tất cả") + "</button>" +
                (ktk ? "" : "<button type='button' class='cn-nut do cn-tuchoi'" + (n ? "" : " disabled") + "><i class='fa fa-ban'></i> Từ chối</button>") +
                "<button type='button' class='cn-nut chinh cn-duyet'" + (n ? "" : " disabled") + "><i class='fa fa-check'></i> " + (ktk ? "Đã kiểm tra" : "Duyệt") + (n ? " (" + n + ")" : "") + "</button>";
            ch.querySelector(".cn-tatca").onclick = function () { st.boChon = st.boChon || {}; if (tatCa2) coThe.forEach(function (x) { delete st.chon[x.Id]; st.boChon[x.Id] = 1; }); else coThe.forEach(function (x) { st.chon[x.Id] = 1; delete st.boChon[x.Id]; }); veDs(); };
            if (!ktk) ch.querySelector(".cn-tuchoi").onclick = function () { duyet("tk-tuchoi"); };
            ch.querySelector(".cn-duyet").onclick = function () { duyet("tk-duyet"); };
            return;
        }
        h = "<span class='dem'>" + (n ? "Đã chọn " + n : ds.length + " người") + "</span><button type='button' class='cn-nut cn-tatca'>" + (tatCa ? "Bỏ chọn" : "Chọn tất cả") + "</button>";
        if (st.tab === "ho") {
            h += "<button type='button' class='cn-nut chinh cn-vao'" + (n ? "" : " disabled") + "><i class='fa fa-right-to-bracket'></i> Vào ca" + (n ? " (" + n + ")" : "") + "</button>" +
                 "<button type='button' class='cn-nut ra cn-ra'" + (n ? "" : " disabled") + "><i class='fa fa-right-from-bracket'></i> Ra ca" + (n ? " (" + n + ")" : "") + "</button>";
        } else if (st.tab === "the") {
            var chuaThe = (n ? st.ds.filter(function (x) { return st.chon[x.NhanSuId]; }) : st.ds).filter(function (x) { return !x.Token; }).length;
            var coThe = (n ? st.ds.filter(function (x) { return st.chon[x.NhanSuId]; }) : st.ds).filter(function (x) { return x.Token; }).length;
            h += "<button type='button' class='cn-nut chinh cn-cap'" + (chuaThe ? "" : " disabled") + " title='Tạo mã QR chấm công riêng cho người chưa có thẻ (đang chọn, hoặc tất cả nếu chưa chọn ai)'><i class='fa fa-id-card'></i> Tạo thẻ QR (" + chuaThe + ")</button>" +
                 "<button type='button' class='cn-nut cn-in'" + (coThe ? "" : " disabled") + " title='In thẻ ra giấy A4 (3 thẻ / hàng) để cắt, ép plastic'><i class='fa fa-print'></i> In thẻ (" + coThe + ")</button>" +
                 "<button type='button' class='cn-nut cn-caplai'" + (n ? "" : " disabled") + " title='Mất / hỏng thẻ: tạo mã mới, mã cũ hết hiệu lực ngay'><i class='fa fa-rotate'></i> Cấp lại thẻ mới</button>" +
                 "<button type='button' class='cn-nut do cn-thuhoi'" + (n ? "" : " disabled") + " title='Nghỉ việc / không dùng nữa: thẻ hết hiệu lực'><i class='fa fa-ban'></i> Thu hồi thẻ</button>" +
                 "<button type='button' class='cn-nut cn-hanthe'" + (n && coThe ? "" : " disabled") + " title='Đặt / gia hạn thời hạn thẻ của người đang chọn (quá hạn không chấm được) + lịch sử'><i class='fa fa-hourglass-half'></i> Thời hạn thẻ" + (n && coThe ? " (" + coThe + ")" : "") + "</button>";
        } else h = "<span class='dem'>" + st.ds.length + " lượt (300 gần nhất)</span><button type='button' class='cn-nut cn-tai'><i class='fa fa-rotate'></i> Tải lại</button>";
        ch.innerHTML = h;
        var on = function (s, f) { var b = ch.querySelector(s); if (b) b.onclick = f; };
        on(".cn-tatca", function () { if (tatCa) ds.forEach(function (x) { delete st.chon[x.NhanSuId]; }); else ds.forEach(function (x) { st.chon[x.NhanSuId] = 1; }); veDs(); });
        on(".cn-vao", function () { cham(chonIds(), "VAO"); });
        on(".cn-ra", function () { cham(chonIds(), "RA"); });
        on(".cn-cap", function () { var ids = (n ? chonIds() : st.ds.map(function (x) { return x.NhanSuId; })); the("the-cap", ids, false); });
        on(".cn-caplai", function () { hoi("Cấp lại thẻ cho " + n + " người? Thẻ cũ sẽ KHÔNG dùng được nữa.", "Cấp lại", true).then(function (co) { if (co) the("the-cap", chonIds(), true); }); });
        on(".cn-thuhoi", function () { nhap("Thu hồi thẻ của " + n + " người. Lý do:", "Mất thẻ / nghỉ việc", "Thu hồi", true).then(function (ly) { if (ly !== null) the("the-thuhoi", chonIds(), false, ly); }); });
        on(".cn-hanthe", function () {   // 06/12: thời hạn thẻ riêng của người đang chọn (chỉ người đã có thẻ)
            var co = st.ds.filter(function (x) { return st.chon[x.NhanSuId] && x.Token; });
            if (co.length) moHan("CANHAN", st.el.querySelector(".da").value, co.map(function (x) { return x.NhanSuId; }), co.length === 1 ? co[0] : {}, "Thời hạn thẻ QR — " + (co.length === 1 ? co[0].HoTen : co.length + " người"));
        });
        on(".cn-in", function () { inThe((n ? st.ds.filter(function (x) { return st.chon[x.NhanSuId]; }) : st.ds).filter(function (x) { return x.Token; })); });
        on(".cn-tai", taiLai);
    }
    /* ---------- DUYỆT CUỐI THÁNG: chốt công ra chi phí → «Ghi nhận chi phí thực tế dự án» (người CEO uỷ quyền / ceo) ---------- */
    var _uqNap = null;   // 06/12: nạp sb-uyquyen-cc.js một lần khi mở tab «Uỷ quyền»
    function napUq() {
        if (window.SBUyQuyenCC) return $.Deferred().resolve().promise();
        if (!_uqNap) _uqNap = $.Deferred(function (d) { var s = document.createElement("script"); s.src = "/js/sb-uyquyen-cc.js?v=0612e"; s.onload = function () { d.resolve(); }; s.onerror = function () { _uqNap = null; d.reject(); }; document.head.appendChild(s); });
        return _uqNap.promise();
    }
    function xemAnhCham(ccId, loai, b) {   // 10/12 Đợt 4–5: ảnh lúc chấm vào / ra → trình xem tệp chung (cả 2 ảnh, mở đúng lượt)
        if (b) b.disabled = true;
        api("ctytd-anh", { CcId: ccId }).then(function (ds) {
            if (b) b.disabled = false; ds = ds || [];
            if (!ds.length || !window.sbXemTepDs) return thongBao("Không có ảnh.", true);
            var i = Math.max(0, ds.map(function (a) { return a.Loai; }).indexOf(loai));
            window.sbXemTepDs(ds.map(function (a) { return { Url: a.Url, Ten: (a.Loai === "VAO" ? "Ảnh chấm vào" : a.Loai === "RA" ? "Ảnh chấm ra" : "Ảnh") + (a.MoRong || ""), MoRong: a.MoRong }; }), i);
        }, function (m) { if (b) b.disabled = false; thongBao(/không hợp lệ|Could not find/i.test(String(m || "")) ? "Xem ảnh chưa có trên máy chủ (cần cập nhật phần mềm)." : m, true); });
    }
    // 10/12 Đợt 6: ẢNH MINH CHỨNG đơn bổ sung / giải trình — nén ở trình duyệt (cạnh dài ≤ 1600px, JPEG) rồi gửi base64; xem bằng trình xem tệp chung
    function nenAnhDon(f) {
        return new Promise(function (ok, loi) {
            if (!f || !/^image\//.test(f.type || "")) return loi("Chỉ chọn tệp ảnh.");
            var u = URL.createObjectURL(f), im = new Image();
            im.onload = function () {
                var m = 1600, w = im.naturalWidth, h = im.naturalHeight, r = Math.min(1, m / Math.max(w, h)), cv = document.createElement("canvas");
                cv.width = Math.round(w * r); cv.height = Math.round(h * r); cv.getContext("2d").drawImage(im, 0, 0, cv.width, cv.height); URL.revokeObjectURL(u);
                var q = .82, d = cv.toDataURL("image/jpeg", q); while (d.length > 1.9e6 && q > .4) { q -= .12; d = cv.toDataURL("image/jpeg", q); }
                ok({ Ten: String(f.name || "anh.jpg").replace(/\.[^.]+$/, "") + ".jpg", Anh: d });
            };
            im.onerror = function () { URL.revokeObjectURL(u); loi("Không đọc được ảnh «" + (f.name || "") + "»."); };
            im.src = u;
        });
    }
    function xemAnhDon(bsId, b) {
        if (b) b.disabled = true;
        api("ctytd-bs-anh", { BoSungId: bsId }).then(function (ds) {
            if (b) b.disabled = false; ds = ds || [];
            if (!ds.length || !window.sbXemTepDs) return thongBao("Đơn này không có ảnh.", true);
            window.sbXemTepDs(ds.map(function (a) { return { Url: "data:" + (a.Loai || "image/jpeg") + ";base64," + a.B64, Ten: a.Ten || "Ảnh minh chứng", MoRong: ".jpg" }; }), 0);
        }, function (m) { if (b) b.disabled = false; thongBao(/không hợp lệ|Could not find/i.test(String(m || "")) ? "Ảnh đơn chưa có trên máy chủ (cần cập nhật phần mềm)." : m, true); });
    }
    function nhap(noiDung, macDinh, nutCo, nguyHiem) { return hoi(noiDung, nutCo, nguyHiem, macDinh == null ? "" : String(macDinh)); }
    /* 16/12 (chủ dự án «khi thao tác duyệt cho tiến trình»): khung tiến trình giữa màn — đang làm gì, được mấy / mấy, kết quả; lỗi giữ lại đến khi người dùng đóng.
       «Ẩn» / Esc chỉ giấu khung, việc vẫn chạy tiếp và báo kết quả ở góc như cũ. */
    function tienTrinh(tieuDe, tong, donVi) {
        var o = document.createElement("div"), da = 0, an = false, het = false; o.className = "cn-xem cn-hoi cn-tientrinh"; o.style.zIndex = 1079; o.setAttribute("role", "dialog"); o.setAttribute("aria-label", tieuDe);
        o.innerHTML = "<div class='tt-the'><div class='tt-dau'><i class='fa fa-spinner fa-spin' aria-hidden='true'></i><b>" + esc(tieuDe) + "</b></div>" +
            "<div class='tt-thanh chay' role='progressbar' aria-valuemin='0' aria-valuemax='" + tong + "' aria-valuenow='0'><i></i></div>" +
            "<div class='tt-chu' aria-live='polite'><span class='viec'></span><span class='so'></span></div><div class='tt-loi' hidden></div><button type='button' class='cn-nut tt-dong'>Ẩn</button></div>";
        var $1 = function (c) { return o.querySelector(c); };
        function ve() {
            var pt = tong ? Math.min(100, Math.round(da * 100 / tong)) : 0, th = $1(".tt-thanh");
            $1(".tt-thanh i").style.width = Math.max(pt, 6) + "%"; th.setAttribute("aria-valuenow", da);
            $1(".so").textContent = tong > 1 ? da + " / " + tong + (donVi ? " " + donVi : "") : "";
        }
        function dong() { an = true; document.removeEventListener("keydown", phim, true); o.remove(); }
        function phim(e) { if (e.key === "Escape" && !Array.prototype.some.call(document.querySelectorAll(".cn-hoi"), function (x) { return x !== o; })) { e.stopPropagation(); dong(); } }
        $1(".tt-dong").onclick = dong; document.addEventListener("keydown", phim, true);
        document.body.appendChild(o); ve();
        return {
            viec: function (chu) { $1(".viec").textContent = chu || ""; },
            them: function (n) { da = Math.min(tong, da + (n == null ? 1 : n)); ve(); },
            dong: dong,
            xong: function (chu, loi) {   // loi: mảng câu lỗi (rỗng = xong hẳn → tự đóng)
                if (het) return; het = true; loi = loi || [];
                if (an) { thongBao([chu].concat(loi).filter(Boolean).join(" · "), !!loi.length); return; }
                if (!loi.length) { da = tong; ve(); }
                $1(".tt-thanh").classList.remove("chay"); o.classList.add(loi.length ? "loi" : "ok");
                $1(".tt-dau").innerHTML = "<i class='fa " + (loi.length ? "fa-exclamation-triangle" : "fa-check-circle") + "' aria-hidden='true'></i><b>" + esc(chu || (loi.length ? "Chưa duyệt được" : "Đã xong")) + "</b>";
                $1(".viec").textContent = "";
                if (loi.length) { var l = $1(".tt-loi"); l.hidden = false; l.innerHTML = loi.map(function (x) { return "<div>" + esc(x) + "</div>"; }).join(""); }
                var b = $1(".tt-dong"); b.textContent = "Đóng"; b.focus();
                if (!loi.length) setTimeout(function () { if (document.body.contains(o)) dong(); }, 1800);
            }
        };
    }
    /* gửi danh sách ngày theo từng đợt nhỏ để thanh tiến trình nhích thật; đợt lỗi không làm hỏng đợt khác — ngày chưa duyệt vẫn còn trong danh sách chờ.
       opt: { da, lenh, ids, sua(ids) → [], ly, tt, nhan, boQuaLoi } → Promise { SoDuyet, SoBoQua, SoKiemTra, loi[] } */
    function chayTheoDot(opt) {
        var co = Math.max(5, Math.ceil(opt.ids.length / 12)), dot = [], kq = { SoDuyet: 0, SoBoQua: 0, SoKiemTra: 0, loi: [] }, dem = 0;
        for (var i = 0; i < opt.ids.length; i += co) dot.push(opt.ids.slice(i, i + co));
        return dot.reduce(function (p, ds) {
            return p.then(function () {
                opt.tt.viec((opt.nhan || "Ngày công") + (opt.ids.length > 1 ? " " + (dem + 1) + (ds.length > 1 ? "–" + (dem + ds.length) : "") + " / " + opt.ids.length : "") + "…");
                return new Promise(function (ok) {
                    api(opt.lenh, { DuAnId: opt.da, Ids: ds, Sua: opt.sua ? opt.sua(ds) : [], LyDo: opt.ly || null }).then(function (r) {
                        r = r || {}; ["SoDuyet", "SoBoQua", "SoKiemTra"].forEach(function (k) { kq[k] += +r[k] || 0; }); ok();
                    }, function (m) { m = String(m); if (!(opt.boQuaLoi && opt.boQuaLoi.test(m)) && kq.loi.indexOf(m) < 0) kq.loi.push(m); ok(); });
                }).then(function () { dem += ds.length; opt.tt.them(ds.length); });
            });
        }, Promise.resolve()).then(function () { return kq; });
    }
    function hoi(noiDung, nutCo, nguyHiem, macDinh) {
        var coO = macDinh !== undefined;
        return new Promise(function (ok) {
            var o = document.createElement("div"); o.className = "cn-xem cn-hoi"; o.style.zIndex = 1080; o.setAttribute("role", "alertdialog");
            o.innerHTML = "<div style='background:var(--color-white,#fff);border-radius:10px;padding:16px;max-width:420px;width:100%'><div style='line-height:1.45;margin-bottom:12px;white-space:pre-line'>" + esc(noiDung) + "</div>" +
                (coO ? "<input type='text' class='cn-hoi-o' style='width:100%;height:44px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 12px;margin-bottom:12px;font:inherit' value='" + esc(macDinh) + "'>" : "") +
                "<div style='display:flex;gap:8px'><button type='button' class='cn-nut cn-khong' style='flex:1'>Không</button><button type='button' class='cn-nut " + (nguyHiem ? "do" : "chinh") + " cn-co' style='flex:1'>" + esc(nutCo || "Đồng ý") + "</button></div></div>";
            var oN = o.querySelector(".cn-hoi-o"), xong = function (v) { o.remove(); ok(v); };
            o.querySelector(".cn-khong").onclick = function () { xong(coO ? null : false); }; o.querySelector(".cn-co").onclick = function () { xong(coO ? oN.value : true); };
            o.addEventListener("click", function (e) { if (e.target === o) xong(coO ? null : false); });
            if (oN) oN.addEventListener("keydown", function (e) { if (e.key === "Enter") xong(oN.value); });
            document.body.appendChild(o); if (oN) { oN.focus(); oN.select(); } else o.querySelector(".cn-co").focus();
        });
    }
    function tien(x) { return (+x || 0).toLocaleString("vi-VN", { maximumFractionDigits: 0 }); }
    function veChot(than) {
        var d = st.chot || {}, c = d.Chot || null, ds = d.CongViec || [], tong = 0;
        ds.forEach(function (x) { tong += +x.ThanhTien || 0; });
        var tt = c && c.TrangThai === 1 ? "<b style='color:var(--color-success-text,#1f9d55)'>ĐÃ DUYỆT CUỐI</b> · " + esc(c.NguoiChot) + " " + esc(c.NgayChot)
               : "<b style='color:var(--color-warning-text,#d9822b)'>TẠM TÍNH</b> (chi phí cập nhật theo thời gian thực, chưa duyệt cuối)";
        than.innerHTML = huongDan("chot") +
            "<div class='cn-dc' style='margin-bottom:8px'>Tháng <b>" + esc((d.Thang || "").slice(5, 7) + "/" + (d.Thang || "").slice(0, 4)) + "</b> (chọn ngày bất kỳ trong tháng ở trên) · " + tt +
            (d.SoCho ? "<br><span style='color:var(--color-warning-text,#d9822b)'>⚠ Còn " + d.SoCho + " ngày công chờ duyệt.</span>" : "") +
            (d.CanhBaoChiPhi ? "<br><span style='color:var(--color-danger-text,#c0392b)'>⚠ " + esc(d.CanhBaoChiPhi) + "</span>" : "") + "</div>" +
            (ds.length ? "<div class='cn-cuon'><table class='cn-bang'><thead><tr><th>Công việc</th><th>Người</th><th>Giờ</th><th>Khối lượng</th><th>Thành tiền</th></tr></thead><tbody>" +
                ds.map(function (x) { return "<tr><td style='white-space:normal'>" + esc(x.CongViec || "Việc khác") + "</td><td>" + (x.SoNguoi || 0) + "</td><td>" + so(x.Gio) + "</td><td>" + so(x.KLuong) + "</td><td>" + tien(x.ThanhTien) + "</td></tr>"; }).join("") +
                "</tbody><tfoot><tr><td>Tổng</td><td></td><td></td><td></td><td>" + tien(tong) + "</td></tr></tfoot></table></div>"
             : "<div class='cn-rong'>Tháng này chưa có công đã duyệt.</div>") +
            "<div class='cn-dc' style='margin-top:8px'><a href='/GhiNhanChiPhiThucTeDuAn/Index' target='_blank' rel='noopener'>Mở «Ghi nhận chi phí thực tế dự án» →</a></div>";
        veChan();
    }
    function veChanChot(ch) {
        var d = st.chot || {}, c = d.Chot || null, daChot = c && c.TrangThai === 1;
        ch.classList.toggle("deu", !!d.DuocChot);
        ch.innerHTML = (d.DuocChot ? "" : "<span class='dem'>Chỉ người được CEO uỷ quyền (hoặc ceo) mới duyệt cuối</span>") +
            (d.DuocChot && daChot ? "<button type='button' class='cn-nut do cn-huychot'><i class='fa fa-rotate-left'></i> Hủy duyệt cuối</button>" : "") +
            (d.DuocChot ? "<button type='button' class='cn-nut chinh cn-chot'><i class='fa fa-check-double'></i> " + (daChot ? "Duyệt cuối lại" : "Duyệt cuối & ghi chi phí") + "</button>" : "");
        var tham = function () { return { DuAnId: st.el.querySelector(".da").value, Ngay: st.el.querySelector(".ngay").value }; };
        var xong = function (r) { st.chot = r; veDs(); napDuAn(); };
        var bc = ch.querySelector(".cn-chot"); if (bc) bc.onclick = function () {
            var t = tham(); t.BoQuaCho = d.SoCho ? 1 : 0;
            hoi(d.SoCho ? "Còn " + d.SoCho + " ngày công chờ duyệt (không tính vào chi phí). Vẫn duyệt cuối tháng này?" : "Duyệt cuối tháng này và ghi chi phí vào «Ghi nhận chi phí thực tế dự án»?", "Duyệt cuối").then(function (co) {
                if (!co) return;
                bc.disabled = true; api("chot-duyet", t).then(function (r) { thongBao("Đã duyệt cuối — chi phí đã ghi."); if (window.SBHieuUng) SBHieuUng.rung("ok"); xong(r); }, function (m) { bc.disabled = false; thongBao(m, true); });
            });
        };
        var bh = ch.querySelector(".cn-huychot"); if (bh) bh.onclick = function () {
            hoi("Hủy duyệt cuối? Chi phí quay về TẠM TÍNH, bảng công tháng này được sửa lại.", "Hủy duyệt cuối", true).then(function (co) {
                if (!co) return;
                bh.disabled = true; api("chot-huy", tham()).then(function (r) { thongBao("Đã hủy duyệt cuối."); xong(r); }, function (m) { bh.disabled = false; thongBao(m, true); });
            });
        };
    }
    /* ---------- PHÂN CÔNG (chỉ ceo / admin): người trong Thông tin nhân sự theo dõi / quản lý chấm công — không cần tài khoản ---------- */
    var PQ_QUYEN = [[2, "Chấm hộ · điểm danh"], [4, "Duyệt (không tài khoản: chỉ kiểm tra)"], [8, "Duyệt cuối ra chi phí (cần tài khoản)"], [16, "Theo dõi chi phí (thông báo + email)"]];
    function tenQuyen(q) { return PQ_QUYEN.filter(function (x) { return q & x[0]; }).map(function (x) { return x[1].split(" (")[0]; }).join(" · ") || "Xem"; }
    function vePq(than) {
        var k = (st.el.querySelector(".cn-tim input").value || "").trim(), da = duAn();
        // 04/12: xem 1 dự án → khối PHÂN CÔNG TẠI CHỖ (thẻ tên + ô gõ tên gợi ý ngay, toàn bộ Thông tin nhân sự); «Tất cả dự án» (ceo) → danh sách mọi dự án
        if (!st.pqTatCa && da) {
            than.innerHTML = huongDan("pq") + (_duan && _duan.LaCeo ? "<div class='cn-khoi'><button type='button' class='cn-pqpham on' data-tc='0'>Dự án " + esc(da.MaDuAn) + "</button><button type='button' class='cn-pqpham' data-tc='1'>Tất cả dự án</button></div>" : "") + "<div class='cn-pqnhanh'></div>";
            ganHuongDan(than);
            than.querySelectorAll(".cn-pqpham").forEach(function (b) { b.onclick = function () { st.pqTatCa = b.dataset.tc === "1"; taiLai(); }; });
            quanLyNhanh(than.querySelector(".cn-pqnhanh"), da.Id, { chiTiet: false, tenDuAn: da.MaDuAn });
            veChan(); return;
        }
        var ds = st.ds.filter(function (x) { return khopTim(x, boDau(k)); });
        than.innerHTML = huongDan("pq") +
            (_duan && _duan.LaCeo ? "<div class='cn-khoi'><button type='button' class='cn-pqpham" + (st.pqTatCa ? "" : " on") + "' data-tc='0'>Dự án " + esc(da ? da.MaDuAn : "đang chọn") + "</button><button type='button' class='cn-pqpham" + (st.pqTatCa ? " on" : "") + "' data-tc='1'>Tất cả dự án</button></div>" : "") +
            "<div class='cn-hd' style='padding:12px'><b>Phân công mới</b>" +
            "<div class='cn-dc' style='margin:4px 0 8px'>Gõ tên / CCCD / SĐT vào ô tìm ở trên rồi bấm <b>Tìm người</b>. Người không có tài khoản quản lý bằng cách quét mã chung (hồ sơ cần đủ thông tin).</div>" +
            "<div style='display:flex;gap:8px;flex-wrap:wrap;margin-bottom:8px'><button type='button' class='cn-nut cn-pqtim'><i class='fa fa-search'></i> Tìm người</button>" +
            "<select class='cn-pqpv' style='flex:1;min-width:180px;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px'><option value='da'>Dự án: " + esc(da ? da.MaDuAn : "(chọn ở trên)") + "</option>" + (_duan && _duan.LaCeo ? "<option value='all'>Tất cả dự án</option>" : "") + "</select></div>" +
            "<div style='display:flex;gap:8px 12px;flex-wrap:wrap;margin-bottom:8px'>" + PQ_QUYEN.map(function (x) { return "<label style='display:flex;gap:6px;align-items:center;min-height:32px'><input type='checkbox' class='cn-pqq' value='" + x[0] + "'" + (x[0] === 2 ? " checked" : "") + "> " + x[1] + "</label>"; }).join("") + "</div>" +
            "<div class='cn-pqkq'></div></div>" +
            (ds.length ? ds.map(function (x) {
                return "<div class='cn-dong' style='display:flex;gap:8px;align-items:center;padding:8px 0;border-bottom:1px solid var(--border-color,#e2e7ee)'><div style='flex:1;min-width:0'><b style='font-size:15px'>" + esc(x.HoTen) + "</b>" +
                    "<span class='cn-dc'>" + (x.DuAnId ? esc(x.MaDuAn) : "<b>Tất cả dự án</b>") + " · " + esc(tenQuyen(x.Quyen)) + " · " + (x.TaiKhoan ? "TK " + esc(x.TaiKhoan) : "không tài khoản" + (x.DuThongTin ? (x.DaKhoaDT ? " · đã khoá điện thoại" : " · quét mã chung để vào") : " · <span style='color:var(--color-danger-text,#c0392b)'>thiếu CCCD / SĐT</span>")) + "</span></div>" +
                    zl(x.SDT, 1) + "<button type='button' class='cn-nut do cn-pqthu' data-id='" + esc(x.Id) + "' title='Thu hồi phân công'><i class='fa fa-ban'></i></button></div>";
            }).join("") : "<div class='cn-rong'>Chưa phân công ai. Người không được phân công sẽ không thấy dự án.</div>");
        than.querySelectorAll(".cn-pqpham").forEach(function (b) { b.onclick = function () { st.pqTatCa = b.dataset.tc === "1"; taiLai(); }; });
        than.querySelector(".cn-pqtim").onclick = function () {
            var kq = than.querySelector(".cn-pqkq"); kq.innerHTML = "Đang tìm…";
            api("pq-tim", { Q: st.el.querySelector(".cn-tim input").value }).then(function (r) {
                kq.innerHTML = (r || []).map(function (x) {
                    return "<div style='display:flex;gap:8px;align-items:center;padding:6px 0'><div style='flex:1;min-width:0'><b>" + esc(x.HoTen) + "</b><span class='cn-dc'>" + esc({ THOIVU: "Thời vụ", CTV: "CTV", CHINHTHUC: "Chính thức", CHUAXAC: "Chưa xác định" }[x.Khoi] || x.Khoi || "") + (x.CCCD4 ? " · CCCD …" + esc(x.CCCD4) : "") + (x.SDT3 ? " · SĐT " + esc(x.SDT3) : "") +
                        (x.TaiKhoan ? " · TK " + esc(x.TaiKhoan) : x.DuThongTin ? " · không TK (quét mã)" : " · <span style='color:var(--color-danger-text,#c0392b)'>thiếu CCCD / SĐT — không quét mã được</span>") + "</span></div>" + zl(x.SDT, 1) +
                        "<button type='button' class='cn-nut chinh cn-pqcap' data-ns='" + esc(x.NhanSuId) + "'>Phân công</button></div>";
                }).join("") || "Không tìm thấy.";
                kq.querySelectorAll(".cn-pqcap").forEach(function (b) {
                    b.onclick = function () {
                        var q = 0; than.querySelectorAll(".cn-pqq:checked").forEach(function (c) { q |= +c.value; });
                        var tatCa = than.querySelector(".cn-pqpv").value === "all";
                        b.disabled = true;
                        api("pq-cap", { NhanSuId: b.dataset.ns, DuAnId: tatCa ? null : st.el.querySelector(".da").value, TatCa: tatCa ? 1 : 0, Quyen: q || 2 })
                            .then(function () { thongBao("Đã phân công."); napDuAn().then(taiLai, taiLai); }, function (m) { b.disabled = false; thongBao(m, true); });
                    };
                });
            }, function (m) { kq.innerHTML = "<span style='color:var(--color-danger-text,#c0392b)'>" + esc(m) + "</span>"; });
        };
        than.querySelectorAll(".cn-pqthu").forEach(function (b) {
            b.onclick = function () { hoi("Thu hồi phân công này? Người đó sẽ không thấy dự án nữa.", "Thu hồi", true).then(function (co) { if (co) api("pq-thuhoi", { Id: b.dataset.id }).then(function () { thongBao("Đã thu hồi."); napDuAn().then(taiLai, taiLai); }, function (m) { thongBao(m, true); }); }); };
        });
        veChan();
    }
    function veLog(than) {
        if (!st.ds.length) { than.innerHTML = huongDan("log") + "<div class='cn-rong'>Chưa có lượt chấm nào trong ngày.</div>"; veChan(); return; }
        // 06/12: lượt quét bị chặn vì mã / thẻ ngoài thời hạn → dải báo + lọc + gia hạn ngay (quản lý biết ai đang không chấm được)
        var laHan = function (l) { return l.KetQua !== "OK" && /ngoài thời hạn/i.test(l.LyDo || ""); };
        var bh = st.ds.filter(laHan), nguoiBh = {}; bh.forEach(function (l) { nguoiBh[l.HoTen || l.ThietBi || l.IP || "?"] = 1; });
        if (!bh.length) st.logHan = false;
        var nsBh = {}; bh.forEach(function (l) { if (l.NhanSuId) nsBh[String(l.NhanSuId).toUpperCase()] = 1; });   // 06/12 lượt 8: người có hồ sơ → chấm hộ được
        var soHo = Object.keys(nsBh).length;
        var dsLog = st.logHan ? bh : st.ds, laThe = bh.some(function (l) { return /^Thẻ/.test(l.LyDo || ""); }), laMa = bh.some(function (l) { return !/^Thẻ/.test(l.LyDo || ""); });
        than.innerHTML = huongDan("log") + (bh.length ? "<div class='cn-dc cn-loghan' style='margin:0 0 8px;color:var(--color-danger-text,#c0392b)'><b>⛔ " + bh.length + " lượt quét bị chặn do mã / thẻ hết hạn</b> (" + Object.keys(nguoiBh).length + " người) — họ chưa chấm được công." +
            "<div class='lh-nut' style='margin-top:6px;display:flex;flex-wrap:wrap;gap:8px'><button type='button' class='cn-nut lh-loc' style='flex:1 1 150px'>" + (st.logHan ? "Hiện mọi lượt" : "Chỉ xem lượt bị chặn") + "</button>" +
            (laMa ? "<button type='button' class='cn-nut chinh lh-ma' style='flex:1 1 150px'><i class='fa fa-hourglass-half'></i> Gia hạn mã chung</button>" : "") +
            (laThe ? "<button type='button' class='cn-nut lh-the' style='flex:1 1 150px'><i class='fa fa-id-card'></i> Thời hạn thẻ QR</button>" : "") +
            (soHo ? "<button type='button' class='cn-nut lh-ho' style='flex:1 1 150px' title='Sang tab Chấm hộ, chọn sẵn những người bị chặn để chấm vào / ra thay họ'><i class='fa fa-user-check'></i> Chấm hộ " + soHo + " người</button>" : "") + "</div></div>" : "") + dsLog.map(function (l) {
            return "<div class='cn-log " + (l.KetQua === "OK" ? "ok" : "tc") + "'><b>" + esc((l.ThoiGian || "").slice(11, 16)) + " · " + esc(l.HoTen || (l.KetQua === "OK" ? "Cả dự án" : "(thẻ / mã không hợp lệ)")) + "</b> — " + esc(l.LyDo || "") +
                "<small>" + ({ QR: "Thẻ QR", THAY: "Chấm thay", DIEM: "Điện thoại (QR điểm)", TK: "Tài khoản", HO: "Chấm hộ" }[l.CachCham] || esc(l.CachCham)) + (l.NguoiCham ? " · " + esc(l.NguoiCham) : "") +
                (l.Lat != null ? " · GPS " + (+l.Lat).toFixed(5) + "," + (+l.Lon).toFixed(5) + (l.DoChinhXacM != null ? " ±" + l.DoChinhXacM + "m" : "") : " · không GPS") +
                (l.KhoangCachM != null ? " · cách " + l.KhoangCachM + " m" : "") + (l.NgoaiPhamVi ? " · NGOÀI PHẠM VI" : "") + (l.ThietBiLech ? " · MÃ THIẾT BỊ KHÁC" : "") +
                (l.IP ? " · IP " + esc(l.IP) : "") + "</small><small>" + esc(l.ThietBi || "") + "</small>" +
                (l.CoAnh ? "<button type='button' class='cn-nut cn-anhlog' data-id='" + l.Id + "' style='margin-top:4px'><i class='fa fa-image'></i> Xem ảnh</button>" : "") + "</div>";
        }).join("");
        var o1 = function (c, f) { var x = than.querySelector(c); if (x) x.onclick = f; };
        o1(".lh-loc", function () { st.logHan = !st.logHan; veDs(); });
        o1(".lh-ma", function () { var da = duAn() || {}; api("diem-the", { DuAnId: st.el.querySelector(".da").value }).then(function (d) { moHan("DIEM", st.el.querySelector(".da").value, [], d || {}, "Thời hạn mã chung — " + (da.MaDuAn || da.TenDuAn || "dự án")); }, function (m) { thongBao(m, true); }); });
        o1(".lh-the", function () { st.theHan = "het"; moTab("the"); });
        o1(".lh-ho", function () { st.chonSau = Object.keys(nsBh); moTab("dd"); });   // 10/12: Vào / ra đã gộp vào Điểm danh
        than.querySelectorAll(".cn-anhlog").forEach(function (b) {
            b.onclick = function () {
                b.disabled = true;
                api("anh-log", { DuAnId: st.el.querySelector(".da").value, Id: +b.dataset.id }).then(function (r) {
                    b.disabled = false; if (!r || !r.B64) return thongBao("Không có ảnh.", true);
                    var o = document.createElement("div"); o.className = "cn-xem"; o.style.zIndex = 1080;
                    o.innerHTML = "<img alt='Ảnh lượt chấm' src='data:image/jpeg;base64," + r.B64 + "'><div class='hang2'><button type='button' class='cn-nut chinh'>Đóng</button></div>";
                    o.onclick = function (e) { if (e.target === o || e.target.closest("button")) o.remove(); }; document.body.appendChild(o);
                }, function (m) { b.disabled = false; thongBao(m, true); });
            };
        });
        veChan();
    }

    /* ---------- thao tác ---------- */
    function cham(ids, loai, nut) {
        if (!ids.length) return;
        var el = st.el, g = st.gps;
        var ngay = el.querySelector(".ngay").value;
        if (ngay !== homNay() && !st.daHoi) { hoi("Chấm " + (loai === "VAO" ? "VÀO" : "RA") + " cho " + ids.length + " người ngày " + ngayVN(ngay) + " (giờ theo ca)?", "Chấm").then(function (co) { if (co && st) { st.daHoi = 1; cham(ids, loai, nut); st.daHoi = 0; } }); return; }
        // 04/12: chấm hộ KHÔNG chụp ảnh — chỉ cần toạ độ vị trí của người chấm hộ (GPS điện thoại)
        Promise.resolve(null).then(function (anh) {
        if (nut) nut.disabled = true;
        el.querySelectorAll(".cn-chan button").forEach(function (b) { b.disabled = true; });
        return api("cham", { DuAnId: el.querySelector(".da").value, Ngay: ngay, CaId: el.querySelector(".ca").value || null, Loai: loai, NhanSuIds: ids, Anh: anh,
            Lat: g ? g.latitude : null, Lon: g ? g.longitude : null, DoChinhXac: g ? Math.round(g.accuracy) : null }).then(function (r) {
            var loi = (r.KetQua || []).filter(function (x) { return !x.Ok; });
            if (r.SoOk) thongBao("Đã chấm " + r.SoOk + " người" + (r.NgoaiPhamVi ? " (ngoài phạm vi công trường " + r.KhoangCachM + " m — đã ghi nhận)" : "") + ".");
            if (loi.length) thongBao(loi.map(function (x) { var n = st.ds.filter(function (y) { return String(y.NhanSuId || y.Id || "").toUpperCase() === String(x.NhanSuId || "").toUpperCase(); })[0]; return (n ? n.HoTen + ": " : "") + x.ThongBao; }).join("\n"), true);
            if (navigator.vibrate) navigator.vibrate(60);
            st.chon = {}; taiLai();
        }, function (m) { thongBao(m, true); if (nut) nut.disabled = false; veChan(); });
        }, function (e) { if (e && e.message) thongBao(e.message, true); });
    }
    /* ---------- camera (chấm hộ): camera sau, chụp trực tiếp, nén JPEG ≤ 720px, in dòng chữ lên góc ảnh ---------- */
    function chupAnh(huong, chu) {
        return new Promise(function (ok, ko) {
            if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) return ko(new Error("Trình duyệt không mở được camera."));
            var o = document.createElement("div"); o.className = "cn-xem"; o.style.zIndex = 1080;
            o.innerHTML = "<div style='color:#fff;text-align:center;margin-bottom:8px;max-width:420px'>" + esc(huong) + "</div><video playsinline autoplay muted style='width:min(420px,100%);aspect-ratio:3/4;max-height:52vh;object-fit:cover;border-radius:10px;background:#000'></video>" +
                "<div class='hang2'><button type='button' class='cn-nut cn-huy'>Huỷ</button><button type='button' class='cn-nut chinh cn-chup'><i class='fa fa-camera'></i> Chụp & gửi</button></div>";
            document.body.appendChild(o);
            var v = o.querySelector("video"), luong = null, tat = function () { if (luong) luong.getTracks().forEach(function (t) { t.stop(); }); o.remove(); };
            o.querySelector(".cn-huy").onclick = function () { tat(); ko(new Error("Đã huỷ — chưa chấm.")); };
            navigator.mediaDevices.getUserMedia({ video: { facingMode: "environment", width: { ideal: 1280 } }, audio: false }).then(function (x) { luong = x; v.srcObject = x; },
                function () { tat(); ko(new Error("Chưa cho phép dùng camera. Bật quyền Camera cho trình duyệt rồi thử lại.")); });
            o.querySelector(".cn-chup").onclick = function () {
                var w = v.videoWidth, h = v.videoHeight; if (!w) return;
                var k = Math.min(1, 720 / Math.max(w, h)), c = document.createElement("canvas"); c.width = Math.round(w * k); c.height = Math.round(h * k);
                var gx = c.getContext("2d"); gx.drawImage(v, 0, 0, c.width, c.height);
                var fs = Math.max(13, Math.round(c.width / 30)); gx.font = "bold " + fs + "px sans-serif"; var tw = Math.min(c.width, gx.measureText(chu).width + fs);
                gx.fillStyle = "rgba(0,0,0,.55)"; gx.fillRect(0, c.height - fs * 1.8, tw, fs * 1.8); gx.fillStyle = "#fff"; gx.fillText(chu, fs / 2, c.height - fs * .55, c.width - fs);
                var url = c.toDataURL("image/jpeg", 0.75); tat(); ok(url.split(",")[1]);
            };
        });
    }
    function the(lenh, ids, capLai, lyDo) {
        if (!ids.length) return;
        api(lenh, { DuAnId: st.el.querySelector(".da").value, NhanSuIds: ids, CapLai: capLai ? 1 : 0, LyDo: lyDo || null }).then(function (r) {
            thongBao((r.SoCap ? "Đã tạo " + r.SoCap + " thẻ QR — bấm «In thẻ» hoặc biểu tượng QR từng người để xem / gửi ảnh. " : "") + (r.SoThuHoi ? "Đã thu hồi " + r.SoThuHoi + " thẻ." : "") || "Không có thay đổi.");
            st.chon = {}; taiLai();
        }, function (m) { thongBao(m, true); });
    }

    /* ---------- 06/12 THỜI HẠN QR: mã điểm chung / thẻ riêng có Hiệu lực từ – Hết hạn (trống = không giới hạn); quá hạn trang quét báo «đã hết hạn», không cho chấm ---------- */
    function homNayIso() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function congNgay(iso, n) { var d = new Date((iso || homNayIso()) + "T00:00:00"); d.setDate(d.getDate() + n); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function hanTT(x) {   // trạng thái thời hạn: het | chua | sap (≤ 7 ngày) | con | ""(không giới hạn)
        if (!x || (!x.HetHan && !x.HieuLucTu)) return "";
        var h = homNayIso();
        if (x.HetHan && x.HetHan < h) return "het";
        if (x.HieuLucTu && x.HieuLucTu > h) return "chua";
        if (x.HetHan && x.HetHan <= congNgay(h, 7)) return "sap";
        return "con";
    }
    function hanChu(x, chiKhiCo) {
        var tt = hanTT(x);
        if (!tt) return chiKhiCo ? "" : "<small><i class='fa fa-hourglass-half'></i> Thời hạn: không giới hạn</small>";
        var den = x.HetHan ? ngayVN(x.HetHan) : "", tu = x.HieuLucTu ? ngayVN(x.HieuLucTu) : "";
        var conN = x.HetHan ? Math.round((new Date(x.HetHan + "T00:00:00") - new Date(homNayIso() + "T00:00:00")) / 864e5) : null;
        var chu = tt === "het" ? "ĐÃ HẾT HẠN ngày " + den + " — không chấm được, bấm «Thời hạn» để gia hạn"
            : tt === "chua" ? "Chưa hiệu lực — dùng được từ " + tu + (den ? " đến " + den : "")
            : (tu ? "Hiệu lực " + tu + " → " : "Hết hạn ") + (den || "không giới hạn") + (conN != null ? " (còn " + conN + " ngày)" : "");
        return "<small class='" + (tt === "het" || tt === "chua" || tt === "sap" ? "canh" : "") + "'><i class='fa fa-hourglass-half'></i> " + esc(chu) + "</small>";
    }
    // hộp Thời hạn: loai DIEM (mã chung dự án) | CANHAN (thẻ riêng, ids = NhanSuIds); cu = {HieuLucTu, HetHan} hiện tại
    function moHan(loai, daId, ids, cu, tieuDe) {
        cu = cu || {};
        var o = document.createElement("div"); o.className = "cn-xem cn-hoi"; o.style.zIndex = 1080; o.setAttribute("role", "dialog"); o.setAttribute("aria-label", "Thời hạn mã QR");
        var oStyle = "width:100%;height:44px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 12px;font:inherit";
        o.innerHTML = "<div class='cn-han' style='background:var(--color-white,#fff);border-radius:10px;padding:16px;max-width:460px;width:100%;max-height:calc(100vh - 32px);overflow:auto;position:relative'>" +
            "<button type='button' class='cn-han-x' aria-label='Đóng' title='Đóng (Esc)' style='position:absolute;top:8px;right:8px;width:41px;height:41px;border:0;background:transparent;font-size:20px;cursor:pointer'>✕</button>" +
            "<b style='display:block;margin:0 44px 6px 0'><i class='fa fa-hourglass-half' style='color:var(--primary-color)'></i> " + esc(tieuDe) + "</b>" +
            "<small style='display:block;opacity:.8;margin-bottom:10px'>Ngoài thời hạn, trang quét báo «mã đã hết hạn» và không cho chấm công. Để trống = không giới hạn. Mọi thay đổi được ghi lịch sử (ai, khi nào, cũ → mới, lý do).</small>" +
            "<div style='display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-bottom:8px'><label style='margin:0'><small>Hiệu lực từ</small><input type='date' class='h-tu' style='" + oStyle + "' value='" + esc(cu.HieuLucTu || "") + "'></label>" +
            "<label style='margin:0'><small>Hết hạn (hết ngày này)</small><input type='date' class='h-den' style='" + oStyle + "' value='" + esc(cu.HetHan || "") + "'></label></div>" +
            "<div class='h-nhanh' style='display:grid;grid-template-columns:repeat(4,1fr);gap:8px;margin-bottom:8px'>" +
            [[30, "+30 ngày"], [90, "+90 ngày"], [180, "+6 tháng"], [0, "Bỏ hạn"]].map(function (a) { return "<button type='button' class='cn-nut' data-n='" + a[0] + "' style='padding:0 6px'>" + a[1] + "</button>"; }).join("") + "</div>" +
            "<small style='display:block;opacity:.75;margin-bottom:8px'>«+N ngày» tính từ hạn hiện tại (hoặc hôm nay nếu đã hết hạn / chưa có hạn).</small>" +
            "<label style='margin:0;display:block'><small>Lý do (bắt buộc)</small><input type='text' class='h-ly' style='" + oStyle + "' placeholder='VD: dự án kéo dài đến hết tháng 3'></label>" +
            "<div style='display:flex;gap:8px;margin-top:12px'><button type='button' class='cn-nut h-dong' style='flex:1'>Đóng</button><button type='button' class='cn-nut chinh h-luu' style='flex:1'><i class='fa fa-check'></i> Lưu thời hạn</button></div>" +
            "<div class='h-ls' style='margin-top:12px'><small style='opacity:.7'>Đang tải lịch sử…</small></div></div>";
        document.body.appendChild(o);
        var tu = o.querySelector(".h-tu"), den = o.querySelector(".h-den"), ly = o.querySelector(".h-ly");
        var dat = function (inp, v) { inp.value = v || ""; try { inp.dispatchEvent(new Event("input", { bubbles: true })); inp.dispatchEvent(new Event("change", { bubbles: true })); } catch (e) { } };
        var dong = function () { document.removeEventListener("keydown", esc1, true); o.remove(); };
        var esc1 = function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } };
        document.addEventListener("keydown", esc1, true);
        o.addEventListener("click", function (e) { if (e.target === o) dong(); });
        o.querySelector(".cn-han-x").onclick = dong; o.querySelector(".h-dong").onclick = dong;
        o.querySelectorAll(".h-nhanh button").forEach(function (b) { b.onclick = function () {
            var n = +b.dataset.n;
            if (!n) { dat(tu, ""); dat(den, ""); return; }
            var h = homNayIso(), goc = den.value && den.value >= h ? den.value : h;
            if (tu.value && tu.value > h && !den.value) goc = tu.value;
            dat(den, congNgay(goc, n));
            if (!ly.value) ly.value = n === 30 ? "Gia hạn thêm 30 ngày" : n === 90 ? "Gia hạn thêm 90 ngày" : "Gia hạn thêm 6 tháng";
        }; });
        var daDs = Array.isArray(daId) ? daId : [daId];   // 06/12: nhiều dự án = gia hạn hàng loạt mã chung (từng mã một lệnh, ghi lịch sử riêng)
        o.querySelector(".h-luu").onclick = function () {
            if (tu.value && den.value && den.value < tu.value) return thongBao("Ngày hết hạn phải sau ngày bắt đầu hiệu lực.", true);
            if (!ly.value.trim()) { ly.focus(); return thongBao("Nhập lý do gia hạn / đổi thời hạn.", true); }
            var b = this; b.disabled = true;
            var tham = function (id) { return { DuAnId: id, Loai: loai, NhanSuIds: ids || [], HieuLucTu: tu.value || null, HetHan: den.value || null, LyDo: ly.value.trim() }; };
            if (daDs.length === 1) return api("the-han", tham(daDs[0])).then(function (r) {
                thongBao("Đã lưu thời hạn cho " + (r.SoMa || 0) + (loai === "DIEM" ? " mã điểm" : " thẻ") + ": " + (r.HetHan ? "hết hạn " + ngayVN(r.HetHan) : "không giới hạn") + ".");
                dong(); if (st) taiLai();
            }, function (m) { b.disabled = false; thongBao(m, true); });
            var i = 0, ok = 0, loi = [];
            var tiep = function () {
                if (i >= daDs.length) {
                    thongBao("Đã lưu thời hạn " + ok + "/" + daDs.length + " mã: " + (den.value ? "hết hạn " + ngayVN(den.value) : "không giới hạn") + (loi.length ? ". Lỗi " + loi.length + " mã: " + loi[0] : "") + ".", !!loi.length);
                    dong(); if (st) taiLai(); return;
                }
                b.innerHTML = "<i class='fa fa-spinner fa-spin'></i> " + (i + 1) + "/" + daDs.length;
                api("the-han", tham(daDs[i++])).then(function () { ok++; tiep(); }, function (m) { loi.push(m); tiep(); });
            };
            tiep();
        };
        if (daDs.length > 1) { var gc = o.querySelector(".h-nhanh").nextElementSibling; if (gc) gc.textContent = "Mọi mã đang lọc nhận cùng một thời hạn; «+N ngày» tính từ hôm nay."; o.querySelector(".h-ls").innerHTML = "<small style='opacity:.7'>Áp cho " + daDs.length + " mã chung. Lịch sử xem ở nút «Thời hạn» của từng dự án.</small>"; setTimeout(function () { try { den.focus(); } catch (e) { } }, 50); return; }
        api("the-han", { DuAnId: daId, Xem: 1, Loai: loai, NhanSuId: ids && ids.length === 1 ? ids[0] : null }).then(function (ls) {
            var hop = o.querySelector(".h-ls"); if (!hop) return;
            var hd = { GIAHAN: "Đổi hạn", CAPLAI: "Cấp lại", CAPMOI: "Cấp mới" }, h2 = function (a, b) { return (a ? ngayVN(a) : "…") + " → " + (b ? ngayVN(b) : "không hạn"); };
            hop.innerHTML = "<b style='display:block;margin-bottom:6px'><i class='fa fa-history'></i> Lịch sử thời hạn</b>" + ((ls || []).length ? (ls || []).slice(0, 30).map(function (x) {
                return "<div style='border-top:1px solid var(--border-color,#e2e7ee);padding:6px 0'><small><b>" + esc(hd[x.HanhDong] || x.HanhDong) + "</b>" + (x.HoTen ? " · " + esc(x.HoTen) : "") + " · " + esc(x.ThoiGian) + " · " + esc(x.Nguoi || "") + "</small>" +
                    "<small style='display:block'>Cũ: " + esc(h2(x.HieuLucTuCu, x.HetHanCu)) + " · Mới: <b>" + esc(h2(x.HieuLucTu, x.HetHan)) + "</b></small>" + (x.LyDo ? "<small style='display:block;opacity:.8'>" + esc(x.LyDo) + "</small>" : "") + "</div>";
            }).join("") : "<small style='opacity:.7'>Chưa có thay đổi thời hạn.</small>");
        }, function () { var hop = o.querySelector(".h-ls"); if (hop) hop.innerHTML = ""; });
        setTimeout(function () { try { den.focus(); } catch (e) { } }, 50);
    }

    /* ---------- thẻ QR: in A4 / ảnh (QR vẽ bằng Kendo QRCode có sẵn trong _Layout) ---------- */
    function urlThe(x) { return location.origin + QR_URL + x.Token; }
    function qrSvg(text) {
        var d = document.createElement("div"); d.style.cssText = "position:absolute;left:-9999px;width:220px;height:220px"; document.body.appendChild(d);
        try { $(d).kendoQRCode({ value: text, errorCorrection: "M", size: 220, padding: 0, renderAs: "svg", border: { width: 0 } }); return d.innerHTML; }
        finally { try { var k = $(d).data("kendoQRCode"); if (k) k.destroy(); } catch (z) { } d.remove(); }
    }
    function inThe(ds, daX) {
        if (!ds.length) return;
        var da = daX || (st ? duAn() : null) || {};
        var the1 = ds.map(function (x) {
            return "<div class='th'><div class='l'>Thẻ chấm công · " + esc(da.MaDuAn || "") + "</div><div class='q'>" + qrSvg(urlThe(x)) + "</div>" +
                "<div class='n'>" + esc(x.HoTen) + "</div><div class='d'>" + esc(da.TenDuAn || "") + "</div>" + hanIn(x) + "<div class='h'>Quét mã bằng camera điện thoại → bấm Vào ca / Ra ca<br>Thẻ cá nhân — không cho người khác mượn</div></div>";
        }).join("");
        var html = "<!DOCTYPE html><html><head><meta charset='utf-8'><title>Thẻ chấm công " + esc(da.MaDuAn || "") + "</title><style>" +
            "@page{size:A4;margin:10mm}body{margin:0;font-family:Arial,sans-serif;color:var(--text-main, #222)}.g{display:grid;grid-template-columns:repeat(3,1fr);gap:6mm}" +
            ".th{border:1px dashed #999;border-radius:3mm;padding:4mm;text-align:center;break-inside:avoid;page-break-inside:avoid}" +
            ".l{font-size:9pt;color:var(--color-label, #555);margin-bottom:2mm}.q svg{width:42mm;height:42mm}.n{font-size:12pt;font-weight:bold;margin-top:2mm}.hh{font-size:8.5pt;font-weight:bold;margin-top:1mm}.d{font-size:8.5pt;color:var(--text-main, #444);margin-top:1mm}" +
            ".h{font-size:7.5pt;color:#666;margin-top:2mm;line-height:1.3}@media screen{body{padding:10mm}}</style></head><body><div class='g'>" + the1 + "</div>" +
            "<script>window.onload=function(){setTimeout(function(){window.print()},300)}<\/script></body></html>";
        var w = window.open("", "_blank");
        if (w) { w.document.open(); w.document.write(html); w.document.close(); return; }
        var f = document.createElement("iframe"); f.style.cssText = "position:fixed;width:0;height:0;border:0;right:0;bottom:0"; document.body.appendChild(f);
        f.contentDocument.open(); f.contentDocument.write(html.replace(/<script>.*<\/script>/, "")); f.contentDocument.close();
        setTimeout(function () { f.contentWindow.focus(); f.contentWindow.print(); setTimeout(function () { f.remove(); }, 2000); }, 400);
    }
    // xem trước ảnh mã ngay trong popup (không tải về): Gửi Zalo (bảng chia sẻ của điện thoại), Sao chép link, Lưu ảnh, In
    function saoChep(txt) {
        if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(txt);
        return new Promise(function (ok, ko) { var t = document.createElement("textarea"); t.value = txt; t.style.cssText = "position:fixed;left:-9999px"; document.body.appendChild(t); t.select(); try { document.execCommand("copy") ? ok() : ko(); } catch (e) { ko(e); } t.remove(); });
    }
    function xemAnh(cv, ten, tieuDe, url, inFn) {
        var o = document.createElement("div"); o.className = "cn-xem"; o.setAttribute("role", "dialog"); o.setAttribute("aria-label", tieuDe);
        o.innerHTML = "<img alt='" + esc(tieuDe) + "' src='" + cv.toDataURL("image/png") + "'>" +
            "<div class='hang2'><button type='button' class='cn-nut chinh x-gui' title='Mở bảng chia sẻ của điện thoại (chọn Zalo) gửi kèm ảnh mã + link; máy tính: sao chép link và mở Zalo Web'><i class='fa fa-paper-plane'></i> Gửi Zalo</button>" +
            "<button type='button' class='cn-nut x-link' title='Sao chép đường link để dán vào Zalo / tin nhắn'><i class='fa fa-link'></i> Sao chép link</button></div>" +
            "<div class='hang2'><button type='button' class='cn-nut x-luu'><i class='fa fa-download'></i> Lưu ảnh</button>" + (inFn ? "<button type='button' class='cn-nut x-in'><i class='fa fa-print'></i> In</button>" : "") +
            "<button type='button' class='cn-nut x-dong'>Đóng</button></div>";
        document.body.appendChild(o);
        var dongX = function () { o.remove(); };
        o.querySelector(".x-dong").onclick = dongX; o.onclick = function (e) { if (e.target === o) dongX(); };
        o.addEventListener("keydown", function (e) { if (e.key === "Escape") dongX(); }); o.querySelector(".x-gui").focus();
        var loiNhan = tieuDe + "\nQuét mã hoặc mở link để chấm công: " + url;
        o.querySelector(".x-luu").onclick = function () { cv.toBlob(function (b) { var a = document.createElement("a"); a.href = URL.createObjectURL(b); a.download = ten; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 1000); }, "image/png"); };
        o.querySelector(".x-link").onclick = function () { saoChep(url).then(function () { thongBao("Đã sao chép link — dán vào Zalo / tin nhắn."); }, function () { prompt("Sao chép link:", url); }); };
        if (inFn) o.querySelector(".x-in").onclick = inFn;
        o.querySelector(".x-gui").onclick = function () {
            cv.toBlob(function (b) {
                var f = window.File ? new File([b], ten, { type: "image/png" }) : null;
                if (f && navigator.canShare && navigator.canShare({ files: [f] })) { navigator.share({ files: [f], title: tieuDe, text: loiNhan }).catch(function () { }); return; }
                if (navigator.share) { navigator.share({ title: tieuDe, text: loiNhan, url: url }).catch(function () { }); return; }
                // máy tính: sao chép lời nhắn + link, mở Zalo Web để dán; ảnh mã lưu về máy để đính kèm
                saoChep(loiNhan).then(function () { thongBao("Đã sao chép lời nhắn + link. Dán vào Zalo; ảnh mã đã lưu về máy để đính kèm."); }, function () { });
                o.querySelector(".x-luu").click(); window.open("https://chat.zalo.me/", "_blank", "noopener");
            }, "image/png");
        };
    }
    function xemDiem(daX, tokX) {
        var da = daX || duAn() || {}, tok = tokX || (st.diem && st.diem.Token); if (!tok) return;
        var d = document.createElement("div"); d.style.cssText = "position:absolute;left:-9999px"; document.body.appendChild(d);
        $(d).kendoQRCode({ value: location.origin + "/ChamCongNhanVien/Qr?d=" + tok, errorCorrection: "M", size: 520, padding: 0, renderAs: "canvas", border: { width: 0 } });
        var qc = d.querySelector("canvas"), cv = document.createElement("canvas"); cv.width = 640; cv.height = 820;
        var g = cv.getContext("2d"); g.fillStyle = "#fff"; g.fillRect(0, 0, 640, 820); g.textAlign = "center"; g.fillStyle = "#222";
        g.font = "bold 40px Arial"; g.fillText("QUÉT ĐỂ CHẤM CÔNG", 320, 60); if (qc) g.drawImage(qc, 60, 100, 520, 520);
        g.font = "26px Arial"; g.fillStyle = "#444"; g.fillText(da.TenDuAn || "", 320, 680, 600); g.fillText(da.MaDuAn || "", 320, 720, 600);
        var hx = hanChuAnh(da.Token === tok && (da.HetHan || da.HieuLucTu) ? da : st && st.diem && st.diem.Token === tok ? st.diem : null); if (hx) { g.font = "bold 24px Arial"; g.fillStyle = "#222"; g.fillText(hx, 320, 775, 600); }   // 06/12
        try { var k = $(d).data("kendoQRCode"); if (k) k.destroy(); } catch (z) { } d.remove();
        xemAnh(cv, "qr-diem-cham-cong-" + (da.MaDuAn || "du-an").replace(/[^a-zA-Z0-9]+/g, "-") + ".png", "Mã chấm công " + (da.TenDuAn || "") + " (" + (da.MaDuAn || "") + ")",
            location.origin + "/ChamCongNhanVien/Qr?d=" + tok, function () { inDiem("A4", da, tok); });
    }
    function anhThe(x, daX) {   // 07/12: daX = dự án của thẻ khi mở từ màn khác (helper SBChamNhanh.qrNguoi)
        if (!x || !x.Token) return;
        var da = daX || (st ? duAn() : null) || {}, d = document.createElement("div"); d.style.cssText = "position:absolute;left:-9999px"; document.body.appendChild(d);
        $(d).kendoQRCode({ value: urlThe(x), errorCorrection: "M", size: 440, padding: 0, renderAs: "canvas", border: { width: 0 } });
        var qc = d.querySelector("canvas"), cv = document.createElement("canvas"); cv.width = 600; cv.height = 800;
        var g = cv.getContext("2d"); g.fillStyle = "#fff"; g.fillRect(0, 0, 600, 800); g.fillStyle = "#555"; g.textAlign = "center";
        g.font = "22px Arial"; g.fillText("Thẻ chấm công · " + (da.MaDuAn || ""), 300, 50);
        if (qc) g.drawImage(qc, 80, 80, 440, 440);
        g.fillStyle = "#222"; g.font = "bold 34px Arial"; g.fillText(x.HoTen || "", 300, 585, 560);
        g.fillStyle = "#444"; g.font = "22px Arial"; g.fillText(da.TenDuAn || "", 300, 625, 560);
        g.fillStyle = "#777"; g.font = "18px Arial"; g.fillText("Quét mã bằng camera điện thoại → Vào ca / Ra ca", 300, 690, 560); g.fillText("Thẻ cá nhân — không cho người khác mượn", 300, 720, 560);
        var hx = hanChuAnh(x); if (hx) { g.fillStyle = "#222"; g.font = "bold 20px Arial"; g.fillText(hx, 300, 765, 560); }   // 06/12
        try { var k = $(d).data("kendoQRCode"); if (k) k.destroy(); } catch (z) { } d.remove();
        var ten = "the-cham-cong-" + (x.HoTen || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").replace(/[^a-zA-Z0-9]+/g, "-") + ".png";
        xemAnh(cv, ten, "Thẻ chấm công " + (x.HoTen || ""), urlThe(x), function () { inThe([x], daX); });
    }

    /* ---------- lối vào từ chức năng sẵn có ---------- */
    var MAN = /^\/(ChamCongNhanVien|ChamCongChinhLy|ChamCongNhanSuDuAn)(\/?$|\/Index)/i;   // 10/12/2026: bỏ NhanSuDuAn — màn Nhân lực chỉ còn 1 nút «Mở chấm công dự án này» (chủ dự án bỏ mục 2)
    function nutMo(tab) {
        var b = document.createElement("button"); b.type = "button"; b.className = "cn-nut cn-mo"; b.title = "Chấm công nhanh nhân sự thời vụ: điểm danh cả tổ, chấm hộ, duyệt tự chấm / tự khai sản lượng, thẻ QR";
        b.innerHTML = "<i class='fa fa-qrcode'></i> Chấm công nhanh · QR";   // 08/12/2026: gộp chức năng «Chấm công nhanh · QR» vào đây (menu riêng đã ẩn)
        b.onclick = function (e) { e.preventDefault(); mo({ tab: tab || "dd" }); };
        return b;
    }
    function ganNut() {
        if (!MAN.test(location.pathname) || document.querySelector(".cn-mo")) return;
        css();
        var b12 = document.querySelector(".b12-mo");
        var noi = b12 ? b12.parentNode : document.querySelector(".content-header h1, .header-title, .card-header, .k-grid-toolbar");
        if (noi) { if (b12) b12.insertAdjacentElement("afterend", nutMo()); else noi.appendChild(nutMo()); }
    }
    // popup «Chấm công tại hiện trường» (#frmChamCongMobile): người có dự án được chấm hộ thì thêm nút mở chấm công nhanh
    function ganVaoChamCongMobile() {
        var foot = document.querySelector("#frmChamCongMobile .ccm-foot");
        if (!foot || foot.querySelector(".cn-mo")) return;
        layDuan().then(function (d) {
            _duan = d;
            var quanLy = (d.DuAn || []).length > 0;
            if ((!quanLy && !d.CaNhan) || foot.querySelector(".cn-mo")) return;
            css();
            var b = nutMo(quanLy ? "dd" : "toi"); b.style.cssText = "width:100%;margin:10px 0 0";
            b.innerHTML = quanLy ? "<i class='fa fa-users'></i> Điểm danh · chấm hộ · duyệt thời vụ" : "<i class='fa fa-user-clock'></i> Chấm công thời vụ của tôi";
            foot.appendChild(b);
        });
    }
    if (window.jQuery) $(document).ajaxComplete(function (e, x, s) { if (s && /ShowChamCongMobilePopup/i.test(s.url || "")) setTimeout(ganVaoChamCongMobile, 50); });
    // tab «Chấm công» trong popup dự án: nhớ Id dự án của popup vừa mở (đề phòng màn nào model trả thiếu Id)
    if (window.jQuery) $(document).ajaxSend(function (e, x, s) { var m = /\/(QuanLyDuAn|PhanCongDuAn)\/Show\w*Popup\w*\?(?:.*&)?id=([0-9a-f-]{36})/i.exec((s && s.url) || ""); if (m) window.sbCcDuAnIdMo = m[2]; });
    /* ---------- THEO DÕI CHẤM CÔNG (04/12): gắn ở Thông tin nhân sự + Trang chủ ----------
       2 phần: «Vừa chấm công» (lượt chấm trong ngày, mới nhất trước, tự làm mới 60 giây) và «Đăng ký làm việc» (người mới đăng ký qua mã chung).
       Chỉ dự án người dùng được phân công (ceo / quản trị: tất cả). Bấm dòng → mở popup Chấm công nhanh đúng dự án / tab. */
    function theoDoi(host, opt) {
        if (!host) return; opt = opt || {}; css();
        if (!document.getElementById("sbCnTdCss2")) {
            var c = document.createElement("style"); c.id = "sbCnTdCss2";
            c.textContent =
                ".cntd{line-height:1.4;font-size:14px}" +
                ".cntd .td-tab{display:flex;border-bottom:1px solid var(--border-color,#e2e7ee);margin-bottom:8px}.cntd .td-tab button{flex:0 0 auto;border:0;background:none;min-height:41px;padding:0 12px;font-weight:600;color:var(--font-color,#6f7b90);border-bottom:2px solid transparent;margin-bottom:-1px;cursor:pointer}" +
                ".cntd .td-tab button.on{color:var(--primary-color,#3166b3);border-bottom-color:var(--primary-color,#3166b3)}.cntd .td-tab b{display:inline-block;min-width:20px;font-size:12px;margin-left:6px;padding:0 6px;border-radius:10px;border:1px solid currentColor;font-weight:600}" +
                ".cntd .td-cu{display:flex;gap:8px;align-items:center;margin-bottom:8px}.cntd .td-cu input,.cntd .td-cu select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;background:var(--color-white,#fff);font:inherit;min-width:0}" +
                ".cntd .td-cu input{flex:0 0 140px}.cntd .td-cu select{flex:1 1 auto}.cntd .td-cu .cn-nut{flex:0 0 41px;padding:0}" +
                ".cntd .td-loc{display:flex;gap:6px;overflow-x:auto;margin-bottom:8px}.cntd .td-loc button{flex:0 0 auto;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:16px;min-height:32px;padding:0 10px;font-size:13px;color:var(--text-color,#4c5768);cursor:pointer}" +
                ".cntd .td-loc button.on{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}" +
                ".cntd .td-ds{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;overflow:hidden}" +
                ".cntd .td-dong{display:flex;gap:10px;align-items:center;padding:8px 10px;border-bottom:1px solid var(--border-color,#e2e7ee)}.cntd .td-dong:last-child{border-bottom:0}" +
                ".cntd .td-dong.chon{background:var(--primary-color-soft,#eef3fb)}.cntd .td-dong input{width:20px;height:20px;flex:0 0 auto;accent-color:var(--primary-color,#3166b3)}" +
                ".cntd .td-gio{flex:0 0 44px;text-align:center}.cntd .td-gio b{display:block;font-size:15px;font-variant-numeric:tabular-nums}.cntd .td-gio span{font-size:11px;font-weight:700}" +
                ".cntd .td-noi{flex:1;min-width:0}.cntd .td-noi .ten{font-weight:600;color:var(--text-title-color,#35445c)}.cntd .td-noi .phu{font-size:13px;color:var(--font-color,#7a869c)}" +
                ".cntd .td-nhan{display:inline-block;font-size:11.5px;font-weight:600;border-radius:6px;padding:0 5px;margin-left:4px;border:1px solid currentColor;vertical-align:1px}" +
                ".cntd .vao{color:var(--primary-color,#3166b3)}.cntd .ra{color:var(--color-warning-text,#d9822b)}.cntd .ok{color:var(--color-success-text,#1f9d55)}.cntd .co{color:var(--color-danger-text,#c0392b)}" +
                ".cntd .td-nut{display:flex;gap:6px;flex:0 0 auto}.cntd .td-nut .cn-nut{width:41px;min-width:41px;padding:0}" +
                ".cntd .td-bar{display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:8px;font-size:13px;color:var(--font-color,#7a869c)}.cntd .td-bar span{flex:1 1 auto}" +
                ".cntd .td-bar .cn-nut{flex:0 0 auto;white-space:nowrap}" +
                ".cntd .td-rong{text-align:center;padding:24px 12px;color:var(--font-color,#7a869c)}" +
                ".cntd .td-ds+.td-ds{margin-top:8px}.cntd .td-nhom{display:flex;gap:8px;align-items:center;padding:8px 10px;cursor:pointer;border-bottom:1px solid var(--border-color,#e2e7ee);user-select:none}" +
                ".cntd .td-nhom .ma{font-weight:700;color:var(--primary-color,#3166b3);flex:0 0 auto}.cntd .td-nhom .ten{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--font-color,#7a869c);font-size:13px}" +
                ".cntd .td-nhom .so{flex:0 0 auto;font-size:13px;color:var(--text-color,#4c5768);white-space:nowrap}.cntd .td-nhom i{flex:0 0 auto;color:var(--font-color,#7a869c);transition:transform .15s}.cntd .td-ds.thu .td-nhom{border-bottom:0}.cntd .td-ds.thu .td-nhom i{transform:rotate(-90deg)}.cntd .td-ds.thu .td-dong{display:none}";
            document.head.appendChild(c);
        }
        var tt = { kieu: opt.kieu || "cham", ngay: homNay(), da: "", loc: "", ttDk: "", hen: null, chon: {}, du: null, thu: {} };
        // gom theo dự án: giữ thứ tự xuất hiện (danh sách mới nhất trước → dự án có hoạt động mới nhất lên đầu)
        function gom(ds, khoa) { var m = {}, thuTu = []; ds.forEach(function (x) { var k = x[khoa] || "-"; if (!m[k]) { m[k] = []; thuTu.push(k); } m[k].push(x); }); return thuTu.map(function (k) { return { id: k, ds: m[k] }; }); }
        function dauNhom(id, ma, ten, so) {
            return "<div class='td-nhom' data-nhom='" + esc(id) + "' role='button' aria-expanded='" + !tt.thu[id] + "'><i class='fa fa-chevron-down' aria-hidden='true'></i><span class='ma'>" + esc(ma || "") + "</span><span class='ten'>" + esc(ten || "") + "</span><span class='so'>" + so + "</span>" + qrNhoHtml(id) + "</div>";   // 07/12: mã QR chấm công dự án
        }
        var TT = { 0: ["co", "chờ xác nhận"], 3: ["ra", "trả lại sửa"], 1: ["ok", "đã duyệt"], 9: ["co", "từ chối"] };
        host.innerHTML = "<div class='cntd'><div class='td-tab' role='tablist'><button type='button' data-k='cham' role='tab'>Người vừa chấm<b class='td-so-cham'>0</b></button>" +
            "<button type='button' data-k='dangky' role='tab'>Đăng ký làm việc<b class='td-so-dk co'>0</b></button></div>" +
            "<div class='td-cu'><input type='date' class='td-ngay' aria-label='Ngày'><select class='td-da' aria-label='Dự án'><option value=''>Mọi dự án được phân công</option></select>" +
            "<button type='button' class='cn-nut td-tai' title='Tải lại' aria-label='Tải lại'><i class='fa fa-sync-alt' aria-hidden='true'></i></button></div>" +
            "<div class='td-bar' style='display:none'></div><div class='td-than'><div class='td-rong'>Đang tải…</div></div></div>";
        var q = function (x) { return host.querySelector(x); };
        q(".td-ngay").value = tt.ngay; q(".td-ngay").max = homNay();
        layDuan().then(function (d) {
            _duan = d;
            q(".td-da").innerHTML += (d.DuAn || []).map(function (x) { return optDa(x); }).join("");
        });
        function choDuyet(x) { return x.NgayId && x.NgayTT === 0; }
        function veBar() {
            var bar = q(".td-bar"), r = tt.du, n = Object.keys(tt.chon).length;
            var cho = tt.kieu === "cham" && r ? (r.Ds || []).filter(function (x) { return choDuyet(x) && (!tt.loc || x.DuAnId === tt.loc); }) : [];
            var soCho = {}; cho.forEach(function (x) { soCho[x.NgayId] = x.DuAnId; });
            var m = Object.keys(soCho).length;
            if (!m) { bar.style.display = "none"; return; }
            bar.style.display = "";
            bar.innerHTML = "<span>" + (n ? "Đã chọn <b>" + n + "</b> / " + m + " ngày công chờ duyệt" : "<b class='co'>" + m + "</b> ngày công chờ duyệt") + "</span>" +
                "<button type='button' class='cn-nut td-tatca'>" + (n === m ? "Bỏ chọn" : "Chọn cả " + m) + "</button>" +
                (n ? "<button type='button' class='cn-nut do td-tuchoi'><i class='fa fa-ban'></i> Từ chối</button><button type='button' class='cn-nut chinh td-duyet'><i class='fa fa-check'></i> Duyệt " + n + "</button>" : "");
            bar.querySelector(".td-tatca").onclick = function () { if (n === m) tt.chon = {}; else tt.chon = soCho; ve(tt.du); };
            var lam = function (lenh, lyDo) {
                var theoDa = {}; Object.keys(tt.chon).forEach(function (id) { (theoDa[tt.chon[id]] = theoDa[tt.chon[id]] || []).push(id); });
                bar.querySelectorAll("button").forEach(function (b) { b.disabled = true; });
                var tong = 0, loi = [], nhieuDa = Object.keys(theoDa).length > 1;
                var tt2 = tienTrinh((lenh === "tk-duyet" ? "Đang duyệt " : "Đang từ chối ") + n + " ngày công", n, "ngày");   // 16/12: tiến trình
                Object.keys(theoDa).reduce(function (p, da) {
                    var d1 = ((_duan && _duan.DuAn) || []).filter(function (x) { return String(x.Id).toLowerCase() === String(da).toLowerCase(); })[0];
                    return p.then(function () { return chayTheoDot({ da: da, lenh: lenh, ids: theoDa[da], ly: lyDo, tt: tt2, nhan: nhieuDa && d1 ? d1.MaDuAn + " · ngày công" : "Ngày công" }); }).then(function (r2) { tong += r2.SoDuyet; loi = loi.concat(r2.loi); });
                }, Promise.resolve()).then(function () {
                    tt2.xong(tong || !loi.length ? (lenh === "tk-duyet" ? "Đã duyệt " : "Đã từ chối ") + tong + " ngày công." : "", loi);
                    if (window.SBHieuUng && tong && lenh === "tk-duyet" && !loi.length) { if (!(n === m && SBHieuUng.mung("donsach", "Đã duyệt hết " + tong + " ngày công chờ — hộp duyệt đã sạch.", { khoa: "tk.tatca" }))) SBHieuUng.rung("ok"); }   // 10/12: dọn sạch hàng chờ → mừng
                    tt.chon = {}; _duan = null; tai();
                });
            };
            var bd = bar.querySelector(".td-duyet"); if (bd) bd.onclick = function () { lam("tk-duyet"); };
            var bt = bar.querySelector(".td-tuchoi"); if (bt) bt.onclick = function () { nhap("Từ chối " + n + " ngày công tự chấm. Lý do:", "Không đúng thực tế", "Từ chối", true).then(function (ly) { if (ly !== null) lam("tk-tuchoi", ly); }); };
        }
        function ve(r) {
            tt.du = r;
            var th = q(".td-than");
            host.querySelectorAll(".td-tab [data-k]").forEach(function (b) { b.classList.toggle("on", b.dataset.k === tt.kieu); });
            if (tt.kieu === "cham") {
                q(".td-so-cham").textContent = (r.Ds || []).length;
                if (r.SoDangKyCho != null) q(".td-so-dk").textContent = r.SoDangKyCho;
                var ds = (r.Ds || []).filter(function (x) { return !tt.loc || x.DuAnId === tt.loc; }), daCo = {};
                var tongDa = {}; (r.DuAn || []).forEach(function (a) { tongDa[a.DuAnId] = a; });
                var dongCham = function (x) {
                        var chonDuoc = choDuyet(x) && !daCo[x.NgayId]; if (x.NgayId) daCo[x.NgayId] = 1;
                        var c = chonDuoc && tt.chon[x.NgayId], canDuyet = x.NguoiMoi || x.NgayTT === 0;
                        var nhan = (x.CanhBao ? "<span class='td-nhan co'>gắn cờ</span>" : x.HopLe ? "<span class='td-nhan ok'>hợp lệ</span>" : "") +
                            (x.NgayTT === 0 ? "<span class='td-nhan co'>chờ duyệt</span>" : x.NgayTT === 1 ? "<span class='td-nhan ok'>đã duyệt</span>" : x.NgayTT === 9 ? "<span class='td-nhan co'>từ chối</span>" : "") +
                            (x.NguoiMoi ? "<span class='td-nhan ra'>người mới</span>" : "") + (x.CongTy ? "<span class='td-nhan vao'>NV công ty</span>" : "");
                        return "<div class='td-dong" + (c ? " chon" : "") + "'" + (chonDuoc ? " data-ngay='" + esc(x.NgayId) + "' data-da='" + esc(x.DuAnId) + "' style='cursor:pointer'" : "") + ">" +
                            (chonDuoc ? "<input type='checkbox'" + (c ? " checked" : "") + " aria-label='Chọn để duyệt'>" : "") +
                            "<div class='td-gio'><b>" + esc(x.Gio || "") + "</b><span class='" + (x.Loai === "RA" ? "ra" : "vao") + "'>" + (x.Loai === "RA" ? "RA" : "VÀO") + "</span></div>" +
                            "<div class='td-noi'><div class='ten'>" + esc(x.HoTen || "(người mới)") + nhan + "</div>" +
                            "<div class='phu'>" + (x.CachCham === "HO" ? "chấm hộ: " + esc(x.NguoiChamHo || "") : x.CachCham === "TK" ? "tài khoản" : x.CachCham === "THAY" ? "chấm thay" : "điện thoại") +
                            (x.KhoangCachM != null ? " · " + (x.NgoaiPhamVi ? "<span class='co'>cách " + x.KhoangCachM + " m</span>" : "cách " + x.KhoangCachM + " m") : "") + "</div>" +
                            dongDuyet(x.NgayTT === 9 ? "Từ chối" : "Duyệt", x.NguoiDuyetTT, x.NgayDuyet, x.NgayTT === 9 ? "tc" : "") + dongDuyet("Đã kiểm tra", x.NguoiKiemTraTT) + "</div>" +
                            "<div class='td-nut'>" + (x.CoAnh ? "<button type='button' class='cn-nut td-anh' data-id='" + x.LogId + "' data-da='" + esc(x.DuAnId) + "' title='Ảnh lúc chấm' aria-label='Ảnh'><i class='fa fa-image'></i></button>" : "") +
                            "<button type='button' class='cn-nut td-mo' data-da='" + esc(x.DuAnId) + "' data-tab='" + (canDuyet ? "duyet" : "log") + "' title='" + (canDuyet ? "Xem ảnh · vị trí · sửa giờ / sản lượng" : "Nhật ký dự án") + "' aria-label='Mở'><i class='fa fa-" + (canDuyet ? "pen" : "chevron-right") + "'></i></button></div></div>";
                };
                th.innerHTML = ds.length ? gom(ds, "DuAnId").map(function (g) {
                    var a = tongDa[g.id] || {}, cho = {}; g.ds.forEach(function (x) { if (choDuyet(x)) cho[x.NgayId] = 1; });
                    var soCho = Object.keys(cho).length;
                    return "<div class='td-ds" + (tt.thu[g.id] ? " thu" : "") + "'>" + dauNhom(g.id, a.MaDuAn || g.ds[0].MaDuAn, a.TenDuAn, (a.SoVao || 0) + " vào · " + (a.SoRa || 0) + " ra" + (a.SoCo ? " · <span class='co'>" + a.SoCo + " cờ</span>" : "") + (soCho ? " · <span class='co'>" + soCho + " chờ duyệt</span>" : "")) +
                        g.ds.map(dongCham).join("") + "</div>";
                }).join("") : "<div class='td-rong'>Chưa có ai chấm công " + (tt.ngay === homNay() ? "hôm nay — danh sách tự cập nhật mỗi phút." : "ngày " + ngayVN(tt.ngay) + ".") + "</div>";
            } else {
                q(".td-so-dk").textContent = r.SoCho || 0;
                var dk = r.Ds || [];
                th.innerHTML = "<div class='td-loc'>" + [["", "Tất cả"], ["0", "Chờ xác nhận"], ["3", "Trả lại sửa"], ["1", "Đã duyệt"], ["9", "Từ chối"]].map(function (c) {
                        return "<button type='button' data-tt='" + c[0] + "'" + (tt.ttDk === c[0] ? " class='on'" : "") + ">" + c[1] + (c[0] === "0" && r.SoCho ? " " + r.SoCho : c[0] === "3" && r.SoTraLai ? " " + r.SoTraLai : "") + "</button>"; }).join("") + "</div>" +
                    (dk.length ? gom(dk, "DuAnId").map(function (g) {
                        var soC = g.ds.filter(function (x) { return x.TrangThai === 0; }).length;
                        return "<div class='td-ds" + (tt.thu[g.id] ? " thu" : "") + "'>" + dauNhom(g.id, g.ds[0].MaDuAn, "", g.ds.length + " người" + (soC ? " · <span class='co'>" + soC + " chờ xác nhận</span>" : "")) + g.ds.map(function (x) {
                        var t = TT[x.TrangThai] || ["", ""], can = x.TrangThai === 0 || x.TrangThai === 3;
                        return "<div class='td-dong'><div class='td-gio'><b>" + esc((x.NgayTao || "").slice(11, 16)) + "</b><span>" + esc((x.NgayTao || "").slice(8, 10) + "/" + (x.NgayTao || "").slice(5, 7)) + "</span></div>" +
                            "<div class='td-noi'><div class='ten'>" + esc(x.HoTen) + "<span class='td-nhan " + t[0] + "'>" + t[1] + "</span></div>" +
                            "<div class='phu'>" + esc(x.MaDuAn) + (x.SDT3 ? " · SĐT " + esc(x.SDT3) : "") + zl(x.SDT) + (x.CCCD4 ? " · CCCD …" + esc(x.CCCD4) : "") + (x.ToTruong ? " · tổ " + esc(x.ToTruong) : "") +
                            (x.SoNgay ? " · " + x.SoNgay + " ngày công tạm tính" : "") + (x.LyDo ? "<br><span class='co'>" + esc(x.LyDo) + "</span>" : "") + "</div>" +
                            dongDuyet({ 1: "Duyệt", 3: "Trả lại", 9: "Từ chối" }[x.TrangThai] || "Xử lý", x.NguoiDuyetTT || x.NguoiDuyet, x.NgayDuyet, x.TrangThai === 1 ? "" : "tc") + "</div>" +
                            "<div class='td-nut'><button type='button' class='cn-nut" + (can ? " chinh" : "") + " td-mo' data-da='" + esc(x.DuAnId) + "' data-tab='duyet' title='" + (can ? "Xem ảnh CCCD · duyệt" : "Mở dự án") + "' aria-label='Mở'><i class='fa fa-" + (can ? "user-check" : "chevron-right") + "'></i></button></div></div>";
                    }).join("") + "</div>"; }).join("") : "<div class='td-rong'>Không có người đăng ký " + (tt.ttDk === "" ? "trong 30 ngày qua." : "ở trạng thái này.") + "</div>");
            }
            th.querySelectorAll("[data-nhom]").forEach(function (b) { b.onclick = function () { var id = b.dataset.nhom; tt.thu[id] = !tt.thu[id]; b.parentNode.classList.toggle("thu", !!tt.thu[id]); b.setAttribute("aria-expanded", String(!tt.thu[id])); }; });
            th.querySelectorAll("[data-tt]").forEach(function (b) { b.onclick = function () { tt.ttDk = b.dataset.tt; tai(); }; });
            th.querySelectorAll(".td-dong[data-ngay]").forEach(function (o) {
                o.onclick = function (e) { if (e.target.closest("button")) return; var id = o.dataset.ngay; if (tt.chon[id]) delete tt.chon[id]; else tt.chon[id] = o.dataset.da; ve(tt.du); };
            });
            th.querySelectorAll(".td-mo").forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); (opt.moDuAn || function (id, t) { mo({ duAnId: id, tab: t }); })(b.dataset.da, b.dataset.tab); }; });
            th.querySelectorAll(".td-anh").forEach(function (b) {
                b.onclick = function (e) {
                    e.stopPropagation();
                    api("anh-log", { DuAnId: b.dataset.da, Id: +b.dataset.id }).then(function (a) {
                        if (!a || !a.B64) return thongBao("Không có ảnh.", true);
                        var o = document.createElement("div"); o.className = "cn-xem"; o.style.zIndex = 1080;
                        o.innerHTML = "<img alt='Ảnh lượt chấm' src='data:image/jpeg;base64," + a.B64 + "'><div class='hang2'><button type='button' class='cn-nut chinh'>Đóng</button></div>";
                        o.onclick = function (ev) { if (ev.target === o || ev.target.closest("button")) o.remove(); }; document.body.appendChild(o);
                    }, function (m) { thongBao(m, true); });
                };
            });
            veBar();
        }
        function tai() {
            if (!host.isConnected) { clearInterval(tt.hen); return; }
            var th = q(".td-than");
            if (!th) { clearInterval(tt.hen); $(document).off("click.cntd"); return; }   // 10/12/2026: khung dùng lại cho tab khác (Duyệt…) → bảng theo dõi cũ đã bị thay, gỡ hẹn giờ + sự kiện (trước lỗi null.children)
            if (!th.children.length) th.innerHTML = "<div class='td-rong'>Đang tải…</div>";
            var d = { Kieu: tt.kieu, Ngay: tt.ngay, DuAnId: tt.da || null };
            if (tt.kieu === "dangky" && tt.ttDk !== "") d.TrangThai = +tt.ttDk;
            api("theo-doi", d).then(ve, function (m) { th.innerHTML = "<div class='td-rong co'>" + esc(m) + "</div>"; q(".td-bar").style.display = "none"; });
        }
        host.querySelectorAll(".td-tab [data-k]").forEach(function (b) { b.onclick = function () { tt.kieu = b.dataset.k; tt.chon = {}; q(".td-ngay").style.display = tt.kieu === "cham" ? "" : "none"; tai(); }; });
        q(".td-ngay").onchange = function () { tt.ngay = this.value || homNay(); tt.chon = {}; tai(); };
        q(".td-da").onchange = function () { tt.da = this.value; tt.loc = ""; tt.chon = {}; tai(); };
        q(".td-tai").onclick = tai;
        if (tt.kieu === "dangky") { q(".td-ngay").style.display = "none"; api("theo-doi", { Kieu: "cham", Ngay: tt.ngay }).then(function (r) { q(".td-so-cham").textContent = (r.Ds || []).length; }); }
        tai();
        // tự làm mới mỗi phút khi đang xem hôm nay, khung còn hiện và chưa chọn gì
        tt.hen = setInterval(function () { if (!host.isConnected) return clearInterval(tt.hen); if (host.offsetParent && tt.ngay === homNay() && !document.hidden && !Object.keys(tt.chon).length) tai(); }, 60000);
        $(document).off("click.cntd").on("click.cntd", ".cn .cn-dong", function () { setTimeout(function () { if (host.isConnected && host.offsetParent) tai(); }, 300); });
    }

    /* ---------- PHÂN CÔNG NHANH TẠI CHỖ (04/12): người quản lý chấm công của 1 dự án — thẻ tên + ✕ thu hồi, ô gõ tên gợi ý ngay (toàn bộ Thông tin nhân sự, không dấu),
       bấm người là giao. Dùng ở Thông tin nhân sự › Nhân lực dự án, popup tab Phân công, tab Chấm công của dự án. Quyền: ceo / quản trị, hoặc người được CEO uỷ quyền duyệt cuối dự án. ---------- */
    var PQ_MUC = [[2, "Chấm hộ"], [6, "Chấm hộ + Duyệt"], [14, "Toàn quyền (gồm duyệt cuối)"]];
    function quanLyNhanh(host, duAnId, opt) {
        if (!host || !duAnId) return; opt = opt || {}; css();
        if (!document.getElementById("sbCnQlnCss")) {
            var c = document.createElement("style"); c.id = "sbCnQlnCss";
            c.textContent = ".cnql{background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:12px;line-height:1.4;font-size:14px}" +
                ".cnql .ql-dau{display:flex;align-items:center;gap:8px;margin-bottom:8px}.cnql .ql-dau b{flex:1;font-size:15px}.cnql .ql-dau i{color:var(--primary-color,#3166b3)}.cnql .ql-dau a{font-size:13px;white-space:nowrap}" +
                ".cnql .ql-the{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:12px}.cnql .ql-ten{display:inline-flex;align-items:center;gap:8px;border:1px solid var(--border-color,#e2e7ee);border-radius:20px;padding:4px 4px 4px 4px;max-width:100%}" +
                ".cnql .ql-av{width:30px;height:30px;flex:0 0 auto;border-radius:50%;border:1px solid var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);display:flex;align-items:center;justify-content:center;font-size:12px;font-weight:700}" +
                ".cnql .ql-ten span{min-width:0}.cnql .ql-ten b{display:block;font-size:13.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.cnql .ql-ten small{display:block;font-size:11.5px;color:var(--font-color,#7a869c);white-space:nowrap}" +
                ".cnql .ql-ten button{width:30px;height:30px;min-width:30px;border:0;border-radius:50%;background:none;color:var(--color-danger-text,#c0392b);cursor:pointer;flex:0 0 auto}.cnql .ql-ten button:hover{background:var(--bg-color,#f3f6fa)}.cnql .ql-ten .sb-zl-so{font-size:0;gap:0;padding:0;margin:0;border:0;color:var(--primary-color,#3166b3);justify-content:center}.cnql .ql-ten .sb-zl-so i{font-size:14px}" +
                ".cnql .ql-rong{color:var(--color-danger-text,#c0392b);font-size:13px;margin-bottom:12px}.cnql .ql-o{position:relative}.cnql .ql-o input{width:100%;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 12px 0 36px;font:inherit}" +
                ".cnql .ql-o>i{position:absolute;left:12px;top:13px;color:var(--font-color,#7a869c)}.cnql .ql-goiy{position:absolute;left:0;right:0;top:44px;z-index:5;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;box-shadow:0 8px 24px rgba(20,40,80,.12);max-height:320px;overflow:auto}" +
                ".cnql .ql-goiy button{display:flex;width:100%;gap:8px;align-items:center;text-align:left;border:0;border-bottom:1px solid var(--border-color,#e2e7ee);background:none;padding:8px 12px;cursor:pointer;min-height:48px}.cnql .ql-goiy button:hover{background:var(--primary-color-soft,#eef3fb)}" +
                ".cnql .ql-goiy button>span:not(.ql-av){flex:1;min-width:0}.cnql .ql-goiy button .ql-av{flex:0 0 30px;width:30px}.cnql .ql-goiy button b{display:block;font-size:14px;font-weight:600;color:var(--text-title-color,#35445c)}.cnql .ql-goiy button small{display:block;font-size:12px;color:var(--font-color,#7a869c)}.cnql .ql-goiy em{font-style:normal;color:var(--primary-color,#3166b3);font-weight:600;font-size:13px;white-space:nowrap}" +
                ".cnql .ql-goiy .ql-tt{padding:12px;color:var(--font-color,#7a869c);font-size:13px}.cnql .ql-muc{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px;align-items:center;font-size:13px}" +
                ".cnql .ql-muc button{border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:16px;min-height:32px;padding:0 10px;font-size:13px;cursor:pointer}.cnql .ql-muc button.on{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);font-weight:600}" +
                ".cnql .ql-muc label{display:inline-flex;gap:6px;align-items:center;margin:0 0 0 4px;min-height:32px}.cnql .do{color:var(--color-danger-text,#c0392b)}" +
                ".cnql .ql-ten button.ql-thay{color:var(--primary-color,#3166b3)}.cnql .ql-goiy button:disabled{cursor:default;opacity:.75}.cnql .ql-goiy button:disabled em{color:var(--font-color,#7a869c)}" +
                ".cnql .ql-cty{display:inline-block;padding:0 6px;border-radius:8px;background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#3166b3);font-weight:600;font-size:11px}" +
                ".cnql .ql-thaydang{display:flex;align-items:center;gap:8px;margin-bottom:8px;padding:6px 6px 6px 12px;border-radius:8px;background:var(--primary-color-soft,#eef3fb);color:var(--primary-color,#3166b3);font-size:13px}.cnql .ql-thaydang span{flex:1}" +
                ".cnql .ql-thaydang button{width:32px;height:32px;min-width:32px;border:0;border-radius:50%;background:none;color:inherit;font-size:18px;cursor:pointer}" +
                ".cnql .ql-ghichu{margin-top:8px;font-size:12px;color:var(--font-color,#7a869c);line-height:1.4}" +
                // 09/12: gõ tìm → chọn NHIỀU người bằng ô vuông → «Thêm (n) người» một lần (hợp hàng ngàn người); chế độ «Thay người» vẫn 1↔1
                ".cnql .ql-goiy label.ql-ck{display:flex;width:100%;gap:8px;align-items:center;text-align:left;border:0;border-bottom:1px solid var(--border-color,#e2e7ee);background:none;padding:8px 12px;cursor:pointer;min-height:48px;margin:0}.cnql .ql-goiy label.ql-ck:hover{background:var(--primary-color-soft,#eef3fb)}" +
                ".cnql .ql-goiy label.ql-ck>input{flex:0 0 18px;width:18px;height:18px;margin:0}.cnql .ql-goiy label.ql-ck>span:not(.ql-av){flex:1;min-width:0}.cnql .ql-goiy label.ql-ck .ql-av{flex:0 0 30px;width:30px}.cnql .ql-goiy label.ql-ck b{display:block;font-size:14px;font-weight:600;color:var(--text-title-color,#35445c)}.cnql .ql-goiy label.ql-ck small{display:block;font-size:12px;color:var(--font-color,#7a869c)}" +
                ".cnql .ql-goiy label.ql-ck.tat{opacity:.7}.cnql .ql-goiy label.ql-ck.tat{cursor:default}.cnql .ql-goiy label.ql-ck em{font-style:normal;color:var(--font-color,#7a869c);font-weight:600;font-size:13px;white-space:nowrap}" +
                ".cnql .ql-ckchan{position:sticky;bottom:0;display:flex;align-items:center;gap:8px;padding:8px 12px;background:var(--background-color-1,#f7f9fc);border-top:1px solid var(--border-color,#e2e7ee)}.cnql .ql-ckca{min-height:34px;padding:0 10px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--bg-card, #fff);font-size:12.5px;font-weight:600;cursor:pointer}" +
                ".cnql .ql-ckdem{flex:1;font-size:12.5px;color:var(--font-color,#7a869c)}.cnql .ql-ckthem{min-height:36px;padding:0 14px;border:0;border-radius:8px;background:var(--primary-color,#3166b3);color:#fff;font-size:13.5px;font-weight:600;cursor:pointer}.cnql .ql-ckthem:disabled{opacity:.5;cursor:default}" +
                ".cnql .ql-thieu{color:var(--color-warning-text,#b7791f);font-weight:600}" +   // 09/12: hồ sơ thiếu chỉ cảnh báo (cam), không chặn
                // 09/12: nút ở chân chọn nhiều không ăn quy tắc chung «.ql-goiy button» (width:100%, border:0) — trước đây chân bị bóp, chữ dựng đứng, khuất nút Thêm
                ".cnql .ql-goiy .ql-ckchan{flex-wrap:wrap}.cnql .ql-goiy .ql-ckchan button{display:inline-flex;width:auto;flex:none;min-height:36px;padding:0 12px;border-bottom:0;text-align:center;white-space:nowrap;justify-content:center}" +
                ".cnql .ql-goiy .ql-ckchan .ql-ckca{border:1px solid var(--border-color,#e2e7ee);background:var(--bg-card, #fff)}.cnql .ql-goiy .ql-ckchan .ql-ckthem{background:var(--primary-color,#3166b3);color:#fff;margin-left:auto}.cnql .ql-goiy .ql-ckchan .ql-ckthem:hover{background:var(--primary-color,#3166b3)}" +
                ".cnql .ql-goiy .ql-ckchan .ql-ckdem{flex:1 1 90px;min-width:90px;white-space:nowrap}" +
                // 10/12: «hồ sơ thiếu …» dài tràn khỏi thẻ người quản lý, đè nút Thay / Thu hồi → xuống dòng riêng, ngắt chữ trong thẻ
                ".cnql .ql-ten>span:not(.ql-av){flex:1 1 auto}.cnql .ql-ten small .do{display:block;white-space:normal;line-height:1.35}" +
                // 10/12: điện thoại — dòng quyền «chấm hộ · duyệt · duyệt cuối · theo dõi chi phí» cũng tràn dưới nút 💬 ⇄ ✕ → xuống dòng trong thẻ
                ".cnql .ql-ten small{white-space:normal;line-height:1.35}";
            document.head.appendChild(c);
        }
        var muc = 6, cp = false, hen = null, dsHt = [], thay = null;   // thay = phân công đang được thay người
        var tat = function (t) { var p = String(t || "").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2][0] : "") + (p[p.length - 1] || "?")[0]).toUpperCase(); };
        var tenQ = function (q) { return [[2, "chấm hộ"], [4, "duyệt"], [8, "duyệt cuối"], [16, "theo dõi chi phí"]].filter(function (x) { return q & x[0]; }).map(function (x) { return x[1]; }).join(" · ") || "xem"; };
        function ve() {
            api("pq-ds", { DuAnId: duAnId }).then(function (ds) {
                dsHt = ds || []; var rieng = dsHt.filter(function (x) { return x.DuAnId; }), chung = dsHt.length - rieng.length;
                host.innerHTML = "<div class='cnql'><div class='ql-dau'><i class='fa fa-user-check' aria-hidden='true'></i><b>Người quản lý chấm công" + (opt.tenDuAn ? " · " + esc(opt.tenDuAn) : "") + "</b>" +
                    (rieng.length && window.SBDaCuaToi && window.SBDaCuaToi.chucNang ? "<a href='#' class='ql-cn' title='Mở thêm chức năng (sổ, bố trí việc, mua sắm, tiến độ, kế hoạch…) cho từng người quản lý — mặc định chỉ có việc chính'><i class='fa fa-user-cog' aria-hidden='true' style='color:inherit'></i> Chức năng</a>" : "") +
                    (opt.chiTiet === false ? "" : "<a href='#' class='ql-ct' title='Quyền chi tiết, xem mọi dự án'>Chi tiết</a>") + "</div>" +
                    (rieng.length ? "<div class='ql-the'>" + rieng.map(function (x) {
                        return "<span class='ql-ten' title='" + esc(x.HoTen + " — " + tenQ(x.Quyen) + (x.TaiKhoan ? " · TK " + x.TaiKhoan : " · không tài khoản (quét mã chung)")) + "'><span class='ql-av'>" + esc(tat(x.HoTen)) + "</span>" +
                            "<span><b>" + esc(x.HoTen) + "</b><small>" + esc(tenQ(x.Quyen)) + (x.TaiKhoan ? "" : " · quét mã") + (x.ThieuTTNS ? " · <span class='do'>hồ sơ thiếu " + esc(x.ThieuTTNS) + "</span>" : "") + "</small></span>" + zl(x.SDT) +
                            "<button type='button' class='ql-thay' data-thay='" + esc(x.Id) + "' data-ten='" + esc(x.HoTen) + "' aria-label='Thay " + esc(x.HoTen) + " bằng người khác' title='Thay người khác'><i class='fa fa-exchange-alt'></i></button>" +
                            "<button type='button' data-thu='" + esc(x.Id) + "' aria-label='Thu hồi " + esc(x.HoTen) + "' title='Thu hồi'><i class='fa fa-times'></i></button></span>";
                    }).join("") + "</div>" : "<div class='ql-rong'>Chưa có ai — người không được phân công sẽ không thấy dự án.</div>") +
                    (chung ? "<div class='ql-rong' style='color:var(--font-color,#7a869c)'>+ " + chung + " người quản lý mọi dự án (ceo giao).</div>" : "") +
                    "<div class='ql-muc' style='margin:0 0 8px'><span>Quyền khi thêm:</span>" + PQ_MUC.map(function (m) { return "<button type='button' data-muc='" + m[0] + "'" + (m[0] === muc ? " class='on'" : "") + ">" + m[1] + "</button>"; }).join("") +
                    "<label><input type='checkbox' class='ql-cp'" + (cp ? " checked" : "") + "> Theo dõi chi phí</label></div>" +
                    "<div class='ql-thaydang' hidden></div>" +
                    "<div class='ql-o'><i class='fa fa-user-plus' aria-hidden='true'></i><input type='search' class='ql-q' placeholder='Thêm người (nhiều người được): gõ tên, mã NV, SĐT…' aria-label='Thêm người quản lý' autocomplete='off'><div class='ql-goiy' hidden></div></div>" +
                    "<div class='ql-ghichu'>Một dự án có thể nhiều người cùng quản lý — gõ tìm rồi <b>tick chọn nhiều người → «Thêm (n) người»</b> một lần. Chọn từ Thông tin nhân sự, ưu tiên người của công ty; chỉ cần có tên (cả thời vụ / CTV); hồ sơ thiếu CCCD, SĐT… chỉ hiện cảnh báo, không chặn — bổ sung sau. Thay / thu hồi bất cứ lúc nào, dữ liệu chấm công đã ghi giữ nguyên.</div></div>";
                gan();
            }, function (m) { host.innerHTML = opt.anKhiKhongQuyen ? "" : "<div class='cnql'><div class='ql-rong'>" + esc(m) + "</div></div>"; if (opt.anKhiKhongQuyen) host.hidden = true; });
        }
        function gan() {
            host.hidden = false;
            var q = host.querySelector(".ql-q"), gy = host.querySelector(".ql-goiy");
            host.querySelectorAll("[data-muc]").forEach(function (b) { b.onclick = function () { muc = +b.dataset.muc; host.querySelectorAll("[data-muc]").forEach(function (x) { x.classList.toggle("on", x === b); }); }; });
            host.querySelector(".ql-cp").onchange = function () { cp = this.checked; };
            var ct = host.querySelector(".ql-ct"); if (ct) ct.onclick = function (e) { e.preventDefault(); mo({ duAnId: duAnId, tab: "pq" }); };
            // 07/12 (bản 5): mở thêm chức năng «Dự án của tôi» cho từng người quản lý (ceo / toàn quyền — máy chủ kiểm)
            var cnb = host.querySelector(".ql-cn"); if (cnb) cnb.onclick = function (e) { e.preventDefault(); window.SBDaCuaToi.chucNang(duAnId); };
            var bangThay = host.querySelector(".ql-thaydang");
            var datThay = function (id, ten) {
                thay = id ? { Id: id, Ten: ten } : null;
                bangThay.hidden = !thay;
                var mucRow = host.querySelector(".ql-muc"); if (mucRow) mucRow.hidden = !!thay;   // thay người: giữ nguyên quyền cũ
                bangThay.innerHTML = thay ? "<i class='fa fa-exchange-alt' aria-hidden='true'></i><span>Thay <b>" + esc(ten) + "</b> bằng: chọn người bên dưới (giữ nguyên quyền)</span><button type='button' class='ql-huythay' aria-label='Huỷ thay' title='Huỷ thay'>&times;</button>" : "";
                if (thay) { bangThay.querySelector(".ql-huythay").onclick = function () { datThay(null); }; q.placeholder = "Gõ tên người thay…"; q.focus(); }
                else q.placeholder = "Thêm người (nhiều người được): gõ tên, mã NV, SĐT…";
            };
            host.querySelectorAll("[data-thay]").forEach(function (b) { b.onclick = function () { datThay(b.dataset.thay, b.dataset.ten); }; });
            host.querySelectorAll("[data-thu]").forEach(function (b) {
                b.onclick = function () { hoi("Thu hồi phân công này? Người đó sẽ không thấy dự án nữa.", "Thu hồi", true).then(function (co) { if (co) api("pq-thuhoi", { Id: b.dataset.thu }).then(function () { thongBao("Đã thu hồi."); _duan = null; ve(); }, function (m) { thongBao(m, true); }); }); };
            });
            var tim = function () {
                var t = q.value.trim(); if (t.length < 2) { gy.hidden = true; return; }
                gy.hidden = false; gy.innerHTML = "<div class='ql-tt'>Đang tìm…</div>";
                api("pq-tim", { Q: t }).then(function (r) {
                    if (q.value.trim() !== t) return;
                    var daGiao = {}; dsHt.forEach(function (x) { if (x.DuAnId) daGiao[String(x.NhanSuId).toUpperCase()] = 1; });
                    var rows = r || [];
                    var htmlNg = rows.map(function (x) {
                        // 09/12 (chủ dự án «chỉ cần có tên là thêm vào được»): hồ sơ thiếu KHÔNG chặn — chỉ gắn nhãn cam để bổ sung sau; chỉ người đã giao mới khoá ô
                        var co = daGiao[String(x.NhanSuId).toUpperCase()], thieu = !!x.ThieuTTNS, cty = !!x.TaiKhoan || x.Khoi === "CHINHTHUC", dung = co;
                        var phu = (cty ? "<span class='ql-cty'>Công ty</span> " : "") + esc(x.PhongBan || { THOIVU: "Thời vụ", CTV: "CTV", CHINHTHUC: "Chính thức" }[x.Khoi] || "") + (x.TaiKhoan ? " · TK " + esc(x.TaiKhoan) : "") + (x.SDT3 ? " · SĐT " + esc(x.SDT3) : "") + (thieu ? "<br><span class='ql-thieu'>⚠ Thiếu " + esc(x.ThieuTTNS) + " — vẫn thêm được, bổ sung sau</span>" : "");
                        if (thay)   // chế độ THAY người: giữ bấm từng người (1↔1)
                            return "<button type='button' data-ns='" + esc(x.NhanSuId) + "'" + (dung ? " disabled" : "") + "><span class='ql-av'>" + esc(tat(x.HoTen)) + "</span><span><b>" + esc(x.HoTen) + "</b><small>" + phu + "</small></span><em>" + (co ? "đã giao" : "⇄ Thay") + "</em></button>";
                        // chế độ THÊM: ô vuông chọn nhiều (người đã giao: tick sẵn + mờ)
                        return "<label class='ql-ck" + (dung ? " tat" : "") + "'><input type='checkbox' data-ns='" + esc(x.NhanSuId) + "' data-ten='" + esc(x.HoTen) + "'" + (dung ? " disabled checked" : "") + "><span class='ql-av'>" + esc(tat(x.HoTen)) + "</span><span><b>" + esc(x.HoTen) + "</b><small>" + phu + "</small></span>" + (dung ? "<em>đã thêm</em>" : "") + "</label>";
                    }).join("") || "<div class='ql-tt'>Không tìm thấy «" + esc(t) + "» trong Thông tin nhân sự.</div>";
                    gy.innerHTML = htmlNg + (thay || !rows.length ? "" : "<div class='ql-ckchan'><button type='button' class='ql-ckca'>Chọn cả</button><span class='ql-ckdem'>Chưa chọn</span><button type='button' class='ql-ckthem' disabled>Thêm</button></div>");
                    if (thay) {
                        gy.querySelectorAll("button[data-ns]").forEach(function (b) {
                            b.onclick = function () { b.disabled = true; api("pq-cap", { NhanSuId: b.dataset.ns, DuAnId: duAnId, TatCa: 0, ThayId: thay.Id }).then(function () { thongBao("Đã thay người quản lý — dữ liệu chấm công giữ nguyên."); thay = null; _duan = null; ve(); }, function (m) { b.disabled = false; thongBao(m, true); }); };
                        });
                        return;
                    }
                    var demEl = gy.querySelector(".ql-ckdem"), btnTh = gy.querySelector(".ql-ckthem"), btnCa = gy.querySelector(".ql-ckca");
                    var soCk = function () { return [].slice.call(gy.querySelectorAll("input[data-ns]:checked:not(:disabled)")); };
                    var demCk = function () { var n = soCk().length; if (demEl) demEl.textContent = n ? "Đã chọn " + n + " người" : "Chưa chọn"; if (btnTh) { btnTh.disabled = !n; btnTh.textContent = n ? "Thêm " + n + " người" : "Thêm"; } };
                    if (btnCa) btnCa.onclick = function () { gy.querySelectorAll("input[data-ns]:not(:disabled)").forEach(function (c) { c.checked = true; }); demCk(); };
                    gy.addEventListener("change", demCk);
                    if (btnTh) btnTh.onclick = function () {
                        var ds = soCk().map(function (c) { return { ns: c.dataset.ns, ten: c.dataset.ten }; }); if (!ds.length) return;
                        btnTh.disabled = true; btnTh.textContent = "Đang thêm…"; var quyen = muc | (cp ? 16 : 0), i = 0, loi = [];
                        (function tiep() {
                            if (i >= ds.length) { thongBao(loi.length ? ("Đã thêm " + (ds.length - loi.length) + "/" + ds.length + " người; chưa thêm được: " + loi.join(", ")) : ("Đã giao " + ds.length + " người quản lý chấm công."), !!loi.length); _duan = null; ve(); return; }
                            var it = ds[i++];
                            api("pq-cap", { NhanSuId: it.ns, DuAnId: duAnId, TatCa: 0, Quyen: quyen }).then(tiep, function () { loi.push(it.ten); tiep(); });
                        })();
                    };
                    demCk();
                }, function (m) { gy.innerHTML = "<div class='ql-tt do'>" + esc(m) + "</div>"; });
            };
            q.oninput = function () { clearTimeout(hen); hen = setTimeout(tim, 300); };
            q.onkeydown = function (e) {
                if (e.key === "Escape") { if (!q.value && thay) datThay(null); q.value = ""; gy.hidden = true; }
                if (e.key === "Enter") {
                    e.preventDefault();
                    if (thay) { var b = gy.querySelector("button[data-ns]:not([disabled])"); if (b) b.click(); return; }
                    var th = gy.querySelector(".ql-ckthem:not(:disabled)"); if (th) { th.click(); return; }   // có người đã tick → Thêm
                    var c = gy.querySelector("input[data-ns]:not(:disabled)"); if (c) { c.checked = true; gy.dispatchEvent(new Event("change")); }   // chưa tick → tick người đầu
                }
            };
            document.addEventListener("click", function dong(e) { if (!host.isConnected) return document.removeEventListener("click", dong); if (!e.target.closest(".ql-o")) gy.hidden = true; });
        }
        host.innerHTML = "<div class='cnql'><div class='ql-rong' style='color:var(--font-color,#7a869c)'>Đang tải…</div></div>";
        ve();
    }

    /* ---------- 05/12: ĐIỀU HÀNH CHẤM CÔNG HÔM NAY — một màn cho người quản lý / ceo ----------
       NV công ty (chấm vào/ra, đi muộn, thiếu ra, nghỉ phép, xin nghỉ, làm tại nhà, hiện trường) + thời vụ theo dự án.
       Bấm ô tổng hợp để lọc; Nhắc (từng người / tất cả chưa chấm); Duyệt đơn xin nghỉ; mở dự án thời vụ. Lệnh hn-tongquan / hn-nhac. */
    /* 14/12 Đợt 2 (điểm danh theo vai trò): 4 trạng thái màu dịu — sb-theme-chuan.css mục 17. Trong ngày KHÔNG BAO GIỜ ghi «Vắng không phép»:
       chưa chấm hôm nay = «Chưa ghi nhận» (amber); ngày đã qua không chấm, không đơn = «Vắng chưa giải trình» (rose). Nghỉ chỉ nhãn chung, không lý do. */
    function ttHuy(loai, chu, title) { return "<span class='sb-tt sb-tt--" + loai + "'" + (title ? " title='" + esc(title) + "'" : "") + ">" + esc(chu) + "</span>"; }
    function ttHn(code, ngay) {
        var qua = !!ngay && ngay < homNay();
        if (code === "CHUA") return qua ? ttHuy("vang", "Vắng chưa giải trình", "Ngày đã qua, không có chấm công và không có đơn") : ttHuy("chua", "Chưa ghi nhận", "Đã quá giờ vào ca, chưa chấm công và chưa có đơn");
        if (code === "NGHI") return ttHuy("nghi", "Nghỉ phép");
        if (code === "NGAYNGHI") return ttHuy("nghi", "Ngày nghỉ");
        if (code === "WFH") return ttHuy("wfh", "Làm từ xa / công tác");
        if (code === "XINNGHI") return ttHuy("cho", "Xin nghỉ – chờ duyệt");
        var tt = HN_TT[code] || ["xam", code]; return "<span class='hn-nhan " + tt[0] + "'>" + tt[1] + "</span>";
    }
    /* 14/12 Workforce Đợt C — KHỐI «AI CÓ MẶT HÔM NAY» (Who's In / Out) đầu Trang chủ: cùng nguồn bảng công khai (ctytd-congkhai, đã ẩn giờ theo quyền Đợt 1),
       mặc định PHÒNG CỦA TÔI, gạt «Cả công ty»; chỉ trạng thái (Có mặt / Công tác·WFH / Nghỉ / Chưa ghi nhận), không lý do nghỉ. Bấm → Công của tôi › bảng công khai.
       Không có dữ liệu (chưa có hồ sơ chấm công công ty / lệnh chưa deploy) → ẩn khối. */
    function aiCoMat(host) {
        if (!host) return; css(); cssHn(); cssTh();
        var st = { pham: "phong", d: null };
        try { st.pham = localStorage.getItem("sb.aicomat.pham") || "phong"; } catch (e) { }
        var tat = function (t) { var p = String(t || "").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2][0] : "") + (p[p.length - 1] || "?")[0]).toUpperCase(); };
        var loai = function (x) { var t = x.TrangThai; return t === "WFH" || x.Noi === "WFH" || x.Noi === "CT" ? "wfh" : t === "VAO" || t === "DU" ? "ok" : t === "NGHI" || t === "XINNGHI" ? "nghi" : t === "CHUA" ? "chua" : ""; };
        function ve() {
            var d = st.d, ds = d.Ds || [], toi = ds.filter(function (x) { return x.LaToi; })[0], pb = toi && toi.PhongBan;
            var xem = st.pham === "phong" && pb ? ds.filter(function (x) { return x.PhongBan === pb; }) : ds;
            if (!ds.length) { host.hidden = true; return; }
            var nhom = { ok: [], wfh: [], nghi: [], chua: [] };
            xem.forEach(function (x) { var l = loai(x); if (nhom[l]) nhom[l].push(x); });
            var hang = [["ok", "Có mặt"], ["wfh", "Công tác / WFH"], ["nghi", "Nghỉ"], ["chua", "Chưa ghi nhận"]].filter(function (h) { return nhom[h[0]].length; }).map(function (h) {
                var ng = nhom[h[0]], toiDa = 14;
                return "<div class='acm-hang'><span class='sb-tt sb-tt--" + h[0] + "'>" + esc(h[1]) + " · " + ng.length + "</span><span class='acm-av'>" +
                    ng.slice(0, toiDa).map(function (x) { return "<span class='hn-av acm-o sb-tt--" + h[0] + (x.LaToi ? " toi" : "") + "' title='" + esc(x.HoTen + (st.pham !== "phong" ? " · " + (x.PhongBan || "") : "")) + "'>" + esc(tat(x.HoTen)) + "</span>"; }).join("") +
                    (ng.length > toiDa ? "<span class='acm-them'>+" + (ng.length - toiDa) + "</span>" : "") + "</span></div>";
            }).join("");
            // 15/12: dải tỉ lệ 4 trạng thái (màu trạng thái chung của theme) — nhìn nhanh, bớt đơn điệu
            var tong = xem.length || 1, thanh = ["ok", "wfh", "nghi", "chua"].filter(function (k) { return nhom[k].length; }).map(function (k) {
                return "<i class='sb-tt--" + k + "' style='flex:" + nhom[k].length + "' title='" + Math.round(100 * nhom[k].length / tong) + "%'></i>";
            }).join("");
            if (thanh) hang = "<div class='acm-thanh' aria-hidden='true'>" + thanh + "</div>" + hang;
            host.hidden = false;
            host.innerHTML = "<div class='acm-dau'><b><i class='fas fa-user-friends' aria-hidden='true'></i> Ai có mặt hôm nay</b>" +
                (pb ? "<span class='th-gat acm-gat' role='group' aria-label='Phạm vi'><button type='button' data-p='phong' aria-pressed='" + (st.pham === "phong") + "'>" + esc(pb) + "</button><button type='button' data-p='cty' aria-pressed='" + (st.pham !== "phong") + "'>Cả công ty</button></span>" : "") +
                "<a class='acm-xem' href='/Home/Index?tab=congtoi'>Bảng công khai <i class='fas fa-chevron-right' aria-hidden='true'></i></a></div>" +
                thanhTomTat(xem, d.Ngay) + (hang ? "<div class='acm-ds'>" + hang + "</div>" : "");
            host.querySelectorAll("[data-p]").forEach(function (b) { b.onclick = function () { st.pham = b.dataset.p; try { localStorage.setItem("sb.aicomat.pham", st.pham); } catch (e) { } ve(); }; });
        }
        api("ctytd-congkhai", { Ngay: homNay() }).then(function (d) { if (!host.isConnected) return; st.d = d || {}; ve(); }, function () { host.hidden = true; });
    }
    /* 14/12 Đợt 3 — QUẢN LÝ THEO NGOẠI LỆ: thanh tóm tắt một dòng «Hôm nay: 18 Có mặt • 2 Nghỉ phép • 1 Công tác/WFH • 1 Chưa ghi nhận» (đếm theo danh sách đang lọc phòng ban / ca)
       + huy hiệu chỉ cho ngoại lệ: đỏ = vắng chưa giải trình, vàng = đi muộn lặp lại vượt ngưỡng (Cấu hình chung CC_NHAC_TUDONG MuonLapSoLan / MuonLapSoNgay, SQL đếm). */
    function thanhTomTat(ds, ngay) {
        var n = { cm: 0, np: 0, wf: 0, ch: 0 }, qua = !!ngay && ngay < homNay();
        ds.forEach(function (x) {
            var t = x.TrangThai;
            if (t === "WFH" || x.Noi === "WFH" || x.Noi === "CT") n.wf++;
            else if (t === "VAO" || t === "DU") n.cm++;
            else if (t === "NGHI" || t === "XINNGHI") n.np++;
            else if (t === "CHUA") n.ch++;
        });
        var m = [[n.cm, "Có mặt", "ok", "fa-user-check"], [n.np, "Nghỉ phép", "nghi", "fa-umbrella-beach"], [n.wf, "Công tác / WFH", "wfh", "fa-laptop-house"], [n.ch, qua ? "Vắng chưa giải trình" : "Chưa ghi nhận", qua ? "vang" : "chua", qua ? "fa-user-times" : "fa-user-clock"]];
        return "<div class='sb-tomtat-ngay' role='status'><b>" + (qua ? "Ngày " + esc(ngay.slice(8) + "/" + ngay.slice(5, 7)) : "Hôm nay") + ":</b>" + m.filter(function (o, i) { return i === 0 || o[0]; }).map(function (o) {
            return "<span class='tt-muc tt-" + o[2] + "'><i class='fas " + o[3] + "' aria-hidden='true'></i><b>" + o[0] + "</b> " + o[1] + "</span>";
        }).join("<span class='tt-cham' aria-hidden='true'>•</span>") + "</div>";
    }
    /* 14/12 Đợt 4 — TOOLTIP CHUẨN ô ngày (ma trận 1–31): «T2, 08/12 · Làm việc» / «Vào: 08:32 – Ra: 17:45» / «8,5 giờ · Muộn 17′» / ghi chú.
       Gắn bằng data-sbtip (nhiều dòng \n); bộ hiện tooltip chung bên dưới (rê chuột / Tab tới ô), CSS .sb-tip ở sb-theme-chuan.css mục 18. */
    function tipNgay(o, ten, ngay, them) {
        o = o || {};
        var d = ngay ? new Date(ngay + "T00:00:00") : null, thu = d ? ["CN", "T2", "T3", "T4", "T5", "T6", "T7"][d.getDay()] + ", " + ngay.slice(8, 10) + "/" + ngay.slice(5, 7) : "";
        var gio = o.g != null && o.g !== "" ? String(o.g).replace(".", ",") + " giờ" : "";
        var l = [(thu ? thu + " · " : "") + (ten || "—"),
                 o.v || o.r ? "Vào: " + (o.v || "—") + " – Ra: " + (o.r || "chưa có") : "",
                 [gio, o.mu ? "Muộn " + o.mu + "′" : "", o.vs ? "Về sớm " + o.vs + "′" : ""].filter(Boolean).join(" · "),
                 o.s ? "Đã sửa tay" : ""].concat(them || []);
        return l.filter(Boolean).join("\n");
    }
    (function () {
        if (window.__sbTip) return; window.__sbTip = 1;
        var el = null, cur = null;
        function an() { cur = null; if (el) el.style.display = "none"; }
        function hien(t) {
            if (t === cur) return; cur = t;
            if (!el) { el = document.createElement("div"); el.className = "sb-tip"; el.setAttribute("role", "tooltip"); document.body.appendChild(el); }
            el.textContent = t.getAttribute("data-sbtip"); el.style.display = "block";
            var r = t.getBoundingClientRect(), bw = el.offsetWidth, bh = el.offsetHeight, x = Math.min(Math.max(8, r.left + r.width / 2 - bw / 2), innerWidth - bw - 8), y = r.bottom + 6;
            if (y + bh > innerHeight - 8) y = Math.max(8, r.top - bh - 6); y = Math.max(8, Math.min(y, innerHeight - bh - 8));
            el.style.left = x + "px"; el.style.top = y + "px";
        }
        function bat(e) { var t = e.target && e.target.closest ? e.target.closest("[data-sbtip]") : null; if (t && t.getAttribute("data-sbtip")) hien(t); else an(); }
        document.addEventListener("mouseover", bat); document.addEventListener("focusin", bat);
        document.addEventListener("scroll", an, true); document.addEventListener("keydown", function (e) { if (e.key === "Escape") an(); });
    })();
    function huyCanhBao(x, nNgay) {
        if (!x) return "";
        // 14/12 Workforce Đợt E: dấu hiệu làm việc quá sức (fn_CC_KietSuc) — máy chủ chỉ trả cho quản lý / nhân sự, không cho chính người đó; nhãn nhẹ, không phải lỗi
        var ks = x.KietSuc ? "<span class='sb-tt sb-tt--nghi' title='" + esc("Dấu hiệu làm việc quá sức — " + (x.KietSucNd || "") + ". Gợi ý: trao đổi riêng, sắp xếp lại việc / nghỉ bù. Không ảnh hưởng điểm.") + "'><i class='fas fa-battery-quarter' aria-hidden='true'></i> Làm việc nhiều " + esc(String(x.KietSucNd || "").split(":")[0]) + "</span>" : "";
        if (!x.CanhBao) return ks;
        nNgay = nNgay || 30;
        if (x.CanhBao === "vang") return "<span class='sb-tt sb-tt--vang' title='Ngày không có chấm công và chưa có đơn bổ sung trong " + nNgay + " ngày qua'><i class='fas fa-exclamation-circle' aria-hidden='true'></i> Vắng chưa giải trình " + x.SoVang + " ngày</span>" + ks;
        return "<span class='sb-tt sb-tt--chua' title='Số lần đi muộn chưa có giải trình được duyệt trong " + nNgay + " ngày qua (vượt ngưỡng cấu hình)'><i class='fas fa-history' aria-hidden='true'></i> Đi muộn " + x.SoMuon + " lần / " + nNgay + " ngày</span>" + ks;
    }
    var HN_TT = { CHUA: ["do", "Chưa chấm"], XINNGHI: ["cam", "Xin nghỉ – chờ duyệt"], VAO: ["xanh", "Đang làm"], DU: ["ok", "Đủ vào / ra"], NGHI: ["xam", "Nghỉ phép"], WFH: ["xanh", "Làm tại nhà"],
        CHOMAY: ["xam", "Chờ dữ liệu máy chấm công"], NGAYNGHI: ["xam", "Ngày nghỉ"] };   // 10/12 Đợt 2: chờ máy chấm công · Đợt 3: Thứ 7 / lễ theo chính sách ngày công
    /* 10/12/2026 Đợt 2: SỬA GIỜ VÀO / RA tại dòng (ctytd-suagio) — lý do bắt buộc, lịch sử + phục hồi theo lần (ctytd-lichsu / ctytd-phuchoi).
       Máy chủ kiểm quyền (cấp dưới hoặc Sửa/Duyệt Quản lý chấm công, không tự sửa của mình), tháng đã chốt chi trả chỉ CEO. Có nút ✕, Esc, bấm nền để đóng. */
    function suaGio(x, ngay, xong) {
        css(); cssHn();   // 15/12: mở thẳng từ «Điểm danh hôm nay» khi chưa mở màn chấm công nào vẫn đủ kiểu dáng
        var o = document.createElement("div"); o.className = "cn-xem cn-hoi"; o.style.zIndex = 1080; o.setAttribute("role", "dialog"); o.setAttribute("aria-label", "Sửa giờ chấm công");
        o.innerHTML = "<div class='hn-sg'><button type='button' class='hn-sg-x' aria-label='Đóng'><i class='fa fa-times'></i></button>" +
            "<h4><i class='fa fa-user-clock' style='color:var(--primary-color)' aria-hidden='true'></i> Giờ chấm công · " + esc(x.HoTen) + "<br><small style='font-weight:400'>ngày " + esc(ngay.slice(8) + "/" + ngay.slice(5, 7) + "/" + ngay.slice(0, 4)) + "</small></h4>" +
            (x.CoSua ? "<div class='hn-sg-o'><label>Giờ vào<input type='time' class='sg-v' data-no-vi value='" + esc(x.GioVao || "") + "'></label><label>Giờ ra<input type='time' class='sg-r' data-no-vi value='" + esc(x.GioRa || "") + "'></label></div>" +
                "<label>Lý do sửa (bắt buộc)<textarea class='sg-ly' rows='2' maxlength='500' placeholder='Ví dụ: quên chấm ra, đã xác nhận với trưởng phòng'></textarea></label>" +
                "<div class='hn-sg-nut'><button type='button' class='cn-nut sg-huy'>Huỷ</button><button type='button' class='cn-nut chinh sg-luu'><i class='fa fa-save'></i> Lưu</button></div>" : "") +
            "<div class='hn-sg-ls'><b>Lịch sử sửa giờ</b><div><span><small>Đang tải…</small></span></div></div></div>";
        var dong = function () { document.removeEventListener("keydown", phim); o.remove(); };
        var phim = function (e) { if (e.key === "Escape") dong(); };
        document.addEventListener("keydown", phim);
        o.addEventListener("click", function (e) { if (e.target === o) dong(); });
        o.querySelector(".hn-sg-x").onclick = dong;
        var q = function (c) { return o.querySelector(c); };
        if (q(".sg-huy")) q(".sg-huy").onclick = dong;
        var gio = function (v) { return v ? v.slice(0, 5) : "—"; };
        var veLs = function () {
            api("ctytd-lichsu", { TkId: x.TkId, Ngay: ngay }).then(function (ds) {
                var LO = { SUA: "Sửa", TAO: "Thêm mới", PHUCHOI: "Phục hồi" };
                q(".hn-sg-ls").innerHTML = "<b>Lịch sử sửa giờ</b>" + (ds && ds.length ? ds.map(function (l) {
                    return "<div><span><b>" + (LO[l.Loai] || l.Loai) + "</b> " + (l.Loai === "TAO" ? "chưa có giờ" : gio(l.VaoCu) + "–" + gio(l.RaCu)) + " → " + gio(l.VaoMoi) + "–" + gio(l.RaMoi) +
                        (l.SauChi ? " <span class='hn-nhan do'>sau chốt chi trả</span>" : "") + "<br><small>" + esc(l.NguoiSua || "") + " · " + esc((l.NgaySua || "").slice(11) + " " + (l.NgaySua || "").slice(8, 10) + "/" + (l.NgaySua || "").slice(5, 7)) + " · " + esc(l.LyDo || "") + "</small></span>" +
                        (l.CoPhucHoi ? "<button type='button' class='cn-nut' data-ph='" + esc(l.Id) + "' title='Đưa giờ về như trước lần này'><i class='fa fa-undo'></i> Phục hồi</button>" : "") + "</div>";
                }).join("") : "<div><span><small>Chưa có lần sửa nào.</small></span></div>");
                o.querySelectorAll("[data-ph]").forEach(function (b) { b.onclick = function () {
                    hoi("Phục hồi giờ chấm công về như trước lần sửa này? (lần phục hồi cũng được lưu lịch sử)", "Phục hồi").then(function (co) {
                        if (!co) return;
                        api("ctytd-phuchoi", { Id: b.dataset.ph }).then(function () { thongBao("Đã phục hồi giờ chấm công."); dong(); if (xong) xong(); }, function (m) { thongBao(m, true); });
                    });
                }; });
            }, function (m) { q(".hn-sg-ls").innerHTML = "<b>Lịch sử sửa giờ</b><div><span class='loi'>" + esc(m) + "</span></div>"; });
        };
        if (q(".sg-luu")) q(".sg-luu").onclick = function () {
            var v = q(".sg-v").value, r = q(".sg-r").value, ly = q(".sg-ly").value.trim();
            if (!v) { thongBao("Nhập giờ vào.", true); q(".sg-v").focus(); return; }
            if (r && r <= v) { thongBao("Giờ ra phải sau giờ vào.", true); q(".sg-r").focus(); return; }
            if (ly.length < 5) { thongBao("Ghi lý do sửa (ít nhất 5 ký tự).", true); q(".sg-ly").focus(); return; }
            var b = this; b.disabled = true;
            api("ctytd-suagio", { TkId: x.TkId, Ngay: ngay, GioVao: v, GioRa: r, LyDo: ly }).then(function (k) {
                thongBao("Đã lưu giờ chấm công" + (k && k.SauChi ? " (tháng đã chốt chi trả — đã đánh dấu)" : "") + ".");
                dong(); if (xong) xong();
            }, function (m) { b.disabled = false; thongBao(m, true); });
        };
        document.body.appendChild(o);
        if (q(".sg-v")) q(".sg-v").focus();
        veLs();
    }
    /* 10/12/2026 Đợt 2: BẢNG CHẤM CÔNG CÔNG KHAI (chủ dự án: «công khai cho mọi nhân viên công ty, ai chưa chấm công thì cảnh báo») — Trang chủ › Công của tôi.
       ctytd-congkhai: cả công ty, chỉ trạng thái / giờ vào ra / nơi (không vị trí, ảnh, sai lệch). Ngày có chấm công dự án = đã chấm. Bản thân chưa chấm → khung đỏ
       + nút chấm ngay; chuông tự động do job sp_CC_CongTy_NhacTuDong. Lệnh chưa có (chưa deploy) → ẩn khối, không báo lỗi. */
    /* 15/12/2026 MAYTT-1512: máy chấm công vừa có lượt mới (_Layout phát «sb:maychamcong») → tải lại màn đang mở.
       Gộp nhiều lượt liền nhau, lệch ngẫu nhiên giữa các máy, cách nhau ≥ 8 giây; đang gõ / chọn trong màn thì chờ xong mới tải. Hỏi lại định kỳ vẫn giữ làm dự phòng. */
    function ngheMay(host, dangXem, tai) {
        var hen = 0, cuoi = 0;
        function chay() {
            hen = 0;
            if (!host.isConnected) { $(document).off("sb:maychamcong", den); return; }
            if (document.hidden || !dangXem()) return;
            var a = document.activeElement;
            if (a && host.contains(a) && /^(INPUT|SELECT|TEXTAREA)$/.test(a.tagName)) { hen = setTimeout(chay, 4000); return; }
            cuoi = Date.now(); tai();
        }
        function den() { if (!hen) hen = setTimeout(chay, Math.max(8000 - (Date.now() - cuoi), 0) + 300 + Math.random() * 1500); }
        $(document).on("sb:maychamcong", den);
    }
    function congKhai(host) {
        if (!host) return; css(); cssHn();
        var sk = { ngay: homNay(), loc: "", pb: "", tim: "", d: null };
        var bo = function (v) { return String(v || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").trim(); };
        var tat = function (t) { var p = String(t || "").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2][0] : "") + (p[p.length - 1] || "?")[0]).toUpperCase(); };
        var NOI2 = { CTY: "tại công ty", WFH: "làm từ xa", CT: "công tác", HT: "hiện trường", DA: "dự án" };
        var LOC = { DACHAM: function (x) { return x.TrangThai === "VAO" || x.TrangThai === "DU"; }, CHUA: function (x) { return x.TrangThai === "CHUA"; },
                    CHOMAY: function (x) { return x.TrangThai === "CHOMAY"; }, MUON: function (x) { return x.Muon > 0; },
                    NGHI: function (x) { return x.TrangThai === "NGHI" || x.TrangThai === "XINNGHI"; },
                    NGOAIVP: function (x) { return x.TrangThai === "WFH" || ["WFH", "CT", "HT", "DA"].indexOf(x.Noi) >= 0; },
                    CANHBAO: function (x) { return !!(x.CanhBao || x.KietSuc); } };   // 14/12 Đợt 3 (+ Đợt E làm việc quá sức)
        function veToi(d) {
            var t = d.Toi, homnay = d.Ngay === homNay();
            if (!t || !homnay || d.ChuNhat) return "";
            if (d.HeSoNgay === 0 && (t.TrangThai === "NGAYNGHI" || !t.GioVao)) return "<div class='hn-bao xam'><i class='fa fa-umbrella-beach' aria-hidden='true'></i><div><b>Hôm nay là ngày nghỉ" + (d.TenNgayNghi ? " · " + esc(d.TenNgayNghi) : "") + "</b><small>Không cần chấm công. Nếu bạn đi làm hôm nay, cứ chấm như ngày thường — sẽ ghi nhận là làm ngày nghỉ.</small></div></div>";
            var nut = "<a class='cn-nut chinh' href='/ChamCongTaiHienTruong/Index'><i class='fa fa-fingerprint'></i> Chấm công ngay</a>";
            if (t.TrangThai === "CHUA") return "<div class='hn-bao do' role='alert'><i class='fa fa-exclamation-circle' aria-hidden='true'></i><div><b>Bạn chưa chấm công hôm nay</b><small>Ca bắt đầu " + esc(d.CaBd) +
                ". Chấm tại công ty, làm từ xa, công tác hoặc ở dự án đều được ghi nhận. Nghỉ / quên chấm thì gửi đơn ở lịch «Công của tôi» bên dưới.</small></div>" + nut + "</div>";
            if (t.TrangThai === "CHOMAY") return "<div class='hn-bao xam'><i class='fa fa-fingerprint' aria-hidden='true'></i><div><b>Đang chờ dữ liệu máy chấm công</b><small>Máy chấm công chưa gửi lượt nào hôm nay. Nếu bạn đã chấm bằng máy, giờ sẽ tự hiện khi máy gửi lên; chưa chấm thì chấm trên điện thoại.</small></div>" + nut + "</div>";
            if (t.ThieuRa) return "<div class='hn-bao cam' role='alert'><i class='fa fa-sign-out-alt' aria-hidden='true'></i><div><b>Bạn chưa chấm giờ ra</b><small>Đã vào lúc " + esc(t.GioVao || "") + ". Chấm ra trên điện thoại; đã về mà quên thì gửi «Bổ sung công».</small></div>" + nut + "</div>";
            if (t.TrangThai === "VAO" || t.TrangThai === "DU") return "<div class='hn-bao ok'><i class='fa fa-check-circle' aria-hidden='true'></i><div><b>Bạn đã chấm công" + (t.GioVao ? " · vào " + esc(t.GioVao) : "") + (t.GioRa ? " – ra " + esc(t.GioRa) : "") + "</b><small>" +
                (t.Noi === "DA" && t.DuAn ? "Ghi nhận theo chấm công dự án " + esc(t.DuAn) + "." : (t.Muon > 0 ? "Đi muộn " + t.Muon + " phút." : "Cảm ơn bạn đã chấm công đúng giờ.")) + "</small></div></div>";
            return "";
        }
        function ve() {
            var d = sk.d, t = d.The || {}, tim = bo(sk.tim), ds = (d.Ds || []).filter(function (x) {
                if (sk.pb && x.PhongBan !== sk.pb) return false;
                if (sk.loc && !LOC[sk.loc](x)) return false;
                return !tim || bo(x.HoTen + " " + x.PhongBan).indexOf(tim) >= 0;
            }), nhom = {}, thu = [], pbs = [];
            (d.Ds || []).forEach(function (x) { if (pbs.indexOf(x.PhongBan) < 0) pbs.push(x.PhongBan); }); pbs.sort();
            ds.forEach(function (x) { if (!nhom[x.PhongBan]) { nhom[x.PhongBan] = []; thu.push(x.PhongBan); } nhom[x.PhongBan].push(x); });
            var O = [["DACHAM", "Đã chấm", "DaCham", "ok"], ["CHUA", "Chưa chấm", "ChuaCham", "do"], ["MUON", "Đi muộn", "DiMuon", "cam"], ["NGHI", "Nghỉ phép", "Nghi", ""], ["NGOAIVP", "Ngoài văn phòng", "NgoaiVP", "xanh"]];
            if (t.ChoMay) O.splice(2, 0, ["CHOMAY", "Chờ máy chấm công", "ChoMay", ""]);
            var nCb = (d.Ds || []).filter(function (x) { return !!(x.CanhBao || x.KietSuc); }).length;   // 14/12 Đợt 3: chỉ có khi người xem quản lý ai đó vượt ngưỡng
            if (nCb) { t = $.extend({}, t, { CanhBao: nCb }); O.unshift(["CANHBAO", "Cần chú ý", "CanhBao", "do"]); }
            host.innerHTML = "<div class='cnhn'><div class='hn-dau'><b><i class='fa fa-users' style='color:var(--primary-color)' aria-hidden='true'></i> Chấm công " + (d.Ngay === homNay() ? "hôm nay" : "ngày") + " · toàn công ty" + (d.HeSoNgay === 0 ? " <span style='font-weight:400;color:var(--text-muted,#6b7785)'>· " + esc(d.TenNgayNghi || "ngày nghỉ") + "</span>" : "") + "</b>" +
                "<input type='date' class='hn-ngay' max='" + homNay() + "' value='" + esc(sk.ngay) + "' aria-label='Ngày'>" +
                (pbs.length > 1 ? "<select class='hn-pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option>" + pbs.map(function (k) { return "<option" + (k === sk.pb ? " selected" : "") + ">" + esc(k) + "</option>"; }).join("") + "</select>" : "") +
                "<button type='button' class='cn-nut hn-tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button></div>" + veToi(d) +
                thanhTomTat((d.Ds || []).filter(function (x) { return !sk.pb || x.PhongBan === sk.pb; }), d.Ngay) +
                "<div class='hn-o ck' role='group' aria-label='Lọc'>" + O.map(function (o) { return "<button type='button' data-loc='" + o[0] + "' class='" + ((t[o[2]] || 0) ? o[3] : "") + (sk.loc === o[0] ? " on" : "") + "'><b>" + (t[o[2]] || 0) + "</b><span>" + o[1] + "</span></button>"; }).join("") + "</div>" +
                "<div class='hn-tim'><input type='search' class='hn-q' placeholder='Tìm tên, phòng ban…' value='" + esc(sk.tim) + "' aria-label='Tìm'></div>" +
                // 14/12 XEMGIO-1412: giờ của đồng nghiệp chỉ gửi cho người được xem (quản lý trực tiếp / dự án / chấm công / ceo)
                (d.XemGioTatCa === false ? "<div class='hn-goiy'><i class='fas fa-user-lock' aria-hidden='true'></i> Giờ vào / ra của đồng nghiệp chỉ hiện với quản lý trực tiếp, quản lý dự án, quản lý chấm công và ceo.</div>" : "") +
                "<div class='hn-ds'>" + (thu.length ? thu.map(function (k) {
                    return "<div class='hn-nhom' style='cursor:default'>" + esc(k) + "<small>" + nhom[k].length + " người</small></div>" + nhom[k].map(function (x) {
                        return "<div class='hn-dong ck" + (x.LaToi ? " toi" : "") + "'><span class='hn-av'>" + esc(tat(x.HoTen)) + "</span><div class='hn-than'><b>" + esc(x.HoTen) + (x.LaToi ? " <small style='display:inline'>(bạn)</small>" : "") + "</b><small>" +
                            ttHn(x.TrangThai, d.Ngay) + huyCanhBao(x, d.MuonLapSoNgay) + (x.Muon > 0 ? "<span class='hn-nhan cam'>muộn " + x.Muon + "′</span>" : "") + (x.VeSom > 0 ? "<span class='hn-nhan cam'>về sớm " + x.VeSom + "′</span>" : "") +
                            (x.ThieuRa ? "<span class='hn-nhan cam'>thiếu giờ ra</span>" : "") + (x.Noi === "DA" && x.DuAn ? "chấm công dự án " + esc(x.DuAn) : (x.Noi && NOI2[x.Noi] && x.Noi !== "CTY" ? esc(NOI2[x.Noi]) : "")) + "</small></div>" +
                            "<span class='hn-gio2'>" + (x.GioVao ? esc(x.GioVao) + (x.GioRa ? "<br>" + esc(x.GioRa) : "") : "") + "</span></div>";
                    }).join("");
                }).join("") : "<div class='hn-rong'>" + ((d.Ds || []).length ? "Không có ai khớp bộ lọc." : "Không có dữ liệu.") + "</div>") + "</div></div>";
            var q = function (c) { return host.querySelector(c); };
            q(".hn-ngay").onchange = function () { sk.ngay = this.value || homNay(); tai(); };
            q(".hn-tai").onclick = tai;
            if (q(".hn-pb")) q(".hn-pb").onchange = function () { sk.pb = this.value; ve(); };
            host.querySelectorAll("[data-loc]").forEach(function (b) { b.onclick = function () { sk.loc = sk.loc === b.dataset.loc ? "" : b.dataset.loc; ve(); }; });
            var hen; q(".hn-q").oninput = function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { sk.tim = v; ve(); var n = q(".hn-q"); if (n) { n.focus(); n.setSelectionRange(v.length, v.length); } }, 250); };
        }
        function tai() {
            api("ctytd-congkhai", { Ngay: sk.ngay }).then(function (d) { if (!host.isConnected) return; sk.d = d; ve(); },
                function (m) { host.innerHTML = /không hợp lệ|Could not find/i.test(String(m || "")) ? "" : "<div class='cnhn'><div class='hn-rong' style='padding:16px'>" + esc(m) + "</div></div>"; });
        }
        tai();
        ngheMay(host, function () { return sk.ngay === homNay() && !!host.offsetParent && !!sk.d; }, tai);
        var hen2 = setInterval(function () { if (!host.isConnected) { clearInterval(hen2); return; } if (!document.hidden && sk.ngay === homNay() && host.offsetParent && sk.d) tai(); }, 60000);
    }
    /* 10/12/2026 Đợt 3: TỔNG HỢP CHẤM CÔNG CÔNG TY THEO KỲ (ctytd-tonghop) — nút gạt «Hôm nay | Tổng hợp theo kỳ» ở tab Hôm nay.
       Mỗi ngày = kết quả màn Hôm nay (máy chủ lưu CC_CONGTY_NGAY, tự tính lại ngày có sửa). Thứ 7 / Chủ nhật / ngày lễ theo chính sách ngày công mặc định là ngày nghỉ.
       Biểu đồ cột chồng theo ngày (Đã chấm · Nghỉ phép · Chờ máy · Chưa chấm) + danh sách người (bấm để xem từng ngày) + xuất CSV mở bằng Excel. */
    var TH_MA = { D: ["ok", "Đủ vào / ra"], V: ["xanh", "Đang làm"], M: ["cam", "Đi muộn"], R: ["cam2", "Thiếu giờ ra"], X: ["xanh", "Ngoài văn phòng / dự án"], C: ["do", "Chưa chấm"],
                  P: ["xam", "Nghỉ phép"], T: ["vang", "Chờ máy chấm công"], L: ["nghi", "Ngày nghỉ"], B: ["xanh", "Làm ngày nghỉ"], ".": ["rong", "Chưa trong danh sách"] };
    function tongHop(host, veHomNay, kyMo) {   // kyMo {tu, den}: 10/12 Đợt 6 — mở đúng kỳ (chuông báo cáo chuyên cần)
        if (!host) return; css(); cssHn(); cssTh();
        var p2 = function (n) { return ("0" + n).slice(-2); }, iso = function (d) { return d.getFullYear() + "-" + p2(d.getMonth() + 1) + "-" + p2(d.getDate()); };
        var hn = new Date(); hn.setHours(0, 0, 0, 0);
        var KY = {
            tuan: function () { var a = new Date(hn); a.setDate(a.getDate() - ((a.getDay() + 6) % 7)); return [iso(a), iso(hn)]; },
            thang: function () { return [iso(new Date(hn.getFullYear(), hn.getMonth(), 1)), iso(hn)]; },
            thangtruoc: function () { return [iso(new Date(hn.getFullYear(), hn.getMonth() - 1, 1)), iso(new Date(hn.getFullYear(), hn.getMonth(), 0))]; },
            quy: function () { return [iso(new Date(hn.getFullYear(), Math.floor(hn.getMonth() / 3) * 3, 1)), iso(hn)]; }
        };
        var TENKY = [["tuan", "Tuần này"], ["thang", "Tháng này"], ["thangtruoc", "Tháng trước"], ["quy", "Quý này"]];
        var st = { ky: "thang", tu: KY.thang()[0], den: KY.thang()[1], pb: "", tim: "", xep: "chua", mo: {}, d: null };
        if (kyMo && /^\d{4}-\d{2}-\d{2}$/.test(kyMo.tu || "") && /^\d{4}-\d{2}-\d{2}$/.test(kyMo.den || "") && kyMo.tu <= kyMo.den) { st.ky = ""; st.tu = kyMo.tu; st.den = kyMo.den; st.xep = "chuyencan"; }
        var bo = function (v) { return String(v || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").trim(); };
        var tat = function (t) { var p = String(t || "").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2][0] : "") + (p[p.length - 1] || "?")[0]).toUpperCase(); };
        var so = function (n) { return Number(n || 0).toLocaleString("vi-VN"); };
        var ngayVn = function (s) { var a = String(s || "").split("-"); return a.length === 3 ? a[2] + "/" + a[1] : s; };
        var THU = ["CN", "T2", "T3", "T4", "T5", "T6", "T7"];
        var tyLe = function (x) { var m = (x.NgayPhai || 0) - (x.Nghi || 0); return m > 0 ? Math.round(100 * (x.DaCham || 0) / m) : null; };
        var chuyenCan = function (x) { var m = (x.NgayPhai || 0) - (x.Nghi || 0); return m > 0 ? Math.max(0, Math.round(100 * ((x.DaCham || 0) - (x.Muon || 0) - (x.ThieuRa || 0)) / m)) : null; };   // Đợt 6: ngày đủ công đúng giờ / ngày phải làm
        var gat = "<div class='th-gat' role='tablist'><button type='button' role='tab' aria-selected='false' class='th-g-hn'>Hôm nay</button><button type='button' role='tab' aria-selected='true' class='on'>Tổng hợp theo kỳ</button></div>";
        function dsLoc() {
            var tim = bo(st.tim), ds = (st.d.Nguoi || []).filter(function (x) { return (!st.pb || x.PhongBan === st.pb) && (!tim || bo(x.HoTen + " " + x.PhongBan).indexOf(tim) >= 0); });
            var X = { chua: function (a, b) { return b.ChuaCham - a.ChuaCham || b.Muon - a.Muon; }, muon: function (a, b) { return b.Muon - a.Muon || b.PhutMuon - a.PhutMuon; },
                      tyle: function (a, b) { return (tyLe(a) === null ? 999 : tyLe(a)) - (tyLe(b) === null ? 999 : tyLe(b)); }, thieura: function (a, b) { return b.ThieuRa - a.ThieuRa; },
                      chuyencan: function (a, b) { return (chuyenCan(a) === null ? 999 : chuyenCan(a)) - (chuyenCan(b) === null ? 999 : chuyenCan(b)) || (b.ChuaGiaiTrinh || 0) - (a.ChuaGiaiTrinh || 0); },
                      ten: function (a, b) { return String(a.HoTen).localeCompare(String(b.HoTen), "vi"); } };
            return ds.sort(X[st.xep] || X.chua);
        }
        function veBieuDo(ngay) {
            // cột chồng số người theo ngày — chỉ ngày làm việc + ngày nghỉ có người làm; 4 trạng thái, khe 2px, bo 4px đỉnh, rê chuột xem số
            var cot = ngay.filter(function (n) { return n.HeSo > 0; });
            if (!cot.length) return "<div class='hn-rong'>Kỳ này không có ngày làm việc.</div>";
            var max = Math.max.apply(null, cot.map(function (n) { return n.DaCham + n.Nghi + n.ChoMay + n.ChuaCham; }).concat([1]));
            var S = [["DaCham", "th-c-ok", "Đã chấm"], ["Nghi", "th-c-xam", "Nghỉ phép"], ["ChoMay", "th-c-vang", "Chờ máy"], ["ChuaCham", "th-c-do", "Chưa chấm"]];
            var nhan = Math.max(1, Math.ceil(cot.length / 12));
            return "<div class='th-bd'><div class='th-chu'>" + S.map(function (s) { return "<span><i class='" + s[1] + "'></i>" + s[2] + "</span>"; }).join("") + "<small>số người mỗi ngày làm việc</small></div>" +
                "<div class='th-truc'><span>" + so(max) + "</span><span>" + so(Math.round(max / 2)) + "</span><span>0</span></div>" +
                "<div class='th-cots' style='--n:" + cot.length + "'>" + cot.map(function (n, i) {
                    var tong = n.DaCham + n.Nghi + n.ChoMay + n.ChuaCham, dd = new Date(n.Ngay + "T00:00:00");
                    var tip = THU[dd.getDay()] + " " + ngayVn(n.Ngay) + " · " + S.map(function (s) { return s[2] + " " + n[s[0]]; }).join(" · ") + (n.DiMuon ? " · đi muộn " + n.DiMuon : "") + (n.ThieuRa ? " · thiếu ra " + n.ThieuRa : "");
                    var segs = S.filter(function (s) { return n[s[0]] > 0; });
                    return "<div class='th-cot' tabindex='0' role='img' aria-label='" + esc(tip) + "' data-tip='" + esc(tip) + "'><div class='th-ong' style='height:" + (100 * tong / max).toFixed(1) + "%'>" +
                        segs.slice().reverse().map(function (s, k) { return "<i class='" + s[1] + (k === 0 ? " dau" : "") + "' style='flex:" + n[s[0]] + "'></i>"; }).join("") + "</div>" +
                        "<small>" + (i % nhan === 0 ? ngayVn(n.Ngay).slice(0, 2) : "") + "</small></div>";
                }).join("") + "</div><div class='th-tip' hidden></div></div>";
        }
        function veDai(x) {   // từng ngày của một người
            var ngay = st.d.Ngay || [], m = String(x.Ma || "");
            return "<div class='th-dai'>" + ngay.map(function (n, i) {
                var c = m.charAt(i) || ".", t = TH_MA[c] || TH_MA["."], dd = new Date(n.Ngay + "T00:00:00");
                return "<span class='th-o " + t[0] + "' title='" + esc(THU[dd.getDay()] + " " + ngayVn(n.Ngay) + ": " + (n.HeSo > 0 || c === "B" ? t[1] : (n.TenNghi || "Ngày nghỉ"))) + "'><small>" + THU[dd.getDay()] + "</small>" + ngayVn(n.Ngay).slice(0, 2) + "</span>";
            }).join("") + "</div><div class='th-chu nho'>" + ["D", "M", "R", "X", "C", "P", "T", "B", "L"].map(function (c) { return "<span><i class='th-o " + TH_MA[c][0] + "'></i>" + TH_MA[c][1] + "</span>"; }).join("") + "</div>";
        }
        // 10/12 Đợt 4: SO VỚI KỲ TRƯỚC — kỳ bắt đầu ngày 1 (tháng / quý) → cùng số ngày của tháng / quý trước; kỳ khác → cùng độ dài liền trước. Tải sau, không chặn màn.
        function kyTruoc() {
            var a = new Date(st.tu + "T00:00:00"), b = new Date(st.den + "T00:00:00"), lui = a.getDate() === 1 && /^(thang|thangtruoc|quy)$/.test(st.ky) ? (st.ky === "quy" ? 3 : 1) : 0, tu, den;
            if (lui) { tu = new Date(a.getFullYear(), a.getMonth() - lui, 1); var cuoi = new Date(a.getFullYear(), a.getMonth() - lui + 1 + (b.getMonth() - a.getMonth()) + 12 * (b.getFullYear() - a.getFullYear()), 0);
                       den = new Date(tu.getFullYear(), tu.getMonth() + (b.getMonth() - a.getMonth()) + 12 * (b.getFullYear() - a.getFullYear()), b.getDate()); if (den > cuoi || new Date(b.getFullYear(), b.getMonth() + 1, 0).getDate() === b.getDate()) den = cuoi; }   // kỳ hết tháng → hết tháng trước
            else if (st.ky === "tuan") { tu = new Date(a); tu.setDate(tu.getDate() - 7); den = new Date(b); den.setDate(den.getDate() - 7); }   // tuần này → cùng các thứ tuần trước
            else { var n = Math.round((b - a) / 864e5) + 1; den = new Date(a); den.setDate(den.getDate() - 1); tu = new Date(den); tu.setDate(tu.getDate() - n + 1); }
            return [iso(tu), iso(den)];
        }
        function taiTruoc() {
            var k = kyTruoc(), tu0 = st.tu, den0 = st.den;
            api("ctytd-tonghop", { TuNgay: k[0], DenNgay: k[1], TinhLai: 0 }).then(function (d) {
                if (!host.isConnected || st.tu !== tu0 || st.den !== den0) return; st.p = d; ve();
            }, function () { });
        }
        function tongNg(ng) { return ng.filter(function (x) { return !st.pb || x.PhongBan === st.pb; }).reduce(function (a, x) { ["NgayPhai", "DaCham", "ChuaCham", "Nghi", "Muon", "PhutMuon", "ThieuRa", "VeSom", "ChoMay"].forEach(function (k) { a[k] = (a[k] || 0) + (x[k] || 0); }); return a; }, {}); }
        function ssKy(moi, cu, tot, dv) {   // tot = 1: tăng là tốt; −1: giảm là tốt
            if (!st.p || moi == null || cu == null) return "";
            var d = moi - cu, ky = "kỳ trước " + ngayVn(st.p.TuNgay) + " – " + ngayVn(st.p.DenNgay) + ": " + so(cu) + (dv === " điểm" ? "%" : dv || "");
            if (!d) return "<em class='th-ss' title='" + esc(ky) + "'>= kỳ trước</em>";
            return "<em class='th-ss " + (d * tot > 0 ? "tot" : "xau") + "' title='" + esc(ky) + "'><i class='fa fa-caret-" + (d > 0 ? "up" : "down") + "' aria-hidden='true'></i> " + (d > 0 ? "tăng " : "giảm ") + so(Math.abs(d)) + (dv || "") + " so với kỳ trước</em>";
        }
        function ve() {
            var d = st.d, ng = d.Nguoi || [], ds = dsLoc(), pbs = [];
            ng.forEach(function (x) { if (pbs.indexOf(x.PhongBan) < 0) pbs.push(x.PhongBan); }); pbs.sort();
            var trongPb = ng.filter(function (x) { return !st.pb || x.PhongBan === st.pb; });
            var T = trongPb.reduce(function (a, x) { ["NgayPhai", "DaCham", "ChuaCham", "Nghi", "Muon", "PhutMuon", "ThieuRa", "VeSom", "ChoMay"].forEach(function (k) { a[k] = (a[k] || 0) + (x[k] || 0); }); return a; }, {});
            var Tp = st.p ? tongNg(st.p.Nguoi || []) : null, tlp = Tp ? tyLe(Tp) : null;
            var tl = tyLe(T), khong = trongPb.filter(function (x) { return x.NgayPhai > 0 && !x.DaCham && !x.Nghi && !x.LamNgayNghi && !x.DuAn; });
            var ngayDs = st.pb ? (d.Ngay || []).map(function (n, i) {   // lọc phòng ban → đếm lại theo ngày từ chuỗi mã
                var o = { Ngay: n.Ngay, HeSo: n.HeSo, TenNghi: n.TenNghi, DaCham: 0, Nghi: 0, ChoMay: 0, ChuaCham: 0, DiMuon: 0, ThieuRa: 0 };
                trongPb.forEach(function (x) { var c = String(x.Ma || "").charAt(i); if ("DVMRXB".indexOf(c) >= 0) o.DaCham++; if (c === "P") o.Nghi++; if (c === "T") o.ChoMay++; if (c === "C") o.ChuaCham++; if (c === "M") o.DiMuon++; if (c === "R") o.ThieuRa++; });
                return o; }) : (d.Ngay || []);
            host.innerHTML = "<div class='cnhn'>" + gat + "<div class='hn-dau'><b><i class='fa fa-chart-bar' style='color:var(--primary-color)' aria-hidden='true'></i> Tổng hợp chấm công " + ngayVn(d.TuNgay) + " – " + ngayVn(d.DenNgay) +
                " · " + d.SoNgayLam + " ngày làm việc" + (d.ToanCty ? "" : " · nhân viên cấp dưới") + "</b></div>" +
                "<div class='hn-dau th-ky'>" + TENKY.map(function (k) { return "<button type='button' class='cn-nut" + (st.ky === k[0] ? " on" : "") + "' data-ky='" + k[0] + "'>" + k[1] + "</button>"; }).join("") +
                "<input type='date' class='th-tu' value='" + esc(st.tu) + "' max='" + iso(hn) + "' aria-label='Từ ngày'><span aria-hidden='true'>–</span><input type='date' class='th-den' value='" + esc(st.den) + "' max='" + iso(hn) + "' aria-label='Đến ngày'>" +
                (pbs.length > 1 ? "<select class='th-pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option>" + pbs.map(function (k) { return "<option" + (k === st.pb ? " selected" : "") + ">" + esc(k) + "</option>"; }).join("") + "</select>" : "") +
                (d.ToanCty ? "<button type='button' class='cn-nut th-tinh' title='Tính lại cả kỳ (sau khi sửa đơn nghỉ, chấm công dự án…)'><i class='fas fa-sync-alt'></i> Tính lại</button>" : "") +
                "<button type='button' class='cn-nut th-xuat'><i class='fa fa-file-excel'></i> Xuất Excel</button></div>" +
                "<div class='hn-o th-so'>" +
                    "<div><b>" + (tl === null ? "—" : tl + "%") + "</b><span>Tỷ lệ đã chấm</span><small>" + so(T.DaCham) + " / " + so((T.NgayPhai || 0) - (T.Nghi || 0)) + " ngày-người (trừ nghỉ phép)</small>" + ssKy(tl, tlp, 1, " điểm") + "</div>" +
                    "<div class='" + (T.ChuaCham ? "do" : "") + "'><b>" + so(T.ChuaCham) + "</b><span>Ngày-người chưa chấm</span><small>" + (T.ChoMay ? so(T.ChoMay) + " chờ máy chấm công" : "&nbsp;") + "</small>" + (Tp ? ssKy(T.ChuaCham || 0, Tp.ChuaCham || 0, -1) : "") + "</div>" +
                    "<div class='" + (T.Muon ? "cam" : "") + "'><b>" + so(T.Muon) + "</b><span>Lượt đi muộn</span><small>" + so(T.PhutMuon) + " phút</small>" + (Tp ? ssKy(T.Muon || 0, Tp.Muon || 0, -1) : "") + "</div>" +
                    "<div class='" + (T.ThieuRa ? "cam" : "") + "'><b>" + so(T.ThieuRa) + "</b><span>Lượt thiếu giờ ra</span><small>" + so(T.VeSom) + " lượt về sớm</small>" + (Tp ? ssKy(T.ThieuRa || 0, Tp.ThieuRa || 0, -1) : "") + "</div></div>" +
                (khong.length ? "<div class='hn-bao cam'><i class='fa fa-user-slash' aria-hidden='true'></i><div><b>" + khong.length + " người không chấm công ngày nào trong kỳ</b><small>Nếu họ không phải chấm công (cộng tác viên, thực tập, làm ở dự án…), tắt «Chấm công» trong hồ sơ nhân sự để không bị tính thiếu và không nhận nhắc hằng ngày.</small></div><button type='button' class='cn-nut th-khong'>Xem</button></div>" : "") +
                veBieuDo(ngayDs) +
                "<div class='hn-dau' style='margin-top:12px'><b>Theo nhân viên <small style='font-weight:400;color:var(--text-muted,#6b7785)'>" + ds.length + " người</small></b>" +
                "<select class='th-xep' aria-label='Sắp xếp'>" + [["chua", "Chưa chấm nhiều nhất"], ["chuyencan", "Chuyên cần thấp nhất"], ["muon", "Đi muộn nhiều nhất"], ["thieura", "Thiếu giờ ra nhiều nhất"], ["tyle", "Tỷ lệ thấp nhất"], ["ten", "Theo tên"]].map(function (o) { return "<option value='" + o[0] + "'" + (st.xep === o[0] ? " selected" : "") + ">" + o[1] + "</option>"; }).join("") + "</select></div>" +
                "<div class='hn-tim'><input type='search' class='hn-q' placeholder='Tìm tên, phòng ban…' value='" + esc(st.tim) + "' aria-label='Tìm'></div>" +
                "<div class='hn-ds th-ds'>" + (ds.length ? ds.map(function (x) {
                    var t = tyLe(x), mo = !!st.mo[x.TkId];
                    return "<div class='th-ng" + (mo ? " mo" : "") + "'><button type='button' class='hn-dong th-dong' data-mo='" + esc(x.TkId) + "' aria-expanded='" + mo + "'><span class='hn-av'>" + esc(tat(x.HoTen)) + "</span>" +
                        "<div class='hn-than'><b>" + esc(x.HoTen) + "</b><small>" + esc(x.PhongBan) + "</small><small>" +
                        (x.ChuaCham ? "<span class='hn-nhan do'>chưa chấm " + x.ChuaCham + "</span>" : "") + (x.Muon ? "<span class='hn-nhan cam'>muộn " + x.Muon + " lần · " + so(x.PhutMuon) + "′</span>" : "") +
                        (x.ChuaGiaiTrinh ? "<span class='hn-nhan do' title='Ngày đi muộn chưa có đơn giải trình (chờ hoặc đã duyệt)'>chưa giải trình " + x.ChuaGiaiTrinh + "</span>" : "") + (x.DonCho ? "<span class='hn-nhan xam'>đơn chờ duyệt " + x.DonCho + "</span>" : "") +
                        (x.ThieuRa ? "<span class='hn-nhan cam'>thiếu ra " + x.ThieuRa + "</span>" : "") + (x.VeSom ? "<span class='hn-nhan cam'>về sớm " + x.VeSom + "</span>" : "") +
                        (x.Nghi ? "<span class='hn-nhan xam'>nghỉ phép " + x.Nghi + "</span>" : "") + (x.ChoMay ? "<span class='hn-nhan xam'>chờ máy " + x.ChoMay + "</span>" : "") +
                        (x.NgoaiVP ? "<span class='hn-nhan xanh'>ngoài VP " + x.NgoaiVP + "</span>" : "") + (x.DuAn ? "<span class='hn-nhan xanh'>dự án " + x.DuAn + "</span>" : "") +
                        (x.LamNgayNghi ? "<span class='hn-nhan xanh'>làm ngày nghỉ " + x.LamNgayNghi + "</span>" : "") +
                        (x.OtKhai > 0 ? "<span class='hn-nhan " + (x.OtLech ? "cam" : "xanh") + "' title='Tăng ca khai trong công việc (cùng số Sổ lương)" + (x.OtLech ? " · " + x.OtLech + " ngày lệch chấm công (không chấm công / vượt giờ có mặt ngoài ca)" : "") + "'>tăng ca khai " + (+x.OtKhai) + "h" + (x.OtLech ? " · lệch " + x.OtLech : "") + "</span>" : "") + "</small></div>" +   // 10/12 Đợt 7
                        "<span class='th-tl' title='Đã chấm / ngày phải làm" + (chuyenCan(x) === null ? "" : " · chuyên cần (đủ công đúng giờ) " + chuyenCan(x) + "%") + "'><b>" + (t === null ? "—" : t + "%") + "</b><small>" + x.DaCham + "/" + ((x.NgayPhai || 0) - (x.Nghi || 0)) + " ngày" + (chuyenCan(x) === null ? "" : " · CC " + chuyenCan(x) + "%") + "</small><i style='width:" + (t || 0) + "%'></i></span>" +
                        "<i class='fa fa-chevron-down th-mui' aria-hidden='true'></i></button>" + (mo ? veDai(x) : "") + "</div>";
                }).join("") : "<div class='hn-rong'>" + (ng.length ? "Không có ai khớp bộ lọc." : "Không có dữ liệu.") + "</div>") + "</div></div>";
            gan();
        }
        function gan() {
            var q = function (c) { return host.querySelector(c); };
            q(".th-g-hn").onclick = function () { if (veHomNay) veHomNay(); };
            host.querySelectorAll("[data-ky]").forEach(function (b) { b.onclick = function () { st.ky = b.dataset.ky; var r = KY[st.ky](); st.tu = r[0]; st.den = r[1]; tai(); }; });
            q(".th-tu").onchange = q(".th-den").onchange = function () { var a = q(".th-tu").value, b = q(".th-den").value; if (!a || !b) return; if (a > b) { thongBao("Từ ngày phải trước đến ngày.", 1); return; } st.ky = ""; st.tu = a; st.den = b; tai(); };
            if (q(".th-pb")) q(".th-pb").onchange = function () { st.pb = this.value; ve(); };
            q(".th-xep").onchange = function () { st.xep = this.value; ve(); };
            if (q(".th-tinh")) q(".th-tinh").onclick = function () { tai(1); };
            q(".th-xuat").onclick = xuat;
            if (q(".th-khong")) q(".th-khong").onclick = function () { st.xep = "tyle"; st.tim = ""; ve(); var n = q(".th-ds"); if (n) n.scrollIntoView({ block: "start", behavior: "smooth" }); };
            host.querySelectorAll("[data-mo]").forEach(function (b) { b.onclick = function () { st.mo[b.dataset.mo] = !st.mo[b.dataset.mo]; ve(); }; });
            var hen; q(".hn-q").oninput = function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v; ve(); var n = q(".hn-q"); if (n) { n.focus(); n.setSelectionRange(v.length, v.length); } }, 250); };
            var tip = q(".th-tip"), bd = q(".th-bd");
            host.querySelectorAll(".th-cot").forEach(function (c) {
                var hien = function () { if (!tip || !bd) return; tip.textContent = c.dataset.tip; tip.hidden = false; var r = c.getBoundingClientRect(), rb = bd.getBoundingClientRect();
                    tip.style.left = Math.max(0, Math.min(rb.width - tip.offsetWidth, r.left - rb.left + r.width / 2 - tip.offsetWidth / 2)) + "px"; tip.style.top = Math.max(0, r.top - rb.top + c.querySelector(".th-ong").offsetTop - tip.offsetHeight - 6) + "px"; };
                c.onmouseenter = c.onfocus = hien; c.onmouseleave = c.onblur = function () { if (tip) tip.hidden = true; };
            });
        }
        function xuat() {
            var d = st.d, ngay = d.Ngay || [], ds = dsLoc();
            var h = ["Họ tên", "Phòng ban", "Ngày phải chấm", "Đã chấm", "Chưa chấm", "Nghỉ phép", "Chờ máy", "Đi muộn (lần)", "Đi muộn (phút)", "Về sớm (lần)", "Thiếu giờ ra", "Ngoài văn phòng", "Dự án", "Làm ngày nghỉ", "Tỷ lệ (%)", "Chuyên cần (%)", "Muộn chưa giải trình", "Đơn chờ duyệt", "Tăng ca khai (giờ)", "Ngày tăng ca lệch chấm công"]
                .concat(ngay.map(function (n) { return ngayVn(n.Ngay); }));
            var ma = { D: "Đủ", V: "Vào", M: "Muộn", R: "Thiếu ra", X: "Ngoài VP", C: "Chưa chấm", P: "Nghỉ phép", T: "Chờ máy", L: "", B: "Làm ngày nghỉ", ".": "" };
            var dong = [h].concat(ds.map(function (x) {
                return [x.HoTen, x.PhongBan, x.NgayPhai, x.DaCham, x.ChuaCham, x.Nghi, x.ChoMay, x.Muon, x.PhutMuon, x.VeSom, x.ThieuRa, x.NgoaiVP, x.DuAn, x.LamNgayNghi, tyLe(x) === null ? "" : tyLe(x), chuyenCan(x) === null ? "" : chuyenCan(x), x.ChuaGiaiTrinh || 0, x.DonCho || 0, x.OtKhai || 0, x.OtLech || 0]
                    .concat(ngay.map(function (n, i) { return ma[String(x.Ma || "").charAt(i)] || ""; }));
            }));
            var csv = "﻿" + dong.map(function (r) { return r.map(function (v) { v = String(v === null || v === undefined ? "" : v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
            a.download = "TongHopChamCong_" + d.TuNgay + "_" + d.DenNgay + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
        }
        function tai(tinhLai) {
            var cho = host.querySelector(".th-ds") || null;
            if (!st.d) host.innerHTML = "<div class='cnhn'>" + gat + "<div class='hn-rong'>Đang tổng hợp…</div></div>";
            else if (cho) { host.querySelector(".cnhn").style.opacity = ".6"; }
            if (!st.d) { var g = host.querySelector(".th-g-hn"); if (g) g.onclick = function () { if (veHomNay) veHomNay(); }; }
            api("ctytd-tonghop", { TuNgay: st.tu, DenNgay: st.den, TinhLai: tinhLai ? 1 : 0 }).then(function (d) {
                if (!host.isConnected) return; st.d = d; st.tu = d.TuNgay; st.den = d.DenNgay; st.mo = {}; st.p = null; ve(); taiTruoc(); if (tinhLai) thongBao("Đã tính lại kỳ " + ngayVn(d.TuNgay) + " – " + ngayVn(d.DenNgay) + ".");
            }, function (m) {
                if (!host.isConnected) return;
                host.innerHTML = "<div class='cnhn'>" + gat + "<div class='hn-rong'>" + esc(/không hợp lệ|Could not find/i.test(String(m || "")) ? "Tổng hợp theo kỳ chưa có trên máy chủ (cần cập nhật phần mềm)." : m) + "</div></div>";
                var g = host.querySelector(".th-g-hn"); if (g) g.onclick = function () { if (veHomNay) veHomNay(); };
            });
        }
        tai();
    }
    function cssTh() {
        if (document.getElementById("sbCnThCss")) return;
        var s = document.createElement("style"); s.id = "sbCnThCss";
        s.textContent =
            ".cnhn .th-gat{display:inline-flex;gap:4px;padding:4px;border-radius:10px;background:var(--bg-light,#eef1f5);margin-bottom:10px}" +
            /* 14/12 Workforce Đợt C: khối «Ai có mặt hôm nay» (Trang chủ) */
            ".sb-aicomat{margin:14px 0 0;padding:14px 16px;border:1px solid var(--border-color-grid,#e4e7ec);border-radius:var(--sb-bo-khung,10px);background:var(--color-white,#fff)}" +
            ".sb-aicomat .acm-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin-bottom:8px}.sb-aicomat .acm-dau>b{font-size:15px}.sb-aicomat .acm-dau i{color:var(--primary-color)}" +
            ".sb-aicomat .acm-gat{display:inline-flex;gap:4px;padding:4px;border-radius:10px;background:var(--bg-light,#eef1f5)}" +
            ".sb-aicomat .acm-gat button{min-height:33px;padding:0 12px;border:0;border-radius:8px;background:transparent;color:inherit;font-size:13px;min-width:max-content}" +
            ".sb-aicomat .acm-gat button[aria-pressed=true]{background:var(--color-white,#fff);color:var(--primary-color);font-weight:600;box-shadow:0 1px 2px rgba(0,0,0,.08)}" +
            ".sb-aicomat .acm-xem{margin-left:auto;font-size:13px;color:var(--primary-color);text-decoration:none;min-height:41px;display:inline-flex;align-items:center;gap:6px}" +
            ".sb-aicomat .acm-ds{display:grid;gap:8px;margin-top:10px}.sb-aicomat .acm-hang{display:flex;align-items:center;gap:10px;flex-wrap:wrap}" +
            ".sb-aicomat .acm-hang>.sb-tt{min-width:max-content}.sb-aicomat .acm-av{display:flex;flex-wrap:wrap;gap:4px}" +
            ".sb-aicomat .acm-o{flex:0 0 31px;width:31px;height:31px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:11px;font-weight:700;color:var(--primary-color);border:1px solid var(--primary-color);background:var(--color-white,#fff)}.sb-aicomat .acm-o.toi{outline:2px solid var(--primary-color);outline-offset:1px}" +
            ".sb-aicomat .acm-o[class*=sb-tt--]{color:var(--sb-tt);border-color:color-mix(in srgb,var(--sb-tt) 55%,transparent);background:color-mix(in srgb,var(--sb-tt) 12%,var(--color-white,#fff))}" +
            ".sb-aicomat .acm-thanh{display:flex;gap:2px;height:8px;border-radius:4px;overflow:hidden;margin:2px 0 4px}.sb-aicomat .acm-thanh i{display:block;min-width:6px;background:var(--sb-tt)}" +
            ".sb-aicomat .acm-them{font-size:12px;color:var(--font-color,#7a869c);align-self:center}" +
            "@media (max-width:767.98px){.sb-aicomat{padding:12px 10px}.sb-aicomat .acm-xem{margin-left:0}}" +
            ".cnhn .th-gat button{min-height:36px;min-width:max-content;padding:0 14px;border:0;border-radius:8px;background:transparent;color:var(--text-muted,#5b6775);font-weight:600}" +
            ".cnhn .th-gat button.on{background:var(--color-white,#fff);color:var(--primary-color);box-shadow:0 1px 3px rgba(0,0,0,.12)}" +
            ".cnhn .th-ky .cn-nut.on{border-color:var(--primary-color);color:var(--primary-color);font-weight:600}" +
            ".cnhn .th-ky input[type=date]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px}" +
            ".cnhn .th-so{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px;margin-bottom:10px}" +
            ".cnhn .th-so>div{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:10px 12px;background:var(--color-white,#fff)}" +
            ".cnhn .th-so b{display:block;font-size:22px;line-height:1.2}.cnhn .th-so span{display:block;font-size:13px}.cnhn .th-so small{display:block;font-size:12px;color:var(--text-muted,#6b7785)}" +
            ".cnhn .th-so .do b{color:var(--color-danger-text, #c0392b)}.cnhn .th-so .cam b{color:var(--color-warning-text, #b26a00)}" +
            ".cnhn .th-bd{position:relative;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);padding:10px 12px 6px 44px}" +
            ".cnhn .th-chu{display:flex;flex-wrap:wrap;align-items:center;gap:6px 14px;font-size:12px;margin:0 0 8px -32px}.cnhn .th-chu span{display:inline-flex;align-items:center;gap:6px}" +
            ".cnhn .th-chu i{display:inline-block;width:10px;height:10px;border-radius:3px}.cnhn .th-chu small{margin-left:auto;color:var(--text-muted,#6b7785)}" +
            ".cnhn .th-chu.nho{margin:8px 0 2px;font-size:12px}.cnhn .th-chu.nho i.th-o{width:12px;height:12px;min-width:0;padding:0;border-radius:3px}" +
            ".cnhn .th-truc{position:absolute;left:8px;top:40px;bottom:28px;display:flex;flex-direction:column;justify-content:space-between;font-size:11px;color:var(--text-muted,#6b7785);width:30px;text-align:right}" +
            ".cnhn .th-cots{display:grid;grid-template-columns:repeat(var(--n),minmax(0,1fr));gap:2px;height:180px;border-bottom:1px solid var(--border-color,#e2e7ee);" +
                "background:linear-gradient(var(--border-color,#eef1f5) 1px,transparent 1px) 0 0/100% 50%}" +
            ".cnhn .th-cot{position:relative;display:flex;flex-direction:column;justify-content:flex-end;align-items:center;height:100%;outline:0;cursor:default}" +
            ".cnhn .th-cot:hover .th-ong,.cnhn .th-cot:focus .th-ong{filter:brightness(.92)}" +
            ".cnhn .th-ong{width:min(100%,22px);display:flex;flex-direction:column;gap:2px}.cnhn .th-ong i{display:block;min-height:2px}.cnhn .th-ong i.dau{border-radius:4px 4px 0 0}" +
            ".cnhn .th-cot small{position:absolute;bottom:-20px;font-size:11px;color:var(--text-muted,#6b7785)}.cnhn .th-cots{margin-bottom:22px}" +
            ".cnhn .th-c-ok{background:var(--success-color, #0aac23)}.cnhn .th-c-xam{background:var(--text-muted,#a3acb6)}.cnhn .th-c-vang{background:var(--warning-color, #fbb315)}.cnhn .th-c-do{background:var(--danger-color, #dc3c3d)}" +
            ".cnhn .th-tip{position:absolute;z-index:3;max-width:280px;padding:6px 10px;border-radius:8px;background:#1f2933;color:#fff;font-size:12px;pointer-events:none;box-shadow:0 2px 8px rgba(0,0,0,.2)}" +
            ".cnhn .th-ng{border-bottom:1px solid var(--border-color,#eef1f5)}.cnhn .th-dong{width:100%;border:0;background:none;text-align:left;cursor:pointer}" +
            ".cnhn .th-ng.mo{background:var(--bg-light,#f7f9fb)}.cnhn .th-mui{color:var(--text-muted,#8a95a3);transition:transform .15s}.cnhn .th-ng.mo .th-mui{transform:rotate(180deg)}" +
            ".cnhn .th-tl{position:relative;display:flex;flex-direction:column;align-items:flex-end;min-width:84px;padding-bottom:6px}.cnhn .th-tl b{font-size:15px}.cnhn .th-tl small{font-size:12px;color:var(--text-muted,#6b7785)}" +
            ".cnhn .th-tl{background:linear-gradient(var(--border-color,#e2e7ee),var(--border-color,#e2e7ee)) right bottom/100% 4px no-repeat;border-radius:2px}.cnhn .th-tl i{position:absolute;left:0;bottom:0;display:block;height:4px;border-radius:2px;background:var(--primary-color,#2a78c8);max-width:100%}" +
            ".cnhn .th-dai{display:flex;flex-wrap:wrap;gap:3px;padding:2px 12px 0 58px}.cnhn .th-ng .th-chu.nho{padding:0 12px 10px 58px;margin:6px 0 0}" +
            ".cnhn .th-o{display:inline-flex;flex-direction:column;align-items:center;justify-content:center;min-width:30px;height:34px;border-radius:6px;font-size:12px;font-weight:600;line-height:1.1}" +
            ".cnhn .th-o small{font-size:10px;font-weight:400;opacity:.85}" +
            ".cnhn .th-so .th-ss{display:block;margin-top:3px;font-size:12px;font-style:normal;color:var(--text-muted,#6b7785)}.cnhn .th-so .th-ss.tot{color:var(--color-success-text,#0a8a1d)}.cnhn .th-so .th-ss.xau{color:var(--color-danger-text,#c62828)}" +
            ".cnhn .hn-dong .hn-anh{margin-left:auto;flex:0 0 auto;min-width:41px;height:41px;padding:0}" +
            ".cnhn .th-o.ok{background:var(--success-color, #0aac23);color:var(--primary-color-contrast,#fff)}.cnhn .th-o.do{background:var(--danger-color, #dc3c3d);color:#fff}.cnhn .th-o.cam{background:var(--warning-color, #fbb315);color:var(--text-main, #0b0b0b)}.cnhn .th-o.cam2{background:#f18a59;color:var(--text-main, #0b0b0b)}.cnhn .th-o.vang{background:var(--color-warning-bg,#fde6a8);color:var(--text-main, #0b0b0b)}" +
            ".cnhn .th-o.xanh{background:var(--primary-color, #2a78c8);color:var(--primary-color-contrast,#fff)}.cnhn .th-o.xam{background:var(--text-muted,#a3acb6);color:var(--primary-color-contrast,#fff)}.cnhn .th-o.nghi{background:repeating-linear-gradient(45deg,var(--border-color,#eef1f5) 0 4px,var(--bg-card, #fff) 4px 8px);color:var(--text-muted,#8a95a3)}" +
            ".cnhn .th-o.rong{background:var(--bg-card, #fff);border:1px dashed var(--border-color-second, #d5dbe3);color:#a3acb6}" +
            "@media (max-width:767.98px){.cnhn .th-so{grid-template-columns:repeat(2,minmax(0,1fr))}.cnhn .th-ky .cn-nut{flex:1 1 calc(50% - 8px)}.cnhn .th-ky input[type=date]{flex:1 1 40%}" +
                ".cnhn .th-ky select{flex:1 1 100%;max-width:none}.cnhn .th-ky .th-xuat,.cnhn .th-ky .th-tinh{flex:1 1 calc(50% - 8px)}.cnhn .th-gat{display:flex}.cnhn .th-gat button{flex:1}" +
                ".cnhn .th-dong{flex-wrap:nowrap;align-items:flex-start}.cnhn .th-dong .hn-than{flex:1 1 auto;min-width:0}.cnhn .th-dong .th-mui{display:none}.cnhn .th-dai{padding-left:12px}.cnhn .th-ng .th-chu.nho{padding-left:12px}.cnhn .th-bd{padding-left:36px}.cnhn .th-chu{margin-left:-24px}.cnhn .th-tl{min-width:64px}}";
        document.head.appendChild(s);
    }
    function cssHn() {   // 10/12 Đợt 2: CSS bảng «Hôm nay» dùng chung cho bảng công khai (congKhai)
        if (!document.getElementById("sbCnHnCss")) {
        var c = document.createElement("style"); c.id = "sbCnHnCss";
        c.textContent =
            ".cnhn .sb-tt{margin-right:4px;font-size:11.5px;padding:0 8px}" +   // 14/12 Đợt 2
            ".sb-tomtat-ngay{display:flex;flex-wrap:wrap;align-items:center;gap:4px 8px;margin:0 0 10px;padding:8px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--bg-card,#fff);font-size:13.5px}" +
            ".sb-tomtat-ngay .tt-muc{display:inline-flex;align-items:center;gap:5px;white-space:nowrap}.sb-tomtat-ngay .tt-muc i{font-size:13px;color:var(--sb-tt-ok)}.sb-tomtat-ngay .tt-muc b{font-weight:700}" +
            ".sb-tomtat-ngay .tt-nghi i{color:var(--sb-tt-nghi)}.sb-tomtat-ngay .tt-wfh i{color:var(--sb-tt-wfh)}.sb-tomtat-ngay .tt-chua i{color:var(--sb-tt-chua)}.sb-tomtat-ngay .tt-vang i{color:var(--sb-tt-vang)}" +
            ".sb-tomtat-ngay .tt-cham{color:var(--text-muted,#9aa5b4)}" +   // 14/12 Đợt 3
            ".cnhn .hn-goiy{display:flex;gap:6px;align-items:baseline;margin:0 0 8px;font-size:12px;color:var(--text-muted,#6b7785)}" +   // 14/12 XEMGIO-1412
            ".cnhn{font-size:14px;line-height:1.4}.cnhn .hn-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:10px}" +
            ".cnhn .hn-dau b{font-size:15px;margin-right:auto}.cnhn .hn-dau input[type=date]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px}" +
            ".cnhn .hn-o{display:grid;grid-template-columns:repeat(auto-fill,minmax(128px,1fr));gap:8px;margin-bottom:10px}" +
            ".cnhn .hn-o button{display:flex;flex-direction:column;align-items:flex-start;gap:2px;min-height:58px;padding:8px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);text-align:left;cursor:pointer}" +
            ".cnhn .hn-o button b{font-size:20px;line-height:1.1;color:var(--text-title-color,#35445c)}.cnhn .hn-o button span{font-size:12px;color:var(--font-color,#7a869c)}" +
            ".cnhn .hn-o button.on{border-color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 12%,#fff);box-shadow:inset 0 0 0 1.5px var(--primary-color,#3166b3)}" +
            ".cnhn .hn-o button.do b{color:var(--color-danger-text,#c0392b)}.cnhn .hn-o button.cam b{color:var(--color-warning-text,#c77700)}" +
            ".cnhn .hn-tim{display:flex;gap:8px;margin-bottom:8px}.cnhn .hn-tim input{flex:1;min-width:0;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 12px}" +
            ".cnhn .hn-ds{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);overflow:hidden;min-height:413px}" +
            ".cnhn .hn-nhom{display:flex;align-items:center;gap:8px;width:100%;min-height:41px;padding:6px 12px;border:0;border-top:1px solid var(--border-color,#e2e7ee);background:var(--bg-color,#f5f7fa);font-weight:600;text-align:left;cursor:pointer}" +
            ".cnhn .hn-nhom:first-child{border-top:0}.cnhn .hn-nhom small{margin-left:auto;font-weight:400;color:var(--font-color,#7a869c)}" +
            ".cnhn .hn-dong{display:flex;align-items:center;gap:10px;padding:8px 12px;border-top:1px solid var(--border-color,#eef1f4)}" +
            ".cnhn .hn-av{flex:0 0 34px;width:34px;height:34px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:12px;font-weight:700;color:var(--primary-color,#3166b3);border:1px solid var(--primary-color,#3166b3)}" +
            ".cnhn .hn-than{flex:1;min-width:0}.cnhn .hn-than b{display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.cnhn .hn-than small{display:block;color:var(--font-color,#7a869c);font-size:12px}" +
            ".cnhn .hn-nhan{display:inline-block;padding:1px 8px;border-radius:10px;font-size:11.5px;font-weight:600;border:1px solid currentColor;margin-right:4px}" +
            ".cnhn .hn-nhan.do{color:var(--color-danger-text,#c0392b)}.cnhn .hn-nhan.cam{color:var(--color-warning-text,#c77700)}.cnhn .hn-nhan.ok{color:var(--color-success-text,#1f9d55)}.cnhn .hn-nhan.xanh{color:var(--primary-color,#3166b3)}.cnhn .hn-nhan.xam{color:var(--font-color,#7a869c)}" +
            ".cnhn .hn-nut{flex:none;display:flex;gap:6px}.cnhn .hn-nut .cn-nut{min-width:41px}" +
            ".cnhn .hn-da{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:8px;margin-top:12px}" +
            ".cnhn .hn-da button{display:block;width:100%;padding:10px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);text-align:left;cursor:pointer}" +
            ".cnhn .hn-da button:hover,.cnhn .hn-o button:hover{border-color:var(--primary-color,#3166b3)}.cnhn .hn-da b{display:block}.cnhn .hn-da small{display:block;color:var(--font-color,#7a869c);font-size:12px;margin-top:2px}" +
            ".cnhn .hn-td{margin:14px 0 6px;font-weight:600}.cnhn .hn-rong{padding:40px 12px;text-align:center;color:var(--font-color,#7a869c)}" +
            "@media (max-width:767.98px){.cnhn .hn-dong{flex-wrap:wrap}.cnhn .hn-than{flex-basis:calc(100% - 44px)}.cnhn .hn-nut{width:100%}.cnhn .hn-nut .cn-nut{flex:1}.cnhn .hn-o{grid-template-columns:repeat(4,1fr);gap:6px}.cnhn .hn-o button{min-height:52px;padding:6px 8px}.cnhn .hn-o button b{font-size:17px}.cnhn .hn-o button span{font-size:11px;line-height:1.2}}";
        document.head.appendChild(c);
    }
    /* 10/12/2026 THEO DÕI HÔM NAY (Đợt 1, mẫu «Dự án của tôi»): lệnh ctytd-tongquan (sp_CC_CongTy_TheoDoi — dùng lại hn-tongquan, bổ sung
       ca theo giờ chấm, về sớm, nơi chấm, khoảng cách tới công ty, sai lệch, «Vừa xảy ra»). Lọc phòng ban + ca (nhớ trên máy), 4 thẻ chính, 30 giây tải lại.
       Chưa có lệnh mới (SQL / BE chưa deploy) → tự quay về hn-tongquan như cũ. */
    if (!document.getElementById("sbCnTdCss")) {
        var c2 = document.createElement("style"); c2.id = "sbCnTdCss";
        c2.textContent =
            ".cnhn .hn-dau select{height:41px;min-width:max-content;max-width:220px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 28px 0 10px;background-color:var(--color-white,#fff)}" +
            ".cnhn .hn-o.td{grid-template-columns:repeat(4,minmax(0,1fr))}.cnhn .hn-o.td button{min-height:64px}.cnhn .hn-o.td button b{font-size:22px}" +
            ".cnhn .hn-o button.ok b{color:var(--color-success-text,#1f9d55)}.cnhn .hn-o button.xanh b{color:var(--primary-color,#3166b3)}" +
            ".cnhn .hn-loc2{display:flex;gap:8px;overflow-x:auto;margin:-2px 0 10px;padding-bottom:2px}.cnhn .hn-loc2 button{flex:none;min-height:36px;min-width:max-content;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:18px;background:var(--color-white,#fff);font-size:13px;cursor:pointer}" +
            ".cnhn .hn-loc2 button b{margin-left:4px}.cnhn .hn-loc2 button.on{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3)}.cnhn .hn-loc2 button.do b{color:var(--color-danger-text,#c0392b)}.cnhn .hn-loc2 button.cam b{color:var(--color-warning-text,#c77700)}" +
            ".cnhn .hn-maytt .tt-so{display:inline;font-variant-numeric:tabular-nums}.cnhn .hn-maytt.do>i{color:var(--color-danger-text,#c0392b)}" +
            ".cnhn .hn-khoi{display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:10px;margin-bottom:10px}" +
            ".cnhn .hn-hop{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);overflow:hidden}.cnhn .hn-hop.sl{border-color:color-mix(in srgb,var(--warning-color,#c77700) 55%,#fff)}" +
            ".cnhn .hn-hop>b{display:flex;align-items:center;gap:6px;min-height:41px;padding:6px 12px;background:var(--bg-color,#f5f7fa);font-size:13.5px}.cnhn .hn-hop>b small{margin-left:auto;font-weight:400;font-size:12px;color:var(--font-color,#7a869c)}" +
            ".cnhn .hn-hop .hn-dong{padding:7px 12px;cursor:pointer}.cnhn .hn-hop .hn-dong:hover{background:var(--bg-color,#f5f7fa)}.cnhn .hn-hop .hn-av{flex-basis:30px;width:30px;height:30px;font-size:11px}" +
            ".cnhn .hn-gio{flex:none;font-weight:700;font-variant-numeric:tabular-nums;color:var(--text-title-color,#35445c)}" +
            "@media (max-width:767.98px){.cnhn .hn-o.td{grid-template-columns:repeat(2,minmax(0,1fr))}.cnhn .hn-dau select{flex:1 1 40%;max-width:none}.cnhn .hn-khoi{grid-template-columns:1fr}.cnhn .hn-hop .hn-dong{flex-wrap:nowrap}.cnhn .hn-hop .hn-than{flex-basis:auto}}";
        document.head.appendChild(c2);
    }
        if (!document.getElementById("sbCnCkCss")) {
            var c3 = document.createElement("style"); c3.id = "sbCnCkCss";
            c3.textContent =
                ".cnhn .hn-bao{display:flex;align-items:center;gap:10px;flex-wrap:wrap;padding:10px 12px;margin-bottom:10px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}" +
                ".cnhn .hn-bao>i{font-size:20px}.cnhn .hn-bao>div{flex:1 1 220px;min-width:0}.cnhn .hn-bao b{display:block}.cnhn .hn-bao small{display:block;color:var(--font-color,#7a869c);font-size:12.5px}" +
                ".cnhn .hn-bao.do{border-color:var(--danger-color,#c0392b)}.cnhn .hn-bao.do>i,.cnhn .hn-bao.do b{color:var(--color-danger-text,#c0392b)}" +
                ".cnhn .hn-bao.cam{border-color:var(--warning-color,#c77700)}.cnhn .hn-bao.cam>i{color:var(--color-warning-text,#c77700)}.cnhn .hn-bao.ok>i{color:var(--color-success-text,#1f9d55)}.cnhn .hn-bao.xam>i{color:var(--font-color,#7a869c)}" +
                ".cnhn .hn-bao .cn-nut{flex:none;min-width:max-content}.cnhn .hn-dong.toi{background:color-mix(in srgb,var(--primary-color,#3166b3) 7%,#fff)}" +
                ".cnhn .hn-gio2{flex:none;text-align:right;font-variant-numeric:tabular-nums;font-size:13px;color:var(--text-title-color,#35445c)}" +
                ".hn-sg{background:var(--color-white,#fff);border-radius:10px;padding:16px;max-width:460px;width:100%;max-height:92vh;overflow:auto;position:relative}" +
                ".hn-sg h4{font-size:15px;margin:0 36px 12px 0;line-height:1.35}.hn-sg .hn-sg-x{position:absolute;top:8px;right:8px;width:41px;height:41px;border:0;background:none;font-size:18px;cursor:pointer}" +
                ".hn-sg .hn-sg-o{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-bottom:8px}.hn-sg label{display:flex;flex-direction:column;gap:2px;font-size:13px;margin:0}" +
                ".hn-sg input,.hn-sg textarea{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px 10px;font:inherit;width:100%}" +
                ".hn-sg .hn-sg-nut{display:flex;gap:8px;margin-top:10px}.hn-sg .hn-sg-nut .cn-nut{flex:1}.hn-sg .hn-sg-ls{margin-top:12px;border-top:1px solid var(--border-color,#e2e7ee);padding-top:8px;font-size:13px}" +
                ".hn-sg .hn-sg-ls>div{display:flex;gap:8px;align-items:center;padding:6px 0;border-bottom:1px dashed var(--border-color,#e2e7ee)}.hn-sg .hn-sg-ls>div>span{flex:1;min-width:0}.hn-sg .hn-sg-ls small{color:var(--font-color,#7a869c)}" +
                ".cnhn .hn-bao a.cn-nut{text-decoration:none;display:inline-flex;align-items:center;gap:6px}" +
                "@media (max-width:767.98px){.hn-sg{max-width:none;height:100%;max-height:none;border-radius:0}.cnhn .hn-o.ck{grid-template-columns:repeat(3,1fr)}" +
                ".cnhn .hn-dong.ck{flex-wrap:nowrap}.cnhn .hn-dong.ck .hn-than{flex-basis:auto}.cnhn .hn-bao a.cn-nut{flex:1 1 100%;justify-content:center}}";
            document.head.appendChild(c3);
        }
    }
    function dieuHanh(host, opt) {
        if (!host) return; opt = opt || {}; css(); cssHn(); cssTh();
        host.addEventListener("click", function (e) {   // 10/12 Đợt 3: nút gạt sang «Tổng hợp theo kỳ»
            if (!e.target.closest || !e.target.closest(".th-g-th")) return;
            st2.che = "th"; tongHop(host, function () { st2.che = ""; ve(); });
        });
        var nho = function (k, v) { try { if (v === undefined) return localStorage.getItem(k) || ""; localStorage.setItem(k, v); } catch (e) { return ""; } };
        var st2 = { ngay: homNay(), loc: "", tim: "", d: null, dong: {}, x: null, dem: 0, pb: nho("sb.cnhn.pb"), ca: nho("sb.cnhn.ca") };
        var NOI = { CTY: "tại công ty", MAY: "máy chấm công", WFH: "làm từ xa", CT: "công tác", HT: "hiện trường" };
        var saiLech = function (x) { return !!(x.NgoaiBanKinh || x.KhongAnh || x.MayAnh || x.GioLa); };
        var lyDoSl = function (x) {
            var r = [];
            if (x.NgoaiBanKinh) r.push("ngoài công ty " + (Math.max(x.KhoangCachVao || 0, x.KhoangCachRa || 0) >= 1000 ? (Math.max(x.KhoangCachVao || 0, x.KhoangCachRa || 0) / 1000).toFixed(1).replace(".", ",") + " km" : Math.max(x.KhoangCachVao || 0, x.KhoangCachRa || 0) + " m"));
            if (x.KhongAnh) r.push("không có ảnh"); if (x.MayAnh) r.push("ảnh qua ứng dụng máy ảnh"); if (x.GioLa) r.push("giờ chấm lạ");
            return r;
        };
        var hopPbCa = function (x) { return (!st2.pb || (x.PhongBan || "Chưa có phòng ban") === st2.pb) && (!st2.ca || !st2.x || (x.Ca || "") === st2.ca); };
        var tat = function (t) { var p = String(t || "").trim().split(/\s+/); return ((p.length > 1 ? p[p.length - 2][0] : "") + (p[p.length - 1] || "?")[0]).toUpperCase(); };
        var O = [["", "Nhân viên", "NhanVien"], ["CHUA", "Chưa chấm", "ChuaCham", "do"], ["MUON", "Đi muộn", "DiMuon", "cam"], ["THIEURA", "Thiếu giờ ra", "ThieuRa", "cam"],
                 ["XINNGHI", "Xin nghỉ chờ duyệt", "XinNghi", "cam"], ["NGHI", "Nghỉ phép", "NghiPhep"], ["WFH", "Làm tại nhà", "LamTaiNha"], ["HT", "Ở hiện trường", "HienTruong"]];
        function hop(x) {
            var l = st2.loc;
            if (!hopPbCa(x)) return false;
            if (l === "HIENDIEN" && !((x.TrangThai === "VAO" || x.TrangThai === "DU") && (!st2.x || x.Noi === "CTY" || x.Noi === "MAY"))) return false;
            if (l === "BATTHUONG" && !(x.TrangThai === "CHUA" || x.Muon > 0 || x.VeSom > 0 || x.ThieuRa)) return false;
            if (l === "NGOAIVP" && !(x.TrangThai === "WFH" || x.Noi === "WFH" || x.Noi === "CT" || x.Noi === "HT" || x.HienTruong)) return false;
            if (l === "CHODUYET" && x.TrangThai !== "XINNGHI") return false;
            if (l === "VESOM" && !(x.VeSom > 0)) return false;
            if (l === "SAILECH" && !saiLech(x)) return false;
            if (l === "CANHBAO" && !x.CanhBao && !x.KietSuc) return false;   // 14/12 Đợt 3
            if (l === "MUON" && !(x.Muon > 0)) return false; if (l === "THIEURA" && !x.ThieuRa) return false; if (l === "HT" && !x.HienTruong) return false;
            if (l && ["MUON", "THIEURA", "HT", "HIENDIEN", "BATTHUONG", "NGOAIVP", "CHODUYET", "VESOM", "SAILECH", "CANHBAO"].indexOf(l) < 0 && x.TrangThai !== l) return false;
            if (st2.tim) { var t = (x.HoTen + " " + x.UserName + " " + (x.PhongBan || "")).toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); if (t.indexOf(st2.tim) < 0) return false; }
            return true;
        }
        function veLoc() {
            if (!st2.d) return "";
            var pbs = []; (st2.d.Ds || []).forEach(function (x) { var k = x.PhongBan || "Chưa có phòng ban"; if (pbs.indexOf(k) < 0) pbs.push(k); }); pbs.sort();
            if (st2.pb && pbs.indexOf(st2.pb) < 0) st2.pb = "";
            var h = pbs.length > 1 ? "<select class='hn-pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option>" + pbs.map(function (k) { return "<option" + (k === st2.pb ? " selected" : "") + ">" + esc(k) + "</option>"; }).join("") + "</select>" : "";
            if (st2.x && (st2.x.Cas || []).length > 1) h += "<select class='hn-ca' aria-label='Ca làm việc'><option value=''>Mọi ca</option>" + st2.x.Cas.map(function (c) { return "<option value='" + esc(c.KyHieu) + "'" + (c.KyHieu === st2.ca ? " selected" : "") + ">" + esc(c.Ten) + " " + esc(c.Bd) + "–" + esc(c.Kt) + "</option>"; }).join("") + "</select>";
            return h;
        }
        function veThe() {   // 4 thẻ chính + hàng lọc phụ — đếm theo phòng ban / ca đang chọn
            var ds = (st2.d.Ds || []).filter(hopPbCa), dem = function (f) { return ds.filter(f).length; };
            var n = {
                HIENDIEN: dem(function (x) { return (x.TrangThai === "VAO" || x.TrangThai === "DU") && (x.Noi === "CTY" || x.Noi === "MAY"); }),
                BATTHUONG: dem(function (x) { return x.TrangThai === "CHUA" || x.Muon > 0 || x.VeSom > 0 || x.ThieuRa; }),
                NGOAIVP: dem(function (x) { return x.TrangThai === "WFH" || x.Noi === "WFH" || x.Noi === "CT" || x.Noi === "HT" || !!x.HienTruong; }),
                CHODUYET: dem(function (x) { return x.TrangThai === "XINNGHI"; }) + (st2.pb ? 0 : (st2.d.SoBoSungCho || 0)),
                CHUA: dem(function (x) { return x.TrangThai === "CHUA"; }), MUON: dem(function (x) { return x.Muon > 0; }), VESOM: dem(function (x) { return x.VeSom > 0; }),
                THIEURA: dem(function (x) { return !!x.ThieuRa; }), CHOMAY: dem(function (x) { return x.TrangThai === "CHOMAY"; }), NGHI: dem(function (x) { return x.TrangThai === "NGHI"; }), SAILECH: dem(saiLech),
                CANHBAO: dem(function (x) { return !!(x.CanhBao || x.KietSuc); })
            };
            var T = [["HIENDIEN", "Hiện diện tại công ty", "ok", "/ " + ds.length + " người"], ["BATTHUONG", "Bất thường", "do", "chưa chấm · muộn · về sớm · thiếu ra"], ["NGOAIVP", "Ngoài văn phòng", "xanh", "từ xa · công tác · hiện trường"], ["CHODUYET", "Chờ duyệt", "cam", "xin nghỉ · bổ sung công"]];
            var C = [["CANHBAO", "Cần chú ý", "do"], ["CHUA", "Chưa chấm", "do"], ["MUON", "Đi muộn", "cam"], ["VESOM", "Về sớm", "cam"], ["THIEURA", "Thiếu giờ ra", "cam"], ["SAILECH", "Sai lệch", "cam"], ["NGHI", "Nghỉ phép", ""]].concat(n.CHOMAY ? [["CHOMAY", "Chờ máy chấm công", ""]] : []);
            if (!n.CANHBAO) C.shift();
            return thanhTomTat(ds, st2.ngay) + "<div class='hn-o td' role='group' aria-label='Lọc nhanh'>" + T.map(function (o) {
                    return "<button type='button' data-loc='" + o[0] + "' class='" + (n[o[0]] ? o[2] : "") + (st2.loc === o[0] ? " on" : "") + "' title='" + esc(o[1] + ": " + o[3]) + "'><b>" + n[o[0]] + "</b><span>" + o[1] + "</span></button>";
                }).join("") + "</div><div class='hn-loc2' role='group' aria-label='Lọc chi tiết'>" + C.map(function (o) {
                    return "<button type='button' data-loc='" + o[0] + "' class='" + (n[o[0]] ? o[2] : "") + (st2.loc === o[0] ? " on" : "") + "'>" + o[1] + "<b>" + n[o[0]] + "</b></button>";
                }).join("") + "</div>";
        }
        /* 15/12/2026 MAYTT-1512: dải trạng thái máy chấm công (ctytd-may-tt) — chỉ người sửa được chấm công cả công ty (MayQuyen) */
        function gioNgan(s) { return s ? s.slice(11, 16) + (s.slice(0, 10) === homNay() ? "" : " " + s.slice(8, 10) + "/" + s.slice(5, 7)) : "—"; }
        function treChu(g) { if (g == null) return ""; g = Math.max(0, g); return g < 90 ? g + " giây" : g < 5400 ? Math.round(g / 60) + " phút" : g < 172800 ? Math.round(g / 3600) + " giờ" : Math.round(g / 86400) + " ngày"; }
        function veMayTt() {
            var t = st2.tt; if (!t || !st2.x || !st2.x.MayQuyen || st2.ngay !== homNay()) return "";
            var M = { TOT: ["ok", "fa-check-circle", "Máy chấm công đang gửi bình thường"], CHO: ["xam", "fa-clock", "Máy chấm công: chưa có lượt nào hôm nay"],
                      IMLANG: ["cam", "fa-exclamation-triangle", "Máy chấm công chưa gửi lượt nào hôm nay"], LOI: ["do", "fa-exclamation-circle", "Không đọc được dữ liệu máy chấm công"] }[t.Ma] || ["xam", "fa-clock", "Máy chấm công"];
            var p = [];
            if (t.SoHomNay) p.push("<b class='tt-so'>" + t.SoHomNay + "</b> lượt hôm nay");
            p.push("lượt gần nhất " + esc(gioNgan(t.LuotCuoi)) + (t.Ma === "TOT" && t.TreGiay != null ? ", về sau " + treChu(t.TreGiay) : ""));
            if (t.DocLoi) p.push(esc(t.DocLoi) + (t.DocLoiTu ? " Từ " + esc(gioNgan(t.DocLoiTu)) + "." : "") + " Lượt vẫn giữ ở máy chấm công, đọc lại được là tự bù.");
            else if (t.Ma === "IMLANG") p.push("kiểm tra máy, mạng hoặc phần mềm BioTime");
            if (t.ChoGhep) p.push(t.ChoGhep + " lượt chờ ghép, tự thử lại mỗi phút");
            if (t.ThangKhoa) p.push("<span title='Tháng đã chi lương hoặc quá hạn xác nhận bảng công'>" + t.ThangKhoa + " lượt về sau khi khoá bảng công, chỉ lưu đối chiếu</span>");
            return "<div class='hn-bao hn-maytt " + M[0] + "' role='status'><i class='fas " + M[1] + "' aria-hidden='true'></i><div><b>" + M[2] + "</b><small>" + p.join(" · ") + "</small></div></div>";   // 15/12 chủ dự án: không có nút đồng bộ — máy chủ tự đọc liên tục
        }
        function taiMayTt() {
            if (st2.khongTt || !st2.x || !st2.x.MayQuyen || st2.ngay !== homNay()) return;
            api("ctytd-may-tt", {}).then(function (t) {
                var cu = st2.tt; st2.tt = t || null; if (!host.isConnected || st2.che === "th") return;
                var o = host.querySelector(".hn-maytt-o"); if (o) { o.innerHTML = veMayTt(); } if (!cu && t) anChoMayCu();
            }, function (m) { if (/không hợp lệ|Could not find/i.test(String(m || ""))) st2.khongTt = 1; });   // máy chủ chưa cập nhật → không hiện dải
        }
        function anChoMayCu() { var o = host.querySelector(".hn-chomay-cu"); if (o && st2.tt && st2.ngay === homNay()) o.hidden = true; }   // dải mới đã nói cùng nội dung
        function veKhoi() {   // «Sai lệch cần xem trước» + «Vừa xảy ra» (bấm một dòng → lọc danh sách theo người đó)
            var ds = (st2.d.Ds || []).filter(hopPbCa), sl = ds.filter(saiLech), ten = {}, h = "";
            var choMay = ds.filter(function (x) { return x.TrangThai === "CHOMAY"; }).length, mc = st2.x.MayCuoi;
            if (choMay && !st2.x.DaNhapMay) h += "<div class='hn-hop sl hn-chomay-cu'" + (st2.tt && st2.x.MayQuyen && st2.ngay === homNay() ? " hidden" : "") + " style='grid-column:1/-1'><b><i class='fa fa-fingerprint' style='color:var(--color-warning-text,#c77700)' aria-hidden='true'></i> Máy chấm công chưa gửi dữ liệu " + (st2.ngay === homNay() ? "hôm nay" : "ngày này") +
                "<small>" + choMay + " người đang chờ</small></b><div style='padding:8px 12px;font-size:13px'>Máy tự gửi từng lượt chấm lên phần mềm; lượt gần nhất nhận được: <b>" + (mc ? esc(mc.slice(11) + " " + mc.slice(8, 10) + "/" + mc.slice(5, 7)) : "—") +
                "</b>. Kiểm tra máy / mạng của máy. Người hay chấm bằng máy tạm hiện «Chờ dữ liệu máy chấm công», không tính chưa chấm và không bị nhắc.</div></div>";
            var X = st2.x;   // 10/12 Đợt 4: lượt máy chấm công chưa gắn người / chưa đồng bộ lại nhật ký — chỉ người sửa được chấm công cả công ty (MayQuyen)
            if (X.MayQuyen && (X.MayChuaGan > 0 || X.MayCanRa > 0)) h += "<div class='hn-hop sl' style='grid-column:1/-1'><b><i class='fa fa-fingerprint' style='color:var(--color-warning-text,#c77700)' aria-hidden='true'></i> Máy chấm công" +
                "<small>" + (X.MayChuaGan ? X.MayChuaGan + " lượt chưa gắn người" : X.MayCanRa + " người chưa có mã máy") + "</small></b><div style='padding:8px 12px;font-size:13px'>" +
                (X.MayChuaGan ? "<p style='margin:0 0 6px'><b>" + X.MayChuaGan + "</b> lượt chấm trên máy (35 ngày qua) mang mã chưa khớp mã nhân viên / mã nhân sự nào. Các lượt đã được lưu — gán mã cho đúng người là tự vào bảng công.</p>" : "") +
                (X.MayCanRa ? "<p style='margin:0 0 6px'><b>" + X.MayCanRa + "</b> người không có mã máy nào (mã nhân viên trống, chưa gán, chưa thấy lượt máy 35 ngày) — chấm bằng máy sẽ không ra công. Rà soát: gán mã hoặc đánh dấu «không dùng máy».</p>" : "") +
                "<div style='display:flex;gap:8px;flex-wrap:wrap'>" + "<button type='button' class='cn-nut chinh hn-may-gan'><i class='fa fa-link' aria-hidden='true'></i> " + (X.MayChuaGan ? "Gán mã" : "Rà mã máy chấm công") + "</button></div></div></div>";
            (st2.d.Ds || []).forEach(function (x) { ten[x.TkId] = x; });
            var vx = (st2.x.VuaXayRa || []).filter(function (e) { var x = ten[e.TkId]; return x && hopPbCa(x); });
            if (sl.length) h += "<div class='hn-hop sl'><b><i class='fa fa-exclamation-triangle' style='color:var(--color-warning-text,#c77700)' aria-hidden='true'></i> Sai lệch cần xem trước<small>" + sl.length + " người</small></b>" + sl.slice(0, 8).map(function (x) {
                return "<div class='hn-dong' data-tim='" + esc(x.HoTen) + "' role='button' tabindex='0'><span class='hn-av'>" + esc(tat(x.HoTen)) + "</span><div class='hn-than'><b>" + esc(x.HoTen) + "</b><small>" + lyDoSl(x).map(function (r) { return "<span class='hn-nhan cam'>" + esc(r) + "</span>"; }).join("") + "</small></div></div>";
            }).join("") + "</div>";
            if (vx.length) h += "<div class='hn-hop'><b><i class='fa fa-stream' style='color:var(--primary-color)' aria-hidden='true'></i> Vừa xảy ra<small>" + (st2.ngay === homNay() ? "tự cập nhật" : "ngày " + esc(st2.ngay.slice(8) + "/" + st2.ngay.slice(5, 7))) + "</small></b>" + vx.map(function (e) {
                var x = ten[e.TkId], kc = e.KhoangCachM != null && e.Noi === "CTY" ? (e.KhoangCachM > (e.BanKinhM || 200) ? "<span class='hn-nhan cam'>cách công ty " + (e.KhoangCachM >= 1000 ? (e.KhoangCachM / 1000).toFixed(1).replace(".", ",") + " km" : e.KhoangCachM + " m") + "</span>" : "<span class='hn-nhan ok'>trong công ty</span>") : "";
                return "<div class='hn-dong' data-tim='" + esc(x.HoTen) + "' role='button' tabindex='0'><span class='hn-gio'>" + esc(e.Gio) + "</span><div class='hn-than'><b>" + esc(x.HoTen) + "</b><small><span class='hn-nhan " + (e.Loai === "VAO" ? "xanh" : "xam") + "'>" + (e.Loai === "VAO" ? "Vào" : "Ra") + "</span>" +
                    esc(e.TuMay ? NOI.MAY : NOI[e.Noi] || "") + " " + (e.TuMay ? "" : kc) + (e.TuMay ? "" : e.MayAnh ? "<span class='hn-nhan cam'>ảnh qua ứng dụng máy ảnh</span>" : (e.Noi && e.Noi !== "MAY" && !e.CoAnh ? "<span class='hn-nhan cam'>không ảnh</span>" : "")) + "</small></div>" +
                    (e.CoAnh && e.CcId ? "<button type='button' class='cn-nut hn-anh' data-cc='" + esc(e.CcId) + "' data-loai='" + esc(e.Loai) + "' title='Ảnh lúc chấm " + (e.Loai === "VAO" ? "vào" : "ra") + "' aria-label='Xem ảnh lúc chấm'><i class='fa fa-image' aria-hidden='true'></i></button>" : "") + "</div>";   // 10/12 Đợt 4: xem ảnh lúc chấm
            }).join("") + "</div>";
            return h ? "<div class='hn-khoi'>" + h + "</div>" : "";
        }
        function chipThem(x) {   // nhãn bổ sung trên dòng: ca khác ca mặc định, về sớm, nơi chấm, sai lệch
            if (!st2.x) return "";
            var md = (st2.x.Cas || [])[0], h = "";
            if (x.Ca && md && x.Ca !== md.KyHieu && x.GioVao) h += "<span class='hn-nhan xanh' title='" + esc((x.TenCa || "") + " " + (x.CaBd || "") + "–" + (x.CaKt || "")) + "'>" + esc(x.TenCa || x.Ca) + "</span>";
            if (x.VeSom > 0) h += "<span class='hn-nhan cam'>về sớm " + x.VeSom + "′</span>";
            lyDoSl(x).forEach(function (r) { h += "<span class='hn-nhan cam'>" + esc(r) + "</span>"; });
            if (x.Noi === "DA" && x.DuAn) h += "<span class='hn-nhan xanh' title='Ngày có chấm công dự án = có chấm công'>chấm công dự án " + esc(x.DuAn) + "</span>";
            else if (x.Noi && !x.HienTruong && NOI[x.Noi] && x.Noi !== "HT") h += "<span style='color:var(--font-color,#7a869c)'>" + esc(NOI[x.Noi]) + " · </span>";
            // 15/12 MAYTT-1512: nguồn giờ vào / ra (máy chấm công · điện thoại) + các lượt máy trong ngày để đối chiếu
            var NG = { MAY: "máy", DD: "điện thoại" };
            if (x.NguonVao && x.NguonRa && x.NguonVao !== x.NguonRa) h += "<span class='hn-nhan xam'>vào " + NG[x.NguonVao] + " · ra " + NG[x.NguonRa] + "</span>";
            if (x.MayLuot && x.MayLuot !== [x.GioVao, x.GioRa].filter(Boolean).join(", ")) { var nl = x.MayLuot.split(", "); h += "<span class='hn-nhan xam' title='Các lượt trên máy chấm công: " + esc(x.MayLuot) + "'><i class='fa fa-fingerprint' aria-hidden='true'></i> " + (nl.length < 3 ? esc(x.MayLuot) : nl.length + " lượt máy") + "</span>"; }
            if (x.DaSua) h += "<button type='button' class='hn-nhan xam' data-ls='" + esc(x.TkId) + "' style='background:none;cursor:pointer' title='Xem lịch sử sửa giờ / phục hồi'>đã sửa giờ " + x.DaSua + " lần</button>";
            return h;
        }
        function ve() {
            var d = st2.d, t = d.Tong || {}, ds = (d.Ds || []).filter(hop), nhom = {}, thu = [];
            ds.forEach(function (x) { var k = x.PhongBan || "Chưa có phòng ban"; if (!nhom[k]) { nhom[k] = []; thu.push(k); } nhom[k].push(x); });
            var chua = (d.Ds || []).filter(function (x) { return x.TrangThai === "CHUA" && !x.DaNhac && !x.KhongBb; }).length;
            host.innerHTML = "<div class='cnhn'>" + (st2.x ? "<div class='th-gat' role='tablist'><button type='button' role='tab' aria-selected='true' class='on'>Hôm nay</button><button type='button' role='tab' aria-selected='false' class='th-g-th'>Tổng hợp theo kỳ</button></div>" : "") +
                "<div class='hn-dau'><b><i class='fa fa-user-clock' style='color:var(--primary-color)' aria-hidden='true'></i> Chấm công " + (d.Ngay === homNay() ? "hôm nay" : "ngày") + " · ca " + esc(d.CaBatDau) + "–" + esc(d.CaKetThuc) +
                (st2.x && st2.x.HeSoNgay === 0 ? " · <span style='color:var(--text-muted,#6b7785)'>" + esc(st2.x.TenNgayNghi || "ngày nghỉ") + " (ngày nghỉ)</span>" : "") + "</b>" +
                "<input type='date' class='hn-ngay' max='" + homNay() + "' value='" + esc(st2.ngay) + "' aria-label='Ngày'>" + veLoc() +
                "<button type='button' class='cn-nut hn-tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button>" +
                (chua ? "<button type='button' class='cn-nut chinh hn-nhachet'><i class='fa fa-bell'></i> Nhắc " + chua + " người chưa chấm</button>" : "") + "</div>" +
                (st2.x ? veThe() : "<div class='hn-o' role='group' aria-label='Lọc'>" + O.map(function (o) { return "<button type='button' data-loc='" + o[0] + "' class='" + (o[3] || "") + (st2.loc === o[0] ? " on" : "") + "'><b>" + (t[o[2]] || 0) + "</b><span>" + o[1] + "</span></button>"; }).join("") + "</div>") +
                (st2.x ? "<div class='hn-maytt-o'>" + veMayTt() + "</div>" + veKhoi() : "") +
                "<div class='hn-tim'><input type='search' class='hn-q' placeholder='Tìm tên, tài khoản, phòng ban…' value='" + esc(st2.timGoc || "") + "' aria-label='Tìm'></div>" +
                "<div class='hn-ds'>" + (thu.length ? thu.map(function (k) {
                    var mo = !st2.dong[k];
                    return "<button type='button' class='hn-nhom' data-nhom='" + esc(k) + "' aria-expanded='" + mo + "'><i class='fa fa-chevron-" + (mo ? "down" : "right") + "'></i>" + esc(k) + "<small>" + nhom[k].length + " người</small></button>" +
                        (mo ? nhom[k].map(function (x) {
                            var gio = x.GioVao ? "vào " + esc(x.GioVao) + (x.GioRa ? " – ra " + esc(x.GioRa) : "") : "";
                            return "<div class='hn-dong'><span class='hn-av'>" + esc(tat(x.HoTen)) + "</span><div class='hn-than'><b>" + esc(x.HoTen) + "</b><small>" +
                                ttHn(x.TrangThai, d.Ngay) + huyCanhBao(x, st2.x && st2.x.MuonLapSoNgay) + (x.Muon > 0 ? "<span class='hn-nhan cam'>muộn " + x.Muon + "′</span>" : "") + (x.ThieuRa ? "<span class='hn-nhan cam'>thiếu giờ ra</span>" : "") + chipThem(x) +
                                gio + (x.HienTruong ? " · " + esc(x.HienTruong) : "") + (x.QuanLy ? " · QL " + esc(x.QuanLy) : "") + "</small></div><div class='hn-nut'>" +
                                (x.CoSua && x.Noi !== "DA" ? "<button type='button' class='cn-nut' data-sua='" + esc(x.TkId) + "' title='Sửa giờ vào / ra (ghi lý do, lưu lịch sử, phục hồi được)'><i class='fa fa-pen'></i> Sửa giờ</button>" : "") +
                                (x.TrangThai === "XINNGHI" && x.NghiId ? "<button type='button' class='cn-nut chinh' data-nghi='" + esc(x.NghiId) + "'><i class='fa fa-check'></i> Duyệt nghỉ</button>" : "") +
                                ((x.TrangThai === "CHUA" || x.ThieuRa) && !x.KhongBb ? (x.DaNhac ? "<button type='button' class='cn-nut' disabled title='Đã nhắc hôm nay'><i class='fa fa-bell-slash'></i> Đã nhắc</button>" : "<button type='button' class='cn-nut' data-nhac='" + esc(x.TkId) + "'><i class='fa fa-bell'></i> Nhắc</button>") : "") +
                                "</div></div>";
                        }).join("") : "");
                }).join("") : "<div class='hn-rong'>" + ((d.Ds || []).length ? "Không có ai khớp bộ lọc." : "Không có nhân viên công ty trong phạm vi quản lý.") + "</div>") + "</div>" +
                (d.SoBoSungCho ? "<div class='hn-td'><i class='fa fa-file-signature' style='color:var(--primary-color)' aria-hidden='true'></i> Đơn bổ sung công chờ duyệt (" + d.SoBoSungCho + ")</div><div class='hn-bs'><div class='hn-rong' style='padding:16px'>Đang tải…</div></div>" : "") +
                ((d.DuAn || []).length ? "<div class='hn-td'><i class='fa fa-hard-hat' style='color:var(--primary-color)' aria-hidden='true'></i> Thời vụ theo dự án</div><div class='hn-da'>" + d.DuAn.map(function (a) {
                    return "<button type='button' data-da='" + esc(a.Id) + "' data-tab='" + (a.ChoDuyet || a.DangKyCho ? "duyet" : "dd") + "' title='" + esc(a.MaDuAn + " — " + a.TenDuAn) + "'><b>" + esc(a.MaDuAn) + "</b><small>" + esc(ngan(a.TenDuAn, 46)) + "</small><small>" +
                        a.NhanLuc + " nhân lực · " + a.DaVao + " đã vào · " + a.DiemDanh + " điểm danh" + (a.GanCo ? " · <span style='color:var(--color-warning-text,#c77700)'>" + a.GanCo + " gắn cờ</span>" : "") +
                        (a.ChoDuyet ? " · <span style='color:var(--color-danger-text,#c0392b)'>" + a.ChoDuyet + " chờ duyệt</span>" : "") + (a.DangKyCho ? " · " + a.DangKyCho + " đăng ký mới" : "") + "</small></button>";
                }).join("") + "</div>" : "") + "</div>";
            gan();
            if (d.SoBoSungCho) veBs();
            if (window.vhnLapDay) setTimeout(window.vhnLapDay, 30);
        }
        // 05/12: đơn bổ sung công chờ duyệt — chọn nhiều, Duyệt / Từ chối (bắt buộc lý do)
        function veBs() {
            var o = host.querySelector(".hn-bs"); if (!o) return;
            api("hn-bosung", {}).then(function (ds) {
                if (!ds.length) { o.innerHTML = "<div class='hn-rong' style='padding:16px'>Không còn đơn chờ.</div>"; return; }
                var LOAI = { QUENVAO: "Quên chấm vào", QUENRA: "Quên chấm ra", CONGTAC: "Công tác", KHAC: "Khác", GIAITRINH: "Giải trình muộn / về sớm" };   // 10/12 Đợt 5: + giải trình (không đổi giờ)
                o.innerHTML = "<div class='hn-ds' style='min-height:0'>" + ds.map(function (x) {
                    return "<label class='hn-dong' style='cursor:pointer;margin:0'><input type='checkbox' data-bs='" + esc(x.Id) + "' style='width:18px;height:18px'><div class='hn-than'><b>" + esc(x.HoTen) + " · " + esc(x.Ngay.slice(8) + "/" + x.Ngay.slice(5, 7)) + "</b><small>" +
                        "<span class='hn-nhan cam'>" + esc(LOAI[x.Loai] || x.Loai) + "</span>" + (x.GioVao ? "vào " + esc(x.GioVao) : "") + (x.GioRa ? " · ra " + esc(x.GioRa) : "") + (x.HienCo ? " (đang có " + esc(x.HienCo) + ")" : " (chưa có giờ chấm)") +
                        " — " + esc(x.LyDo) + (x.PhongBan ? " · " + esc(x.PhongBan) : "") + "</small></div></label>";
                }).join("") + "</div><div class='hn-dau' style='margin-top:8px'><button type='button' class='cn-nut hn-bs-het'>Chọn cả</button><button type='button' class='cn-nut do hn-bs-tc'><i class='fa fa-ban'></i> Từ chối</button><button type='button' class='cn-nut chinh hn-bs-dy'><i class='fa fa-check'></i> Duyệt</button></div>";
                var chon = function () { return Array.prototype.map.call(o.querySelectorAll("[data-bs]:checked"), function (c) { return c.dataset.bs; }); };
                o.querySelector(".hn-bs-het").onclick = function () { var cs = o.querySelectorAll("[data-bs]"), het = Array.prototype.every.call(cs, function (c) { return c.checked; }); cs.forEach(function (c) { c.checked = !het; }); };
                var xl = function (duyet, gc) { var ids = chon(); if (!ids.length) return thongBao("Chọn ít nhất một đơn.", true); api("hn-bosung-duyet", { Ids: ids, Duyet: duyet, GhiChu: gc }).then(function (r) { thongBao((duyet ? "Đã duyệt " : "Đã từ chối ") + r.SoXuLy + " đơn." + (r.SoBoQua ? " " + r.SoBoQua + " đơn thuộc tháng đã chốt chi trả — chỉ ceo duyệt." : ""), !r.SoXuLy && r.SoBoQua > 0); tai(); }, function (m) { thongBao(m, true); }); };
                o.querySelector(".hn-bs-dy").onclick = function () { xl(1); };
                api("ctytd-bs-anh-dem", { Ids: ds.map(function (x) { return x.Id; }) }).then(function (r) {   // 10/12 Đợt 6: đơn có ảnh minh chứng → nút xem ngay trên dòng
                    (r || []).forEach(function (a) {
                        var cb = o.querySelector("[data-bs='" + String(a.BoSungId).toLowerCase() + "']") || o.querySelector("[data-bs='" + a.BoSungId + "']"); if (!cb || !a.SoAnh) return;
                        var n = document.createElement("button"); n.type = "button"; n.className = "cn-nut hn-bs-anh"; n.style.cssText = "min-height:36px;min-width:max-content;margin-left:auto";
                        n.innerHTML = "<i class='fa fa-image' aria-hidden='true'></i> " + a.SoAnh + " ảnh"; n.title = "Xem ảnh minh chứng";
                        n.onclick = function (ev) { ev.preventDefault(); ev.stopPropagation(); xemAnhDon(cb.dataset.bs, n); };
                        cb.closest(".hn-dong").appendChild(n);
                    });
                }, function () { });
                o.querySelector(".hn-bs-tc").onclick = function () { nhap("Lý do từ chối (người gửi sẽ thấy):", "", "Từ chối").then(function (v) { if (v) xl(0, v); }); };
            }, function (m) { o.innerHTML = "<div class='hn-rong'>" + esc(m) + "</div>"; });
        }
        function gan() {
            var q = function (s) { return host.querySelector(s); };
            q(".hn-ngay").onchange = function () { st2.ngay = this.value || homNay(); tai(); };
            q(".hn-tai").onclick = tai;
            var sPb = q(".hn-pb"), sCa = q(".hn-ca");
            if (sPb) sPb.onchange = function () { st2.pb = this.value; nho("sb.cnhn.pb", st2.pb); ve(); };
            if (sCa) sCa.onchange = function () { st2.ca = this.value; nho("sb.cnhn.ca", st2.ca); ve(); };
            var bGm = host.querySelector(".hn-may-gan"); if (bGm) bGm.onclick = function () { ganMaMay(); };   // 10/12 Đợt 4
            host.querySelectorAll(".hn-anh").forEach(function (b) { b.onclick = function (ev) {   // 10/12 Đợt 4: ảnh lúc chấm vào / ra → trình xem tệp chung (cả 2 ảnh, mở đúng lượt)
                ev.stopPropagation(); xemAnhCham(b.dataset.cc, b.dataset.loai, b);
            }; });
            host.querySelectorAll("[data-tim]").forEach(function (b) { b.onclick = function () { st2.loc = ""; st2.timGoc = b.dataset.tim; st2.tim = b.dataset.tim.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").trim(); ve(); var n = host.querySelector(".hn-ds"); if (n) n.scrollIntoView({ block: "nearest" }); }; });
            host.querySelectorAll("[data-loc]").forEach(function (b) { b.onclick = function () { st2.loc = st2.loc === b.dataset.loc ? "" : b.dataset.loc; ve(); }; });
            host.querySelectorAll("[data-nhom]").forEach(function (b) { b.onclick = function () { st2.dong[b.dataset.nhom] = !st2.dong[b.dataset.nhom]; ve(); }; });
            var ip = q(".hn-q"), hen; ip.oninput = function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st2.timGoc = v; st2.tim = v.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").trim(); ve(); var n = host.querySelector(".hn-q"); n.focus(); n.setSelectionRange(v.length, v.length); }, 250); };
            var nh = q(".hn-nhachet"); if (nh) nh.onclick = function () { hoi("Gửi nhắc chấm công tới mọi người CHƯA chấm " + (st2.ngay === homNay() ? "hôm nay" : "ngày này") + "?", "Gửi nhắc").then(function (co) { if (co) nhac({ TatCa: 1 }); }); };
            host.querySelectorAll("[data-nhac]").forEach(function (b) { b.onclick = function () { b.disabled = true; nhac({ Ids: [b.dataset.nhac] }); }; });
            var timNg = function (id) { return (st2.d.Ds || []).filter(function (x) { return x.TkId === id; })[0]; };
            host.querySelectorAll("[data-sua],[data-ls]").forEach(function (b) { b.onclick = function () { var x = timNg(b.dataset.sua || b.dataset.ls); if (x) suaGio(x, st2.ngay, tai); }; });
            host.querySelectorAll("[data-nghi]").forEach(function (b) { b.onclick = function () { moNghi(b.dataset.nghi); }; });
            host.querySelectorAll(".hn-da [data-da]").forEach(function (b) { b.onclick = function () { (opt.moDuAn || function (id, t) { mo({ duAnId: id, tab: t }); })(b.dataset.da, b.dataset.tab); }; });
        }
        function nhac(d) { api("hn-nhac", $.extend({ Ngay: st2.ngay }, d)).then(function (r) { thongBao(r.SoNhac ? "Đã nhắc " + r.SoNhac + " người (chuông thông báo)." : "Không có ai cần nhắc (đã nhắc rồi)."); tai(); }, function (m) { thongBao(m, true); tai(); }); }
        function moNghi(id) {   // đơn xin nghỉ: popup sẵn có (nút Duyệt / Không duyệt) — hàm duyệt nằm ở sb-denghichoxuly.js
            var mo2 = function () { if (typeof showModal === "function") { showModal("/nghiphep/ShowViewPopup?id=" + id + "&ManHinh=XuLyCongViec", "full"); var w = $("#popupWindowModal").data("kendoWindow"); if (w) w.one("deactivate", tai); } };
            if (typeof window.duyetThongTinNghiPhepNew === "function") mo2(); else $.ajax({ url: "/js/sb-denghichoxuly.js", dataType: "script", cache: true }).always(mo2);
        }
        function ganMaMay() {   // 10/12 Đợt 4–5: RÀ MÃ MÁY CHẤM CÔNG — mã chưa gắn (gợi ý người theo ngày «chưa chấm» trùng ngày mã có lượt) + tình trạng mã từng nhân viên
            var o = document.createElement("div"); o.className = "cn-xem"; o.style.zIndex = 1080; o.setAttribute("role", "dialog"); o.setAttribute("aria-label", "Rà mã máy chấm công");
            var dong = function () { o.remove(); document.removeEventListener("keydown", phimG); }, phimG = function (e) { if (e.key === "Escape") dong(); };
            var ng = (st2.d.Ds || []).slice().sort(function (a, b) { return String(a.HoTen).localeCompare(String(b.HoTen), "vi"); });
            var ngay = function (s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + " " + s.slice(11) : ""; };
            if (!document.getElementById("sbMayRaCss")) { var cs = document.createElement("style"); cs.id = "sbMayRaCss";
                cs.textContent = ".hn-may-locs{display:flex;gap:6px;overflow-x:auto;margin-bottom:8px;padding-bottom:2px}.hn-may-locs .cn-nut{flex:0 0 auto;min-width:max-content;min-height:41px}" +
                    ".hn-may-dong{border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:8px 10px;margin-bottom:6px;display:grid;grid-template-columns:1fr auto;gap:6px;align-items:center}" +
                    ".hn-may-nut{display:flex;gap:6px;flex-wrap:wrap;justify-content:flex-end}.hn-may-nut .cn-nut{min-width:max-content}" +
                    "@media (max-width:767.98px){.hn-may-dong{grid-template-columns:1fr}.hn-may-nut{justify-content:stretch}.hn-may-nut .cn-nut{flex:1 1 0}}";
                document.head.appendChild(cs); }
            var TT = { KHONGMA: ["do", "Không có mã máy"], CHUATHAY: ["cam", "Có mã, chưa thấy lượt máy"], MAY: ["ok", "Máy đã nhận lượt"], KHONGDUNG: ["xam", "Không dùng máy"] }, loc = "CAN";
            o.innerHTML = "<div class='hn-may-hop' style='background:var(--color-white,#fff);border-radius:10px;padding:16px;max-width:720px;width:100%;max-height:88vh;overflow:auto'>" +
                "<div style='display:flex;align-items:center;gap:8px;margin-bottom:8px'><b style='flex:1'><i class='fa fa-fingerprint' aria-hidden='true'></i> Rà mã máy chấm công</b><a class='cn-nut' href='/ThongTinNhanSu#machamcong' title='Đối chiếu mã nhân sự ↔ mã chấm công, đổi mã theo quy cách (giữ mã máy cũ) — Thông tin nhân sự' style='flex:0 0 auto;min-width:max-content;text-decoration:none'>Mã NS ↔ chấm công</a><button type='button' class='cn-nut hn-may-x' aria-label='Đóng' title='Đóng (Esc)' style='flex:0 0 44px;width:44px;min-width:44px;padding:0'>✕</button></div>" +
                "<div class='hn-may-ds'><div class='hn-rong'>Đang tải…</div></div></div>";
            o.addEventListener("click", function (e) { if (e.target === o || e.target.closest(".hn-may-x")) dong(); });
            document.addEventListener("keydown", phimG); document.body.appendChild(o);
            var chonNg = function (cls, i, chon) {
                return "<select class='" + cls + "' data-i='" + i + "' aria-label='Chọn người' style='height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 8px;min-width:0'><option value=''>— Chọn người —</option>" +
                    ng.map(function (n) { return "<option value='" + esc(n.TkId) + "'" + (chon && String(chon).toLowerCase() === String(n.TkId).toLowerCase() ? " selected" : "") + ">" + esc(n.HoTen) + (n.PhongBan ? " · " + esc(n.PhongBan) : "") + "</option>"; }).join("") + "</select>";
            };
            var gan = function (ma, tk, b) {
                b.disabled = true;
                api("ctytd-may-gan", { MaMay: ma, TkId: tk }).then(function (g) { thongBao("Đã gán mã " + g.MaMay + (g.SoLuot ? " — " + g.SoLuot + " lượt vào bảng công." : " — lượt chấm sau sẽ tự vào bảng công.")); veDs(); tai(); }, function (m) { b.disabled = false; thongBao(m, true); });
            };
            var veDs = function () {
                var k0 = o.querySelector(".hn-may-ds"); if (!k0) return;
                api("ctytd-may-ra", {}).then(function (r) { ve(r, true); }, function (m) {
                    if (!/không hợp lệ|Could not find/i.test(String(m || ""))) { k0.innerHTML = "<div class='hn-rong'>" + esc(m) + "</div>"; return; }
                    api("ctytd-may-ds", {}).then(function (r) { ve(r, false); }, function (m2) { k0.innerHTML = "<div class='hn-rong'>" + esc(m2) + "</div>"; });   // máy chủ chưa cập nhật Đợt 5
                });
            };
            var ve = function (r, coRa) {
                var cg = (r && r.ChuaGan) || [], dg = (r && r.DaGan) || [], nv = (r && r.Nguoi) || [], k = o.querySelector(".hn-may-ds"); if (!k) return;
                var dem = { CAN: 0, KHONGMA: 0, CHUATHAY: 0, MAY: 0, KHONGDUNG: 0 };
                nv.forEach(function (x) { dem[x.TinhTrang] = (dem[x.TinhTrang] || 0) + 1; if (x.TinhTrang === "KHONGMA" || x.TinhTrang === "CHUATHAY") dem.CAN++; });
                var h = "<h5 style='font-size:14px;margin:4px 0 6px'>Mã trên máy chưa gắn người <small style='font-weight:400;color:var(--text-muted,#6b7785)'>(35 ngày)</small></h5>" + (cg.length ? cg.map(function (x, i) {
                    var gy = x.GoiY || [], chac = gy.length === 1 || (gy.length > 1 && gy[0].Khop > gy[1].Khop);
                    return "<div style='border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:8px 10px;margin-bottom:8px'><div><b>Mã " + esc(x.MaMay) + "</b> <small>· " + x.SoLuot + " lượt · " + x.SoNgay + " ngày · " + esc(ngay(x.Dau)) + " → " + esc(ngay(x.Cuoi)) + "</small></div>" +
                        (gy.length ? "<div style='font-size:12.5px;margin-top:4px'>Gợi ý (chưa chấm đúng những ngày mã này có lượt): " + gy.map(function (g) { return "<button type='button' class='hn-may-gy' data-i='" + i + "' data-tk='" + esc(g.TkId) + "' style='border:1px solid var(--border-color,#e2e7ee);background:none;border-radius:8px;padding:2px 8px;margin:2px;min-height:32px;cursor:pointer'>" + esc(g.HoTen) + " <small>" + g.Khop + "/" + g.Tong + " ngày</small></button>"; }).join("") + "</div>" : "") +
                        "<div style='display:grid;grid-template-columns:1fr auto;gap:8px;margin-top:6px'>" + chonNg("hn-may-ng", i, chac ? gy[0].TkId : "") + "<button type='button' class='cn-nut chinh hn-may-ok' data-i='" + i + "' style='min-width:max-content'>Gán</button></div></div>";
                }).join("") : "<div class='hn-rong' style='padding:10px'>Không có mã chưa gắn.</div>");
                if (coRa) {
                    var ds = nv.filter(function (x) { return loc === "TATCA" || (loc === "CAN" ? (x.TinhTrang === "KHONGMA" || x.TinhTrang === "CHUATHAY") : x.TinhTrang === loc); });
                    h += "<h5 style='font-size:14px;margin:12px 0 6px'>Mã máy của từng nhân viên</h5><div class='hn-may-locs' role='group' aria-label='Lọc'>" +
                        [["CAN", "Cần xem"], ["KHONGMA", "Không có mã"], ["CHUATHAY", "Chưa thấy lượt"], ["MAY", "Máy đã nhận"], ["KHONGDUNG", "Không dùng máy"], ["TATCA", "Tất cả"]].map(function (c) {
                            return "<button type='button' class='cn-nut hn-may-loc" + (loc === c[0] ? " chinh" : "") + "' data-loc='" + c[0] + "'>" + c[1] + (c[0] !== "TATCA" ? " (" + (dem[c[0]] || 0) + ")" : "") + "</button>";
                        }).join("") + "</div>" + (ds.length ? ds.map(function (x) {
                            var t = TT[x.TinhTrang] || ["xam", x.TinhTrang], ma = [x.MaNV ? "Mã NV " + esc(x.MaNV) : "", x.MaGan ? "gán tay " + esc(x.MaGan) : "", x.MaNhanSu ? "mã NS " + esc(x.MaNhanSu) : ""].filter(Boolean).join(" · ") || "chưa có mã";
                            return "<div class='hn-may-dong'>" +
                                "<div style='min-width:0'><b>" + esc(x.HoTen || x.UserName) + "</b> <span class='hn-nhan " + t[0] + "'>" + t[1] + "</span><div style='font-size:12.5px;color:var(--text-muted,#6b7785)'>" + ma +
                                " · " + (x.LuotMay ? x.LuotMay + " lượt máy, cuối " + esc(ngay(x.MayCuoi)) : "0 lượt máy") + " · chưa chấm " + (x.SoChua || 0) + "/" + (x.SoNgayLam || 0) + " ngày" + (x.PhongBan ? " · " + esc(x.PhongBan) : "") + "</div></div>" +
                                "<div class='hn-may-nut'>" + (x.TinhTrang !== "KHONGDUNG" && x.TinhTrang !== "MAY" ? "<button type='button' class='cn-nut chinh hn-may-ganma' data-tk='" + esc(x.TkId) + "' data-ten='" + esc(x.HoTen || x.UserName) + "' style='min-width:max-content'>Gán mã</button>" : "") +
                                "<button type='button' class='cn-nut hn-may-kd' data-tk='" + esc(x.TkId) + "' data-kd='" + (x.TinhTrang === "KHONGDUNG" ? 0 : 1) + "' style='min-width:max-content'>" + (x.TinhTrang === "KHONGDUNG" ? "Dùng máy lại" : "Không dùng máy") + "</button></div></div>";
                        }).join("") : "<div class='hn-rong' style='padding:10px'>Không có ai.</div>");
                }
                if (dg.length) h += "<div style='margin-top:10px;font-size:13px'><b>Đã gán tay</b>" + dg.map(function (x) { return "<div>Mã " + esc(x.MaMay) + " → " + esc(x.HoTen) + " <small style='color:var(--text-muted,#6b7785)'>(" + esc(x.NguoiGan || "") + " " + esc(ngay(x.NgayGan)) + ")</small></div>"; }).join("") + "</div>";
                k.innerHTML = h;
                k.querySelectorAll(".hn-may-gy").forEach(function (b) { b.onclick = function () { var sel = k.querySelector(".hn-may-ng[data-i='" + b.dataset.i + "']"); if (sel) sel.value = Array.prototype.filter.call(sel.options, function (op) { return op.value.toLowerCase() === b.dataset.tk.toLowerCase(); }).map(function (op) { return op.value; })[0] || ""; }; });
                k.querySelectorAll(".hn-may-ok").forEach(function (b) { b.onclick = function () {
                    var x = cg[+b.dataset.i], sel = k.querySelector(".hn-may-ng[data-i='" + b.dataset.i + "']"), tk = sel && sel.value;
                    if (!tk) return thongBao("Chọn người cho mã " + x.MaMay + ".", true);
                    gan(x.MaMay, tk, b);
                }; });
                k.querySelectorAll(".hn-may-loc").forEach(function (b) { b.onclick = function () { loc = b.dataset.loc; ve(r, coRa); }; });
                k.querySelectorAll(".hn-may-ganma").forEach(function (b) { b.onclick = function () {
                    nhap("Mã chấm công của «" + b.dataset.ten + "» trên máy (số hiện trên máy khi người này chấm):", "", "Gán").then(function (v) { v = String(v || "").trim(); if (v) gan(v, b.dataset.tk, b); });
                }; });
                k.querySelectorAll(".hn-may-kd").forEach(function (b) { b.onclick = function () {
                    b.disabled = true;
                    api("ctytd-may-khongdung", { TkId: b.dataset.tk, KhongDung: +b.dataset.kd }).then(function () { thongBao(+b.dataset.kd ? "Đã đánh dấu không dùng máy chấm công." : "Đã bỏ đánh dấu."); veDs(); tai(); }, function (m) { b.disabled = false; thongBao(m, true); });
                }; });
            };
            veDs();
        }
        function tai() {
            if (!st2.d) host.innerHTML = "<div class='cnhn'><div class='hn-rong'>Đang tải…</div></div>";
            var cu = function () {
                api("hn-tongquan", { Ngay: st2.ngay }).then(function (d) { if (!host.isConnected) return; st2.x = null; st2.d = d; ve(); },
                    function (m) { host.innerHTML = "<div class='cnhn'><div class='hn-rong'>" + esc(m) + "</div></div>"; });
            };
            if (st2.khongMoi) return cu();
            api("ctytd-tongquan", { Ngay: st2.ngay }).then(function (r) {
                if (!host.isConnected) return;
                if (!r || !r.Goc) { st2.khongMoi = 1; return cu(); }
                var them = {}; (r.Them || []).forEach(function (x) { them[x.TkId] = x; });
                (r.Goc.Ds || []).forEach(function (x) { var t = them[x.TkId]; if (t) { for (var k in t) if (k !== "TkId") x[k] = t[k]; } });
                st2.x = r; st2.d = r.Goc; ve(); taiMayTt();
            }, function (m) {
                if (/không hợp lệ|Could not find|không tìm thấy thủ tục/i.test(String(m || ""))) { st2.khongMoi = 1; return cu(); }   // SQL / BE chưa có lệnh mới
                host.innerHTML = "<div class='cnhn'><div class='hn-rong'>" + esc(m) + "</div></div>";
            });
        }
        var kyTh = (function () {   // 10/12 Đợt 6: ?tonghop=tu,den (chuông «Chuyên cần tuần / tháng») → mở thẳng «Tổng hợp theo kỳ» đúng kỳ, chỉ một lần
            try { var q = new URLSearchParams(location.search), v = q.get("tonghop"); if (!v) return null; q.delete("tonghop"); history.replaceState(null, "", location.pathname + (q.toString() ? "?" + q : "") + location.hash); var a = v.split(","); return { tu: a[0], den: a[1] }; } catch (e) { return null; }
        })();
        if (kyTh) { st2.che = "th"; tongHop(host, function () { st2.che = ""; if (st2.d) ve(); else tai(); }, kyTh); } else tai();
        ngheMay(host, function () { return st2.che !== "th" && st2.ngay === homNay() && !!host.offsetParent; }, tai);
        var dem = setInterval(function () { if (!host.isConnected) return clearInterval(dem); if (!document.hidden && st2.che !== "th" && st2.ngay === homNay() && host.offsetParent && (st2.x || ++st2.dem % 4 === 0)) tai(); }, 30000);   // 10/12: 30 giây (bản cũ 120 giây)
    }

    /* ---------- 05/12: CÔNG CỦA TÔI — lịch tháng (nhân viên tự xem + xin bổ sung công, xin nghỉ, làm tại nhà) ----------
       Ô ngày: giờ vào–ra, muộn, thiếu giờ ra, nghỉ phép, làm tại nhà, đơn bổ sung (chờ / duyệt / từ chối). Ngày làm việc (T2–T6) đã qua mà không có công → đỏ «Thiếu công». */
    function congToi(host) {
        if (!host) return; css();
        if (!document.getElementById("sbCnCtCss")) {
            var c = document.createElement("style"); c.id = "sbCnCtCss";
            c.textContent =
                ".cnct{font-size:14px;line-height:1.35}.cnct .ct-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:10px}.cnct .ct-dau b{font-size:15px;margin-right:auto}" +
                ".cnct .ct-dau input[type=month]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px}" +
                ".cnct .ct-tong{display:grid;grid-template-columns:repeat(auto-fill,minmax(120px,1fr));gap:8px;margin-bottom:10px}.cnct .ct-tong div{padding:8px 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}" +
                ".cnct .ct-tong b{display:block;font-size:19px}.cnct .ct-tong span{font-size:12px;color:var(--font-color,#7a869c)}.cnct .ct-tong .do b{color:var(--color-danger-text,#c0392b)}.cnct .ct-tong .cam b{color:var(--color-warning-text,#c77700)}" +
                ".cnct .ct-lich{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:6px;min-height:413px}.cnct .ct-thu{font-size:12px;font-weight:600;text-align:center;color:var(--font-color,#7a869c);padding:4px 0}" +
                ".cnct .ct-o{min-height:78px;padding:6px 7px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--color-white,#fff);text-align:left;cursor:pointer;display:flex;flex-direction:column;gap:2px;font-size:12px}" +
                ".cnct .ct-o:hover{border-color:var(--primary-color,#3166b3)}.cnct .ct-o .so{font-weight:700;font-size:13px}.cnct .ct-o.hn{box-shadow:inset 0 0 0 2px var(--primary-color,#3166b3)}" +
                ".cnct .ct-o.ct-cn{background:var(--bg-color,#f5f7fa)}.cnct .ct-o.tl{opacity:.55;cursor:default}.cnct .ct-o.thieu{border-color:color-mix(in srgb,var(--danger-color,#c0392b) 55%,transparent);background:color-mix(in srgb,var(--danger-color,#c0392b) 6%,#fff)}" +
                ".cnct .ct-bang .sb-tt-bs{font-size:11.5px}.cnct .ct-o{min-width:0}.cnct .ct-o .sb-tt{display:block;max-width:100%;overflow:hidden;text-overflow:ellipsis;font-size:10.5px;padding:0 6px}@media (max-width:767.98px){.cnct .ct-o .sb-tt{font-size:9.5px;padding:0 3px}}.cnct .ct-ngay h4 .sb-tt{font-size:13px;vertical-align:middle}" +   // 14/12 Đợt 2
                ".cnct .ct-o i.n{font-style:normal;display:inline-block;padding:0 6px;border-radius:8px;border:1px solid currentColor;font-size:10.5px;font-weight:600;width:max-content}" +
                ".cnct .n.do{color:var(--color-danger-text,#c0392b)}.cnct .n.cam{color:var(--color-warning-text,#c77700)}.cnct .n.ok{color:var(--color-success-text,#1f9d55)}.cnct .n.xanh{color:var(--primary-color,#3166b3)}.cnct .n.xam{color:var(--font-color,#7a869c)}" +
                ".cnct .ct-ngay{margin-top:12px;padding:12px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}.cnct .ct-ngay h4{font-size:15px;margin:0 0 8px}" +
                ".cnct .ct-form{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:8px;margin-top:8px}.cnct .ct-form label{display:flex;flex-direction:column;gap:2px;font-size:13px;margin:0}" +
                ".cnct .ct-form input,.cnct .ct-form select,.cnct .ct-form textarea{min-width:0;width:100%;box-sizing:border-box;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px 10px;font:inherit}.cnct .ct-form .rong{grid-column:1/-1}" +
                ".cnct .ct-anhdon{display:flex;flex-direction:column;gap:4px;font-size:13px}.cnct .ct-anhdon small{color:var(--font-color,#7a869c)}" +   // 10/12 Đợt 6: ảnh minh chứng
                ".cnct .ct-anh-ds{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.cnct .ct-form label.ct-anh-chon{display:inline-flex;flex-direction:row;align-items:center;gap:6px;min-height:41px;min-width:max-content;cursor:pointer;font-size:14px}" +
                ".cnct .ct-anh-moi{position:relative;width:64px;height:64px;border-radius:8px;overflow:hidden;border:1px solid var(--border-color,#e2e7ee)}.cnct .ct-anh-moi img{width:100%;height:100%;object-fit:cover;cursor:zoom-in}" +
                ".cnct .ct-anh-moi button{position:absolute;top:2px;right:2px;width:24px;height:24px;border:0;border-radius:50%;background:rgba(0,0,0,.55);color:#fff;font-size:12px;line-height:24px;padding:0}" +
                ".cnct .ct-nut{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px}.cnct .ct-nut .cn-nut{flex:1 1 160px}" +
                ".cnct .ct-xn{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;padding:10px 12px;margin-bottom:10px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);font-size:13.5px}" +   // 10/12 Đợt 7: xác nhận bảng công tháng
                ".cnct .ct-xn.cam{border-color:color-mix(in srgb,var(--color-warning,#d97706) 40%,transparent);background:var(--color-warning-bg,#fff8ec)}.cnct .ct-xn.do{border-color:color-mix(in srgb,var(--color-danger,#dc2626) 35%,transparent);background:var(--color-danger-bg,#fff3f3)}.cnct .ct-xn.ok{border-color:color-mix(in srgb,var(--success-color,#1f9d55) 45%,transparent)}" +
                ".cnct .ct-xn .nd{flex:1 1 300px;min-width:0}.cnct .ct-xn .nd b{font-size:14.5px}.cnct .ct-xn .nd small{display:block;color:var(--font-color,#7a869c);font-size:12px;margin-top:2px}" +
                ".cnct .ct-xn .nut{display:flex;flex-wrap:wrap;gap:8px}.cnct .ct-xn .nut .cn-nut{min-width:max-content}.cnct .ct-xn .kn{flex:1 1 100%;display:grid;grid-template-columns:1fr;gap:8px}" +
                ".cnct .ct-xn .kn textarea,.cnct .ct-xn .kn input{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px 10px;font:inherit;width:100%}" +
                ".cnct .ct-xn .tl{flex:1 1 100%;padding:8px 10px;border-radius:8px;background:var(--bg-color,#f5f7fa);font-size:13px}" +
                /* 11/12 hình 36 — màu theo biến theme */
                ".cnct .ct36-dau{display:grid;grid-template-columns:minmax(240px,1.3fr) repeat(3,minmax(0,1fr));gap:10px;margin-bottom:10px}" +
                ".cnct .ct36-nguoi,.cnct .ct36-the{display:flex;align-items:center;gap:12px;padding:12px 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);min-width:0}" +
                ".cnct .ct36-nguoi .av{flex:none;width:52px;height:52px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-weight:700;font-size:17px;color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 12%,transparent)}" +
                ".cnct .ct36-nguoi div{min-width:0}.cnct .ct36-nguoi b{display:block;font-size:15.5px;color:var(--primary-color,#3166b3)}.cnct .ct36-nguoi b small{color:var(--font-color,#7a869c);font-weight:500}.cnct .ct36-nguoi small{display:block;font-size:12.5px;color:var(--font-color,#7a869c)}" +
                ".cnct .ct36-the>i{font-size:26px;color:var(--primary-color,#3166b3);flex:none}.cnct .ct36-the span{display:block;font-size:12.5px;color:var(--font-color,#7a869c);font-weight:600}.cnct .ct36-the b{font-size:22px;color:var(--primary-color,#3166b3);font-variant-numeric:tabular-nums;white-space:nowrap}.cnct .ct36-the b small{font-size:13px;font-weight:500;color:var(--font-color,#7a869c)}" +
                ".cnct .ct36-the.ot{background:color-mix(in srgb,var(--color-warning,#d97706) 8%,var(--color-white,#fff))}.cnct .ct36-the.ot>i,.cnct .ct36-the.ot b{color:var(--color-warning-text,#c77700)}" +
                ".cnct .ct-gat{display:inline-flex;gap:2px;padding:3px;border-radius:8px;background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,transparent);margin-bottom:10px;max-width:100%;overflow-x:auto}" +
                ".cnct .ct-gat button{flex:none;min-height:36px;padding:0 14px;border:0;border-radius:6px;background:transparent;color:var(--font-color,#7a869c);font-weight:600;font-size:13px;display:inline-flex;align-items:center;gap:6px}.cnct .ct-gat button[aria-pressed=true]{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);box-shadow:0 1px 3px rgba(16,24,40,.12)}" +
                ".cnct .ct-bang36{display:grid;grid-template-columns:minmax(0,1fr) minmax(240px,290px);gap:10px;align-items:start}" +
                ".cnct .ct-bang-boc{overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);min-height:413px;max-height:70vh}" +
                ".cnct .ct-bang{width:100%;border-collapse:collapse;font-size:13px;font-variant-numeric:tabular-nums}.cnct .ct-bang th{position:sticky;top:0;z-index:1;background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,var(--color-white,#fff));padding:7px 8px;text-align:center;font-weight:700;white-space:nowrap;line-height:1.2}.cnct .ct-bang th small{font-weight:500;color:var(--font-color,#7a869c)}" +
                ".cnct .ct-bang td{padding:6px 8px;border-top:1px solid var(--border-color,#e2e7ee);text-align:center;white-space:nowrap}.cnct .ct-bang td:last-child{text-align:left;white-space:normal}.cnct .ct-bang tbody tr{cursor:pointer}.cnct .ct-bang tbody tr:hover,.cnct .ct-bang tr.chon{background:color-mix(in srgb,var(--primary-color,#3166b3) 7%,transparent)}" +
                ".cnct .ct-bang tr.ct-t7 .thu{color:var(--primary-color,#3166b3);font-weight:700}.cnct .ct-bang tr.ct-cnh{background:color-mix(in srgb,var(--color-danger,#dc2626) 5%,transparent)}.cnct .ct-bang tr.ct-cnh .thu{color:var(--color-danger-text,#c0392b);font-weight:700}.cnct .ct-bang tr.tl{opacity:.55}" +
                ".cnct .ct-bang .muon{color:var(--color-danger-text,#c0392b);font-weight:700}.cnct .ct-bang td.ot{color:var(--color-warning-text,#c77700);font-weight:600}.cnct .ct-bang i.n{font-style:normal;display:inline-block;padding:1px 7px;border-radius:9px;font-size:11.5px;font-weight:600;white-space:nowrap;background:color-mix(in srgb,currentColor 10%,transparent)}" +
                ".cnct .ct-th36{border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);padding:12px}.cnct .ct-th36 h5{font-size:15px;font-weight:700;margin:0 0 8px;color:var(--primary-color,#3166b3)}" +
                ".cnct .ct-th36 ul{list-style:none;margin:0;padding:0;display:grid;gap:2px}.cnct .ct-th36 li{display:flex;align-items:center;gap:10px;padding:7px 8px;border-radius:8px;font-size:13.5px}.cnct .ct-th36 li i{width:18px;text-align:center;color:var(--primary-color,#3166b3)}.cnct .ct-th36 li span{flex:1}.cnct .ct-th36 li b{white-space:nowrap;font-variant-numeric:tabular-nums}" +
                ".cnct .ct-th36 li.ot i,.cnct .ct-th36 li.ot b{color:var(--color-warning-text,#c77700)}.cnct .ct-th36 li.tong{margin-top:4px;background:color-mix(in srgb,var(--primary-color,#3166b3) 8%,transparent)}.cnct .ct-th36 li.tong b{color:var(--primary-color,#3166b3);font-size:15px}.cnct .ct-th36 p{margin:8px 0 0;font-size:12px;color:var(--font-color,#7a869c)}" +
                ".cnct .ct36-nut{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-top:12px}.cnct .ct36-nut .cn-nut{min-height:44px;justify-content:center}" +
                "@media (max-width:1199.98px){.cnct .ct36-dau{grid-template-columns:repeat(3,minmax(0,1fr))}.cnct .ct36-nguoi{grid-column:1/-1}.cnct .ct-bang36{grid-template-columns:1fr}.cnct .ct36-nut{grid-template-columns:repeat(2,minmax(0,1fr))}}" +
                "@media (max-width:767.98px){.cnct .ct36-dau{gap:8px}.cnct .ct36-the{flex-direction:column;align-items:flex-start;gap:2px;padding:10px}.cnct .ct36-the>i{font-size:18px}.cnct .ct36-the b{font-size:17px}.cnct .ct-bang td,.cnct .ct-bang th{padding:5px 4px;font-size:12px}.cnct .ct-gat{display:flex}.cnct .ct-gat button{flex:1 1 0;justify-content:center}}" +
                "@media (max-width:767.98px){.cnct .ct-lich{gap:3px}.cnct .ct-o{min-height:58px;padding:4px;font-size:10.5px}.cnct .ct-o .gio{display:none}.cnct .ct-o i.n{font-size:9.5px;padding:0 3px}.cnct .ct-tong{grid-template-columns:repeat(3,1fr)}}";
            document.head.appendChild(c);
        }
        var st3 = { thang: homNay().slice(0, 7), d: null, chon: null, x: null, kieu: (function () { try { return localStorage.getItem('sbCtKieu') || 'bang'; } catch (x) { return 'bang'; } })() };   // 11/12 hình 36: «Bảng chấm công» (mặc định) | «Lịch tháng»
        (function () {   // 10/12 Đợt 5: link sâu ?tab=congtoi&ngay=yyyy-mm-dd (chuông «ngày … chưa có chấm công») → mở đúng ngày để gửi bổ sung công
            var q = new URLSearchParams(location.search), d = q.get("ngay");
            if (q.get("tab") === "congtoi" && /^\d{4}-\d{2}-\d{2}$/.test(d || "") && d <= homNay()) { st3.thang = d.slice(0, 7); st3.chon = d; st3.cuon = 1; }
            var bcq = q.get("bangcong");   // 10/12 Đợt 7: ?tab=congtoi&bangcong=yyyy-mm (chuông «xác nhận bảng công» / «khiếu nại đã trả lời») → mở tháng đó, cuộn tới khối xác nhận
            if (q.get("tab") === "congtoi" && /^\d{4}-\d{2}$/.test(bcq || "") && bcq < homNay().slice(0, 7)) { st3.thang = bcq; st3.cuonXn = 1; }
            if (q.get("tab") === "congtoi" && q.get("doica") === "1") st3.moDc = 1;   // 10/12 Đợt 8: chuông đổi ca → mở khung Đổi ca
        })();
        function them(x) { return (st3.x && st3.x[x.Ngay]) || null; }   // phần bổ sung ctytd-cuatoi (ngày nghỉ / lễ, ảnh, sửa giờ, giải trình, trừ điểm)
        var THU = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
        function nhan(x) {
            var a = [];
            if (x.Nghi === 2) a.push(["xam", "Nghỉ phép"]); else if (x.Nghi === 1 || x.Nghi === 0) a.push(["cam", "Xin nghỉ"]);
            if (x.Wfh === 2) a.push(["xanh", "Tại nhà"]); else if (x.Wfh === 1 || x.Wfh === 0) a.push(["cam", "Xin tại nhà"]);
            var e = them(x), gt = e && e.BsLoai === "GIAITRINH";
            if (e && e.HeSo === 0 && e.TenNghi && x.T0 < 5) a.push(["xam", e.TenNghi]);
            if (x.Muon > 0) a.push([gt && x.BoSung === 1 ? "xam" : "cam", "Muộn " + x.Muon + "′" + (gt && x.BoSung === 1 ? " (có lý do)" : "")]);
            if (x.ThieuRa) a.push(["do", "Thiếu giờ ra"]);
            var tBs = gt ? "giải trình" : "bổ sung";
            if (x.BoSung === 0) a.push(["cam", "Chờ duyệt " + tBs]); else if (x.BoSung === 1) a.push(["ok", gt ? "Đã giải trình" : "Đã bổ sung"]); else if (x.BoSung === 9) a.push(["do", (gt ? "Giải trình" : "Bổ sung") + " bị từ chối"]);
            if (laThieu(x)) a.push(["do", "Thiếu công"]);
            if (e && e.TruMa) a.push(truCu(x, e) ? ["xam", "Trừ điểm sẽ tính lại"] : e.TruTinh ? ["do", "−" + (st3.d.x && st3.d.x.DiemMoiNgay || 1) + " điểm"] : ["xam", "Chờ xác nhận trừ điểm"]);
            if (e && e.SoSua) a.push(["xanh", "Đã sửa giờ"]);
            if (e && e.OtKhai > 0) { var otCho = (+e.OtChoCon || 0) + (+e.OtChoHt || 0); a.push([e.OtLech || otCho ? "cam" : "xanh", "OT " + (+e.OtKhai) + "h" + (otCho ? " chờ duyệt" : e.OtDuyet > 0 ? " ✓" : "") + (e.OtLech ? " ⚠" : "")]); }   // Đợt 8: trạng thái theo duyệt việc con / hoàn thành (QLCV)
            if (e && e.DoiCaCho) a.push(["cam", "Đổi ca chờ"]); else if (e && e.CaNguon === "DOI") a.push(["xanh", "Đổi ca"]); if (e && e.NghiBu > 0) a.push(["xanh", "Nghỉ bù " + (+e.NghiBu) + "h"]); if (e && e.GioSai) a.push(["do", "Giờ sai"]);   // 10/12 Đợt 9   // 10/12 Đợt 8   // 10/12 Đợt 7: tăng ca khai trong công việc
            return a;
        }
        function truCu(x, e) { return (e.TruMa === "V" && !!x.GioVao) || (e.TruMa === "TR" && !!x.GioRa); }   // bảng công tháng chưa cập nhật giờ mới (sửa / bổ sung) → điểm tính lại khi tổng hợp
        function laThieu(x) { var e = them(x); return !x.TuongLai && !(st3.d && x.Ngay === st3.d.HomNay) &&   /* 14/12 Đợt 2: hôm nay không bao giờ tính thiếu / vắng */ (e ? e.HeSo > 0 : x.T0 <= 4) && !x.GioVao && x.Nghi !== 2 && x.Wfh !== 2 && x.BoSung !== 0 && x.BoSung !== 1; }
        function ve() {
            var d = st3.d, ng = d.Ngay || [], lech = ng.length ? ng[0].T0 : 0;
            var tong = { cong: 0, muon: 0, thieu: 0, nghi: 0, cho: 0 };
            ng.forEach(function (x) { if (x.GioVao) tong.cong++; if (x.Muon > 0) tong.muon++; if (laThieu(x) || x.ThieuRa) tong.thieu++; if (x.Nghi === 2) tong.nghi++; if (x.BoSung === 0) tong.cho++; });
            var o = ""; for (var i = 0; i < lech; i++) o += "<div></div>";
            o += ng.map(function (x) {
                var e0 = them(x), cls = ((e0 ? e0.HeSo === 0 : x.T0 === 6) ? " ct-cn" : "")   /* 07/12: không dùng lớp «cn» — trùng .cn{position:fixed} của popup Chấm nhanh làm ô Chủ nhật phủ kín màn */ + (x.TuongLai ? " tl" : "") + (x.Ngay === d.HomNay ? " hn" : "") + (laThieu(x) || x.ThieuRa ? " thieu" : "");
                return "<button type='button' class='ct-o" + cls + "' data-ngay='" + x.Ngay + "'" + (x.TuongLai ? " disabled" : "") + "><span class='so'>" + Number(x.Ngay.slice(8)) + "</span>" +
                    (x.GioVao ? "<span class='gio'>" + esc(x.GioVao) + "–" + esc(x.GioRa || "?") + "</span>" : "") +
                    (function () { var k = ngay36(x); return k.loai && k.loai !== "ok" && k.loai !== "cho" ? ttHuy(k.loai, k.tt[1]) : ""; })() +   // 14/12 Đợt 2
                    nhan(x).filter(function (n) { return !/^(Thiếu công|Nghỉ phép|Tại nhà)$/.test(n[1]); }).map(function (n) { return "<i class='n " + n[0] + "'>" + esc(n[1]) + "</i>"; }).join("") + "</button>";
            }).join("");
            host.innerHTML = "<div class='cnct'><div class='ct-dau'><b><i class='fa fa-calendar-check' style='color:var(--primary-color)' aria-hidden='true'></i> Công của tôi" + (d.HoTen ? " · " + esc(d.HoTen) : "") + "</b>" +
                "<input type='month' class='ct-thang' value='" + esc(st3.thang) + "' max='" + homNay().slice(0, 7) + "' aria-label='Tháng'>" +
                "<button type='button' class='cn-nut ct-doica-mo' title='Xin đổi ca / đổi với đồng nghiệp'><i class='fa fa-exchange-alt' aria-hidden='true'></i> Đổi ca" + (d.x && (d.x.DoiCaNho || d.x.DoiCaGui) ? " <span class='hn-nhan cam' style='margin-left:2px'>" + (d.x.DoiCaNho ? d.x.DoiCaNho + " chờ bạn" : d.x.DoiCaGui + " đang chờ") + "</span>" : "") + "</button>" +   // 10/12 Đợt 8
                "<button type='button' class='cn-nut ct-tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button></div>" +
                veDau36(d) +
                "<div class='ct-tong'><div><b>" + tong.cong + "</b><span>Ngày có công</span></div><div class='cam'><b>" + tong.muon + "</b><span>Đi muộn</span></div><div class='do'><b>" + tong.thieu + "</b><span>Thiếu công / giờ ra</span></div>" +
                "<div><b>" + tong.nghi + "</b><span>Nghỉ phép</span></div><div class='cam'><b>" + tong.cho + "</b><span>Đơn chờ duyệt</span></div>" +
                (d.x && d.x.PhepNam ? "<div class='ct-phep" + (d.x.PhepNam.ConLai < 0 ? " do" : "") + "' role='button' tabindex='0' style='cursor:pointer' title='Phép năm " + esc(d.x.PhepNam.Nam) + ": được hưởng " + esc(gioNgay(d.x.PhepNam.DuocHuong)) + " · đã nghỉ " + esc(gioNgay(d.x.PhepNam.DaNghi)) + (d.x.PhepNam.DangXuLy > 0 ? " · chờ duyệt " + esc(gioNgay(d.x.PhepNam.DangXuLy)) : "") + " — bấm xem chi tiết'><b>" + (Math.round((+d.x.PhepNam.ConLai || 0) / 8 * 10) / 10).toLocaleString("vi-VN") + "</b><span>Ngày phép năm còn</span></div>" : "") +   // 10/12 Đợt 8
                (d.x && d.x.NghiBuConLai != null && (d.x.NghiBuConLai !== 0 || ng.some(function (y) { var e1 = them(y); return e1 && e1.HeSo === 0 && y.GioVao; })) ? "<div class='ct-nghibu" + (d.x.NghiBuConLai < 0 ? " do" : "") + "' role='button' tabindex='0' style='cursor:pointer' title='Nghỉ bù: làm ngày nghỉ thì chọn tăng ca hoặc nghỉ bù — bấm để xem / chọn'><b>" + gioNgay(d.x.NghiBuConLai) + "</b><span>Nghỉ bù còn</span></div>" : "") +   // 10/12 Đợt 9
                (d.x && d.x.DiemTru != null ? "<div class='" + (d.x.DiemTru > 0 ? "do" : "") + "' title='Thiếu chấm công tại công ty: " + (d.x.DiemMoiNgay || 1) + " điểm / ngày, tối đa " + (d.x.TranDiem || "") + " điểm / tháng" + (d.x.SoNgayChoXacNhan ? " · " + d.x.SoNgayChoXacNhan + " ngày chờ trưởng phòng xác nhận" : "") + "'><b>" + (d.x.DiemTru > 0 ? "−" : "") + d.x.DiemTru + "</b><span>Trừ điểm tháng" + (d.x.SoNgayChoXacNhan ? " · " + d.x.SoNgayChoXacNhan + " chờ" : "") + "</span></div>" : "") + "</div>" +
                "<div class='ct-xn-o'></div>" +   // 10/12 Đợt 7: xác nhận bảng công tháng (nạp riêng)
                "<div class='ct-gat' role='group' aria-label='Kiểu xem'><button type='button' data-k='bang' aria-pressed='" + (st3.kieu !== "lich") + "'><i class='fa fa-calendar-alt' aria-hidden='true'></i> Bảng chấm công</button>" +
                    "<button type='button' data-k='lich' aria-pressed='" + (st3.kieu === "lich") + "'><i class='fa fa-th' aria-hidden='true'></i> Lịch tháng</button></div>" +
                (st3.kieu === "lich" ? "<div class='ct-lich'>" + THU.map(function (t) { return "<div class='ct-thu'>" + t + "</div>"; }).join("") + o + "</div>" : veBang36(d)) + "<div class='ct-ngay-o'></div>" +
                veNut36() +
                "<p style='margin:8px 0 0;font-size:12px;color:var(--font-color,#7a869c)'>Ca " + esc(d.CaBatDau) + "–" + esc(d.CaKetThuc) + " · muộn khi vào trễ quá " + ((d.x && +d.x.Grace) || 15) + " phút · bấm một ngày để xem chi tiết, xin bổ sung công, xin nghỉ hoặc làm tại nhà" + (d.QuanLy ? " · đơn gửi tới " + esc(d.QuanLy) : "") + ".</p></div>";
            host.querySelector(".ct-thang").onchange = function () { st3.thang = this.value || homNay().slice(0, 7); st3.chon = null; tai(); };
            host.querySelector(".ct-tai").onclick = tai;
            host.querySelector(".ct-doica-mo").onclick = function () { moDoiCa({}, tai); };   // 10/12 Đợt 8
            var bNb = host.querySelector(".ct-nghibu"); if (bNb) { bNb.onclick = function () { moNghiBu({}, tai); }; bNb.onkeydown = function (ev) { if (ev.key === "Enter" || ev.key === " ") { ev.preventDefault(); moNghiBu({}, tai); } }; }   // 10/12 Đợt 9
            var bPh = host.querySelector(".ct-phep"); if (bPh) { bPh.onclick = function () { moPhep(tai); }; bPh.onkeydown = function (ev) { if (ev.key === "Enter" || ev.key === " ") { ev.preventDefault(); moPhep(tai); } }; }
            if (st3.moDc) { st3.moDc = 0; moDoiCa({}, tai); }
            host.querySelectorAll(".ct-o[data-ngay]").forEach(function (b) { b.onclick = function () { st3.chon = b.dataset.ngay; veNgay(); }; });
            if (st3.chon) veNgay();
            veXn();
            host.querySelectorAll(".ct-gat [data-k]").forEach(function (b) { b.onclick = function () { st3.kieu = b.dataset.k; try { localStorage.setItem("sbCtKieu", st3.kieu); } catch (x) { } ve(); }; });
            host.querySelectorAll(".ct-bang tr[data-ngay]").forEach(function (r) { r.onclick = function () { st3.chon = r.dataset.ngay; veNgay(); }; r.onkeydown = function (ev) { if (ev.key === "Enter") r.onclick(); }; });
            var n36 = function (k, f) { var b = host.querySelector(".ct36-" + k); if (b) b.onclick = f; };
            var mo36 = function (url) { if (typeof showModal === "function") { showModal(url, "lg"); var w2 = $("#popupWindowModal").data("kendoWindow"); if (w2) w2.one("deactivate", tai); } else location.href = url; };
            n36("nghi", function () { mo36("/NghiPhep/ShowInsertPopup"); });
            n36("ot", function () { location.href = "/XuLyCongViec/Index"; });
            n36("ls", function () { location.href = "/NghiPhep/Index"; });
            n36("xuat", xuat36);
            if (d.x && d.x.KhoaChiTra) (host.querySelector(".ct-lich") || host.querySelector(".ct-bang36")).insertAdjacentHTML("beforebegin", "<p style='margin:0 0 8px;font-size:13px;color:var(--color-warning-text,#c77700)'><i class='fa fa-lock' aria-hidden='true'></i> Tháng này đã chốt chi trả lương — đơn bổ sung / giải trình vẫn gửi được nhưng chỉ ceo duyệt.</p>");
        }
        /* ---------- 11/12 «Mô tả smartbee» hình 36: thẻ người + 3 thẻ số, bảng chấm công theo ngày, Tổng hợp tháng, hàng nút đăng ký ---------- */
        function ngay36(x) {   // phân loại một ngày: công HC (ngày), OT (giờ), trạng thái chính
            var e = them(x) || {}, nghiTuan = e.HeSo != null ? e.HeSo === 0 : x.T0 >= 5, le = nghiTuan && e.TenNghi && x.T0 < 5;
            var hc = x.GioVao ? (x.GioRa || x.Wfh === 2 ? 1 : 0.5) : (x.Wfh === 2 ? 1 : 0), ot = +e.OtKhai || 0, tt;
            /* 14/12 Đợt 2: trạng thái chính theo 4 màu (loai) — nghi slate · wfh teal · chua amber (hôm nay quá giờ vào ca) · vang rose (ngày đã qua, không chấm, không đơn);
               có chấm: Hợp lệ / Đi muộn / Chưa check-out (ngày đã qua) / Đang làm (hôm nay). Không bao giờ «Vắng không phép» trong ngày. */
            var homNay1 = x.Ngay === (st3.d && st3.d.HomNay || homNay()), loai = null, ctac = x.BoSung === 1 && e.BsLoai === "CONGTAC";
            var choDon = x.BoSung === 0 || x.Nghi === 0 || x.Nghi === 1 || x.Wfh === 0 || x.Wfh === 1;
            if (x.TuongLai) tt = ["xam", "—"];
            else if (le) { tt = ["xam", e.TenNghi || "Nghỉ lễ"]; loai = "nghi"; }
            else if (x.Nghi === 2 && !x.GioVao) { tt = ["xam", "Nghỉ phép"]; loai = "nghi"; }
            else if (e.NghiBu > 0 && !x.GioVao) { tt = ["xam", "Nghỉ bù"]; loai = "nghi"; }
            else if (x.Wfh === 2 || ctac) { tt = ["xanh", ctac ? "Công tác" : "Làm tại nhà"]; loai = "wfh"; }
            else if (nghiTuan && !x.GioVao) tt = ["xam", "Nghỉ cuối tuần"];
            else if (x.GioVao && !x.GioRa) tt = homNay1 ? ["ok", "Đang làm"] : ["cam", "Chưa check-out"];
            else if (x.GioVao) tt = [x.Muon > 0 ? "cam" : "ok", x.Muon > 0 ? "Đi muộn " + x.Muon + "′" : "Hợp lệ"];
            else if (x.BoSung === 1) { tt = ["ok", "Đã bổ sung công"]; }
            else if (choDon) { tt = ["cam", "Chờ duyệt đơn"]; loai = "cho"; }
            else if (homNay1) { var bd = String(st3.d && st3.d.CaBatDau || "08:00").slice(0, 5), now = new Date(), hm = ("0" + now.getHours()).slice(-2) + ":" + ("0" + now.getMinutes()).slice(-2);
                var p = bd.split(":"), m = (+p[0]) * 60 + (+p[1]) + ((st3.d && st3.d.x && +st3.d.x.Grace) || 15), han = ("0" + Math.floor(m / 60)).slice(-2) + ":" + ("0" + m % 60).slice(-2);
                if (hm >= han) { tt = ["cam", "Chưa ghi nhận"]; loai = "chua"; } else tt = ["xam", "Chưa đến giờ vào ca"]; }
            else if (laThieu(x)) { tt = ["do", "Vắng chưa giải trình"]; loai = "vang"; }
            else tt = ["xam", "—"];
            if (!loai && tt[0] === "ok") loai = "ok"; else if (!loai && tt[0] === "cam") loai = "cho";
            var batThuong = !x.TuongLai && (loai === "chua" || loai === "vang" || tt[1] === "Chưa check-out" || (x.GioVao && x.Muon > 0 && !(x.BoSung === 1 && e.BsLoai === "GIAITRINH")));
            return { hc: hc, ot: ot, tt: tt, loai: loai, batThuong: batThuong, le: !!le, tuan: nghiTuan && !le, cuoiTuan: x.T0 >= 5 };
        }
        function ttHtml(k) { return k.loai ? ttHuy(k.loai, k.tt[1]) : "<i class='n " + k.tt[0] + "'>" + esc(k.tt[1]) + "</i>"; }   // 14/12 Đợt 2
        function nutBs(k) { return k.loai === "chua" || k.loai === "vang" ? "<span class='sb-tt-bs' aria-hidden='true'>+ Bổ sung công / Xin phép</span>" : ""; }
        function tong36(d) {
            var t = { cong: 0, chuan: 0, ot: 0, phep: 0, le: 0, tuan: 0 };
            (d.Ngay || []).forEach(function (x) { var k = ngay36(x); t.cong += k.hc; t.ot += k.ot; if (x.Nghi === 2) t.phep++; if (k.le) t.le++; else if (k.tuan) t.tuan++; else t.chuan++; });
            return t;
        }
        function so36(v, d) { return (+v || 0).toLocaleString("vi-VN", { minimumFractionDigits: d == null ? 1 : d, maximumFractionDigits: d == null ? 1 : d }); }
        function veDau36(d) {
            var t = tong36(d), ten = d.HoTen || "", tat = ten.split(/\s+/).filter(Boolean).slice(-2).map(function (w) { return w[0]; }).join("").toUpperCase();
            return "<div class='ct36-dau'><div class='ct36-nguoi'><span class='av' aria-hidden='true'>" + esc(tat || "?") + "</span><div><b>" + esc(ten || "Tôi") + (d.MaNV ? " <small>(" + esc(d.MaNV) + ")</small>" : "") + "</b>" +
                (d.PhongBan ? "<small><i class='fa fa-building' aria-hidden='true'></i> " + esc(d.PhongBan) + "</small>" : "") +
                "<small><i class='fa fa-clock' aria-hidden='true'></i> Ca " + esc(d.CaBatDau || "") + "–" + esc(d.CaKetThuc || "") + "</small></div></div>" +
                "<div class='ct36-the'><i class='fa fa-calendar-alt' aria-hidden='true'></i><div><span>Ngày công</span><b>" + so36(t.cong) + "<small> / " + t.chuan + "</small></b></div></div>" +
                "<div class='ct36-the'><i class='fa fa-briefcase' aria-hidden='true'></i><div><span>Công HC</span><b>" + so36(t.cong * 8) + "<small> giờ</small></b></div></div>" +
                "<div class='ct36-the ot'><i class='fa fa-business-time' aria-hidden='true'></i><div><span>Công OT</span><b>" + so36(t.ot) + "<small> giờ</small></b></div></div></div>";
        }
        function veBang36(d) {
            var ng = d.Ngay || [], t = tong36(d);
            if (!ng.length) return "<div class='ct-bang36'><div class='hn-rong' style='padding:40px;text-align:center'>Không có dữ liệu</div></div>";
            var h = "<div class='ct-bang36'><div class='ct-bang-boc'><table class='ct-bang'><thead><tr><th>Ngày</th><th>Thứ</th><th>Giờ vào</th><th>Giờ ra</th><th>Công HC<br><small>(ngày)</small></th><th>Công OT<br><small>(giờ)</small></th><th>Trạng thái</th></tr></thead><tbody>" +
                ng.map(function (x) {
                    var k = ngay36(x), phu = nhan(x).filter(function (n) { return n[1] !== k.tt[1] && !/^(Muộn|OT |Thiếu công|Tại nhà)$|^(Muộn|OT )/.test(n[1]) && !(k.loai === "nghi" && n[1] === "Nghỉ phép"); }).slice(0, 2);
                    return "<tr data-ngay='" + x.Ngay + "' tabindex='0' class='" + (k.cuoiTuan ? (x.T0 === 6 ? "ct-cnh" : "ct-t7") : "")   /* không dùng lớp «cn» — trùng .cn{position:fixed} của popup Chấm nhanh */ + (x.TuongLai ? " tl" : "") + (st3.chon === x.Ngay ? " chon" : "") + "'><td>" + x.Ngay.slice(8) + "/" + x.Ngay.slice(5, 7) + "</td>" +
                        "<td class='thu'>" + THU[x.T0] + "</td><td>" + (x.GioVao ? "<span class='" + (x.Muon > 0 ? "muon" : "") + "'>" + esc(x.GioVao) + "</span>" : "–") + "</td><td>" + (x.GioRa ? esc(x.GioRa) : "–") + "</td>" +
                        "<td class='s'>" + (k.hc ? so36(k.hc) : "–") + "</td><td class='s ot'>" + (k.ot ? so36(k.ot) : "–") + "</td>" +
                        "<td>" + ttHtml(k) + nutBs(k) + phu.map(function (n) { return " <i class='n " + n[0] + "'>" + esc(n[1]) + "</i>"; }).join("") + "</td></tr>";
                }).join("") + "</tbody></table></div>" +
                "<aside class='ct-th36'><h5><i class='fa fa-chart-bar' aria-hidden='true'></i> Tổng hợp tháng " + esc(st3.thang.slice(5) + "/" + st3.thang.slice(0, 4)) + "</h5><ul>" +
                "<li><i class='fa fa-calendar-alt' aria-hidden='true'></i><span>Tổng ngày công</span><b>" + so36(t.cong) + " ngày</b></li>" +
                "<li><i class='fa fa-briefcase' aria-hidden='true'></i><span>Công HC (đi làm)</span><b>" + so36(t.cong * 8) + " giờ</b></li>" +
                "<li class='ot'><i class='fa fa-business-time' aria-hidden='true'></i><span>Công OT</span><b>" + so36(t.ot) + " giờ</b></li>" +
                "<li><i class='fa fa-umbrella-beach' aria-hidden='true'></i><span>Nghỉ phép</span><b>" + so36(t.phep) + " ngày</b></li>" +
                "<li><i class='fa fa-flag' aria-hidden='true'></i><span>Nghỉ lễ</span><b>" + so36(t.le) + " ngày</b></li>" +
                "<li><i class='fa fa-couch' aria-hidden='true'></i><span>Nghỉ cuối tuần</span><b>" + so36(t.tuan) + " ngày</b></li>" +
                "<li class='tong'><i class='fa fa-calculator' aria-hidden='true'></i><span>Tổng giờ làm việc</span><b>" + so36(t.cong * 8 + t.ot) + " giờ</b></li></ul>" +
                "<p>Bấm một ngày để xem chi tiết, xin bổ sung công, giải trình.</p></aside></div>";
            return h;
        }
        function veNut36() {
            return "<div class='ct36-nut'><button type='button' class='cn-nut chinh ct36-nghi'><i class='fa fa-pen' aria-hidden='true'></i> Đăng ký nghỉ phép</button>" +
                "<button type='button' class='cn-nut ct36-ot' title='Giờ tăng ca khai trong công việc (Xử lý công việc), duyệt theo luồng Quản lý công việc'><i class='fa fa-clock' aria-hidden='true'></i> Đăng ký làm thêm (OT)</button>" +
                "<button type='button' class='cn-nut ct36-ls'><i class='fa fa-history' aria-hidden='true'></i> Lịch sử đăng ký</button>" +
                "<button type='button' class='cn-nut ct36-xuat'><i class='fa fa-file-excel' aria-hidden='true'></i> Xuất bảng chấm công</button></div>";
        }
        function xuat36() {
            var d = st3.d; if (!d || !window.kendo || !kendo.ooxml) { thongBao("Chưa sẵn sàng để xuất.", true); return; }
            var rows = [{ cells: [{ value: "BẢNG CHẤM CÔNG THÁNG " + st3.thang.slice(5) + "/" + st3.thang.slice(0, 4) + " — " + (d.HoTen || ""), bold: true, fontSize: 14 }] },
                        { cells: ["Ngày", "Thứ", "Giờ vào", "Giờ ra", "Công HC (ngày)", "Công OT (giờ)", "Trạng thái"].map(function (v) { return { value: v, bold: true, background: "#e8eef9" }; }) }];
            var t = tong36(d);
            (d.Ngay || []).forEach(function (x) { var k = ngay36(x); rows.push({ cells: [{ value: x.Ngay.slice(8) + "/" + x.Ngay.slice(5, 7) }, { value: THU[x.T0] }, { value: x.GioVao || "" }, { value: x.GioRa || "" }, { value: k.hc }, { value: k.ot }, { value: k.tt[1] === "—" ? "" : k.tt[1] }] }); });
            rows.push({ cells: [{ value: "Tổng", bold: true, colSpan: 4 }, { value: t.cong, bold: true }, { value: t.ot, bold: true }, { value: "" }] });
            var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Cham cong " + st3.thang, columns: [{ width: 70 }, { width: 50 }, { width: 70 }, { width: 70 }, { width: 100 }, { width: 100 }, { width: 160 }], rows: rows }] });
            kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "ChamCongCuaToi_" + st3.thang + ".xlsx" });
        }
        function veNgay() {
            var x = (st3.d.Ngay || []).filter(function (y) { return y.Ngay === st3.chon; })[0]; if (!x) return;
            var ngVN = x.Ngay.slice(8) + "/" + x.Ngay.slice(5, 7) + "/" + x.Ngay.slice(0, 4);
            /* 14/12 Đợt 2: chi tiết ngày mở CỬA SỔ TẠI CHỖ (✕ / Esc / bấm nền) thay khối dưới bảng — Giải trình / Bổ sung công / Xin nghỉ / Làm tại nhà ngay trong cửa sổ */
            if (st3.kn) { var kc = st3.kn; st3.kn = null; kc.dong(); }
            var kn = khungNoi(THU[x.T0] + ", " + ngVN, "fa-calendar-day", null), dongKn = kn.dong;
            kn.dong = function () { if (st3.kn === kn) { st3.kn = null; st3.chon = null; } dongKn(); var r = host.querySelector(".ct-bang tr.chon"); if (r) r.classList.remove("chon"); };
            kn.nen.querySelector(".tat").onclick = kn.dong; st3.kn = kn;
            var o = kn.than; o.style.padding = "12px 14px";
            var choDon = x.BoSung === 0, e = them(x) || {}, sc = e.SuaCuoi, k0 = ngay36(x);
            o.innerHTML = "<div class='cnct'><div class='ct-ngay' style='margin-top:0;border:0;padding:0'><h4>" + ttHtml(k0) + "</h4>" +
                "<div>" + (x.GioVao ? "Vào <b>" + esc(x.GioVao) + "</b> · ra <b>" + esc(x.GioRa || "chưa có") + "</b>" + (x.Nguon === "DUAN" ? " (chấm ở dự án)" : "") : "Chưa có giờ chấm.") + (e.HeSo === 0 ? " <span style='color:var(--font-color,#7a869c)'>· " + esc(e.TenNghi || "Ngày nghỉ") + "</span>" : e.HeSo > 0 && e.HeSo < 1 ? " <span style='color:var(--font-color,#7a869c)'>· nửa ngày công</span>" : "") +
                (e.CoAnh && e.CcId ? " <button type='button' class='cn-nut ct-anh' style='min-height:36px;margin-left:6px'><i class='fa fa-image' aria-hidden='true'></i> Ảnh lúc chấm</button>" : "") + "</div>" +
                (sc ? "<div style='margin-top:6px;font-size:13px'><i class='fa fa-history' aria-hidden='true'></i> Giờ đã được " + esc(sc.NguoiSua || "") + " sửa " + esc((sc.NgaySua || "").slice(8, 10) + "/" + (sc.NgaySua || "").slice(5, 7) + " " + (sc.NgaySua || "").slice(11)) +
                    ": " + esc((sc.VaoCu || "?") + "–" + (sc.RaCu || "?")) + " → <b>" + esc((sc.VaoMoi || "?") + "–" + (sc.RaMoi || "?")) + "</b>" + (sc.LyDo ? " — " + esc(sc.LyDo) : "") + (e.SoSua > 1 ? " (" + e.SoSua + " lần)" : "") + "</div>" : "") +
                (e.TruMa && truCu(x, e) ? "<div style='margin-top:6px;font-size:13px;color:var(--font-color,#7a869c)'><i class='fa fa-info-circle' aria-hidden='true'></i> Bảng công tháng chưa cập nhật giờ chấm mới của ngày này — trừ điểm «thiếu chấm công» sẽ được tính lại khi tổng hợp bảng công.</div>" :
                 e.TruMa ? "<div style='margin-top:6px;font-size:13px;color:" + (e.TruTinh ? "var(--danger-color,#c0392b)" : "var(--font-color,#7a869c)") + "'><i class='fa fa-minus-circle' aria-hidden='true'></i> " + (e.TruMa === "TR" ? "Thiếu giờ ra" : "Không chấm công") +
                    (e.TruTinh ? " — bị trừ điểm tháng (thiếu chấm công tại công ty)." : " — chưa trừ điểm, chờ trưởng phòng xác nhận.") + " Có đi làm thì gửi bổ sung công để được bỏ trừ.</div>" : "") +
                (e.CaGan ? "<div style='margin-top:6px;font-size:13px'><i class='fa fa-clock' aria-hidden='true'></i> " + (e.CaNguon === "DOI" ? "Ca đã đổi (được duyệt)" : "Ca được gán") + ": <b>" + esc(e.CaGan) + "</b> " + esc((e.CaBd || "") + "–" + (e.CaKt || "")) + " — đi muộn / về sớm tính theo ca này.</div>" : "") +
                (e.DoiCaCho ? "<div style='margin-top:6px;font-size:13px;color:var(--color-warning-text,#c77700)'><i class='fa fa-exchange-alt' aria-hidden='true'></i> Có đề nghị đổi ca ngày này đang " + (e.DoiCaCho === "CHO_DT" ? "chờ đồng nghiệp đồng ý" : "chờ người quản lý duyệt") + ".</div>" : "") +   // 10/12 Đợt 8
                (e.GioSai ? "<div style='margin-top:6px;font-size:13px;color:var(--color-danger-text,#c0392b)'><i class='fa fa-exclamation-triangle' aria-hidden='true'></i> Giờ chấm sai (giờ ra trước giờ vào / sang ngày khác) — gửi đơn bổ sung «Quên chấm ra» với giờ đúng, hoặc nhờ người quản lý «Sửa giờ».</div>" : "") +   // 10/12 Đợt 9
                (e.HeSo === 0 && x.GioVao ? "<div style='margin-top:6px;font-size:13px'><i class='fa fa-bed' aria-hidden='true'></i> " + (e.NghiBu > 0 ? "Đã chọn <b>nghỉ bù " + (+e.NghiBu) + " giờ</b> cho ngày này — không khai tăng ca ngày này nữa." : "Làm ngày nghỉ: chọn một — khai tăng ca trong công việc, <i>hoặc</i> chọn nghỉ bù.") + "</div>" : "") +
                (e.OtKhai > 0 && (e.OtDuyet > 0 || e.OtChoCon > 0 || e.OtChoHt > 0) ? "<div style='margin-top:6px;font-size:13px'><i class='fa fa-check-double' aria-hidden='true'></i> Duyệt tăng ca (theo Quản lý công việc): " +
                    [e.OtDuyet > 0 ? "<b style='color:var(--color-success-text,#1f9d55)'>" + (+e.OtDuyet) + " giờ đã duyệt</b>" : "", e.OtChoCon > 0 ? "<b style='color:var(--color-warning-text,#c77700)'>" + (+e.OtChoCon) + " giờ chờ duyệt việc con</b>" : "", e.OtChoHt > 0 ? "<b style='color:var(--color-warning-text,#c77700)'>" + (+e.OtChoHt) + " giờ chờ duyệt hoàn thành công việc</b>" : ""].filter(Boolean).join(" · ") +
                    " — Sổ lương chỉ tính giờ OT của công việc đã duyệt hoàn thành.</div>" : "") +   // 10/12 Đợt 8   // 10/12 Đợt 7
                (e.OtKhai > 0 ? "<div style='margin-top:6px;font-size:13px" + (e.OtLech ? ";color:var(--color-warning-text,#c77700)" : "") + "'><i class='fa fa-business-time' aria-hidden='true'></i> Tăng ca đã khai trong công việc: <b>" + (+e.OtKhai) + " giờ</b>" +
                    (e.OtLech === "KHONGCHAM" ? " — ngày này không có chấm công nào; chấm bổ sung (đơn bổ sung công) để khớp giờ tăng ca." : e.OtLech === "VUOT" ? " — nhiều hơn giờ có mặt ngoài ca theo chấm công (" + (+e.OtCoMat || 0) + " giờ); kiểm tra lại giờ ra hoặc giờ khai." : e.OtCoMat != null ? " · có mặt ngoài ca " + (+e.OtCoMat) + " giờ." : ".") + "</div>" : "") +
                "<div style='margin-top:4px'>" + nhan(x).filter(function (n) { return n[1] !== "Thiếu công"; }).map(function (n) { return "<i class='n " + n[0] + "' style='font-style:normal;display:inline-block;padding:0 6px;border-radius:8px;border:1px solid currentColor;font-size:11.5px;margin-right:4px'>" + esc(n[1]) + "</i>"; }).join("") + "</div>" +
                (x.BoSung != null ? "<div style='margin-top:6px;font-size:13px'>" + (e.BsLoai === "GIAITRINH" ? "Giải trình" : "Đơn bổ sung") + ": " + (x.BsVao ? "vào " + esc(x.BsVao) : "") + (x.BsRa ? " · ra " + esc(x.BsRa) : "") + " — " + esc(x.BsLyDo || "") + (e.BsAnh && !choDon ? " <button type='button' class='cn-nut ct-anh-cu' style='min-height:32px;margin-left:4px'><i class='fa fa-images' aria-hidden='true'></i> " + e.BsAnh + " ảnh</button>" : "") + (x.BsGhiChu ? "<br><span style='color:var(--color-danger-text,#c0392b)'>Ghi chú duyệt: " + esc(x.BsGhiChu) + "</span>" : "") + "</div>" : "") +
                "<div class='ct-form'><label>Loại<select class='ct-loai'><option value='QUENRA'>Quên chấm ra</option><option value='QUENVAO'>Quên chấm vào</option><option value='CONGTAC'>Đi công tác / gặp khách</option><option value='GIAITRINH'>Giải trình đi muộn / về sớm (không đổi giờ)</option><option value='KHAC'>Khác</option></select></label>" +
                "<span></span><label>Giờ vào<input type='time' class='ct-vao' value='" + esc(x.BsVao || x.GioVao || "") + "'></label><label>Giờ ra<input type='time' class='ct-ra' value='" + esc(x.BsRa || x.GioRa || "") + "'></label>" +
                "<label class='rong'>Lý do<textarea class='ct-lydo' rows='2' placeholder='Ví dụ: họp ở khách hàng, quên chấm ra'>" + esc(choDon ? x.BsLyDo || "" : "") + "</textarea></label>" +
                "<div class='rong ct-anhdon'><span>Ảnh minh chứng <small>(không bắt buộc · tối đa 5 ảnh: giấy mời, biên bản, ảnh tại nơi làm việc…)</small></span>" +
                    "<div class='ct-anh-ds'>" + (choDon && e.BsAnh ? "<button type='button' class='cn-nut ct-anh-cu'><i class='fa fa-images' aria-hidden='true'></i> " + e.BsAnh + " ảnh đã gửi</button>" : "") +
                    "<label class='cn-nut ct-anh-chon'><i class='fa fa-camera' aria-hidden='true'></i> Chụp / chọn ảnh<input type='file' accept='image/*' multiple hidden></label></div></div></div>" +
                "<div class='ct-nut'><button type='button' class='cn-nut chinh ct-gui'><i class='fa fa-paper-plane'></i> " + (choDon ? "Sửa đơn bổ sung" : "Gửi đơn bổ sung công") + "</button>" +
                (choDon ? "<button type='button' class='cn-nut do ct-huy'><i class='fa fa-times'></i> Huỷ đơn</button>" : "") +
                "<button type='button' class='cn-nut ct-nghi'><i class='fa fa-umbrella-beach'></i> Xin nghỉ phép</button><button type='button' class='cn-nut ct-wfh'><i class='fa fa-house-user'></i> Làm tại nhà</button>" +
                (x.Ngay >= homNay().slice(0, 8) + "01" ? "<button type='button' class='cn-nut ct-doica'><i class='fa fa-exchange-alt' aria-hidden='true'></i> Đổi ca</button>" : "") +   // 10/12 Đợt 8
                (x.GioVao ? "<button type='button' class='cn-nut ct-luot'><i class='fa fa-fingerprint' aria-hidden='true'></i> Lượt chấm</button>" : "") +   // 10/12 Đợt 9
                (e.HeSo === 0 && x.GioVao ? "<button type='button' class='cn-nut ct-nb'><i class='fa fa-bed' aria-hidden='true'></i> " + (e.NghiBu > 0 ? "Nghỉ bù" : "Chọn nghỉ bù") + "</button>" : "") +
                "<button type='button' class='cn-nut ct-dong'><i class='fa fa-times'></i> Đóng</button></div></div></div>";
            var selL = o.querySelector(".ct-loai"), gio = function () {
                var g = selL.value === "GIAITRINH"; o.querySelectorAll(".ct-vao,.ct-ra").forEach(function (i) { i.closest("label").style.display = g ? "none" : ""; });
                o.querySelector(".ct-gui").innerHTML = "<i class='fa fa-paper-plane' aria-hidden='true'></i> " + (choDon ? "Sửa " : "Gửi ") + (g ? "giải trình" : choDon ? "đơn bổ sung" : "đơn bổ sung công");
            };
            selL.value = choDon && e.BsLoai ? e.BsLoai : !x.GioVao ? "QUENVAO" : !x.GioRa ? "QUENRA" : x.Muon > 0 ? "GIAITRINH" : "QUENRA";   // 10/12 Đợt 5: mặc định theo tình trạng ngày
            selL.onchange = gio; gio();
            var bAnh = o.querySelector(".ct-anh"); if (bAnh) bAnh.onclick = function () { xemAnhCham(e.CcId, "VAO", bAnh); };
            o.querySelectorAll(".ct-anh-cu").forEach(function (b) { b.onclick = function () { xemAnhDon(x.BoSungId, b); }; });
            var anhMoi = [], dsA = o.querySelector(".ct-anh-ds"), fA = o.querySelector(".ct-anh-chon input");   // 10/12 Đợt 6: ảnh chọn mới, gửi sau khi lưu đơn
            var veA = function () {
                dsA.querySelectorAll(".ct-anh-moi").forEach(function (n) { n.remove(); });
                anhMoi.forEach(function (a, i) {
                    var n = document.createElement("span"); n.className = "ct-anh-moi";
                    n.innerHTML = "<img alt='' src='" + a.Anh + "'><button type='button' aria-label='Bỏ ảnh' title='Bỏ ảnh'>✕</button>";
                    n.querySelector("img").onclick = function () { if (window.sbXemTepDs) window.sbXemTepDs(anhMoi.map(function (y) { return { Url: y.Anh, Ten: y.Ten, MoRong: ".jpg" }; }), i); };
                    n.querySelector("button").onclick = function () { anhMoi.splice(i, 1); veA(); };
                    dsA.insertBefore(n, o.querySelector(".ct-anh-chon"));
                });
            };
            fA.onchange = function () {
                var tep = Array.prototype.slice.call(fA.files || []); fA.value = "";
                var con = 5 - (choDon ? e.BsAnh || 0 : 0) - anhMoi.length; if (tep.length > con) { thongBao("Mỗi đơn tối đa 5 ảnh" + (con > 0 ? " — chỉ lấy " + con + " ảnh đầu." : "."), true); tep = tep.slice(0, Math.max(0, con)); }
                tep.reduce(function (p, f) { return p.then(function () { return nenAnhDon(f).then(function (a) { anhMoi.push(a); veA(); }, function (m) { thongBao(m, true); }); }); }, Promise.resolve());
            };
            o.querySelector(".ct-dong").onclick = kn.dong;
            o.querySelector(".ct-gui").onclick = function () {
                var b = this; b.disabled = true;
                api("ct-bosung", { Ngay: x.Ngay, Loai: o.querySelector(".ct-loai").value, GioVao: o.querySelector(".ct-vao").value, GioRa: o.querySelector(".ct-ra").value, LyDo: o.querySelector(".ct-lydo").value })
                    .then(function (r) {
                        var bao = "Đã gửi " + (selL.value === "GIAITRINH" ? "giải trình" : "đơn bổ sung công") + (r.GuiToi ? " tới " + r.GuiToi : "") + "." + (r.KhoaChiTra ? " Tháng đã chốt chi trả — chỉ ceo duyệt." : "");
                        if (!anhMoi.length || !r.Id) { thongBao(bao); return tai(); }
                        b.innerHTML = "<i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang gửi ảnh…";
                        var loi = 0, ok = 0;
                        anhMoi.reduce(function (p, a) { return p.then(function () { return api("ctytd-bs-anh-them", { BoSungId: r.Id, Ten: a.Ten, Anh: a.Anh }).then(function () { ok++; }, function (m) { loi++; if (loi === 1) thongBao(m, true); }); }); }, Promise.resolve())
                            .then(function () { thongBao(bao + " Kèm " + ok + " ảnh" + (loi ? " (" + loi + " ảnh lỗi)" : "") + ".", !!loi); tai(); });
                    }, function (m) { b.disabled = false; thongBao(m, true); });
            };
            var h = o.querySelector(".ct-huy"); if (h) h.onclick = function () { api("ct-bosung-huy", { Id: x.BoSungId }).then(function () { thongBao("Đã huỷ đơn."); tai(); }, function (m) { thongBao(m, true); }); };
            var mo2 = function (url) { kn.dong(); if (typeof showModal === "function") { showModal(url, "lg"); var w = $("#popupWindowModal").data("kendoWindow"); if (w) w.one("deactivate", tai); } else location.href = url; };
            o.querySelector(".ct-nghi").onclick = function () { mo2("/NghiPhep/ShowInsertPopup"); };
            o.querySelector(".ct-wfh").onclick = function () { mo2("/LamViecTaiNha/ShowInsertPopup"); };
            var bDc = o.querySelector(".ct-doica"); if (bDc) bDc.onclick = function () { kn.dong(); moDoiCa({ ngay: x.Ngay }, tai); };   // 10/12 Đợt 8
            var bLt = o.querySelector(".ct-luot"); if (bLt) bLt.onclick = function () { moLuot(null, x.Ngay); };   // 10/12 Đợt 9
            var bNb2 = o.querySelector(".ct-nb"); if (bNb2) bNb2.onclick = function () { kn.dong(); moNghiBu({}, tai); };
            st3.cuon = 0; var oDau = o.querySelector(".ct-lydo"); if (oDau && (k0.loai === "vang" || k0.loai === "chua")) setTimeout(function () { try { oDau.focus(); } catch (z) { } }, 60);
        }
        /* 10/12 Đợt 7: NHÂN VIÊN XÁC NHẬN BẢNG CÔNG — tháng đang xem đã hết → tháng đó; đang xem tháng hiện tại → tháng trước (chỉ hiện khi còn việc cần làm) */
        var XN_TT = { CHUAKY: ["", "Tháng chưa kết thúc — xác nhận từ ngày 1 tháng sau."], CHO: ["cam", "Chờ bạn xác nhận"], TUDONG: ["", "Quá hạn không phản hồi — coi như đồng ý"],
                      DONGY: ["ok", "Bạn đã đồng ý"], DOI: ["cam", "Bảng công đã thay đổi sau khi bạn đồng ý — xem lại và xác nhận lại"], KHIEUNAI: ["do", "Đã gửi khiếu nại — chờ người quản lý xử lý"],
                      DAXULY: ["cam", "Khiếu nại đã được trả lời — xem lại và xác nhận"] };
        function veXn() {
            var o = host.querySelector(".ct-xn-o"); if (!o) return;
            var thHt = homNay().slice(0, 7), th = st3.thang < thHt ? st3.thang : (function () { var d = new Date(+thHt.slice(0, 4), +thHt.slice(5, 7) - 2, 1); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); })();
            var ve2 = function (r) {
                if (!host.isConnected || !host.querySelector(".ct-xn-o")) return;
                o = host.querySelector(".ct-xn-o");
                if (!r || r.NgayCong == null || (st3.thang >= thHt && !/^(CHO|DOI|DAXULY)$/.test(r.NvXn))) { o.innerHTML = ""; return; }
                var t = XN_TT[r.NvXn] || ["", r.NvXn], han = r.HanXacNhan ? r.HanXacNhan.slice(8) + "/" + r.HanXacNhan.slice(5, 7) : "";
                var so = (+r.NgayCong) + "/" + (+r.CongChuan) + " công" + (r.Vang ? " · vắng " + r.Vang : "") + (r.SoMuon ? " · muộn " + r.SoMuon + " lần" : "") + (r.ThieuRa ? " · thiếu giờ ra " + r.ThieuRa : "") +
                         (r.NghiPhep ? " · nghỉ phép " + (+r.NghiPhep) : "") + (r.OtKhai > 0 ? " · tăng ca khai " + (+r.OtKhai) + "h" + (r.OtLech ? " (" + r.OtLech + " ngày lệch chấm công)" : "") : "");
                o.innerHTML = "<div class='ct-xn " + t[0] + "'><div class='nd'><b><i class='fa fa-file-signature' aria-hidden='true'></i> Bảng công tháng " + esc(th.slice(5) + "/" + th.slice(0, 4)) + ": " + esc(so) + "</b>" +
                    "<small>" + esc(t[1]) + (r.NvXn === "CHO" && han ? " · hạn " + han + " (quá hạn = đồng ý)" : "") + (r.TrangThai === 3 ? " · bảng công đã chốt" : r.KhoaHan ? " · đã khoá sau hạn xác nhận (chỉ nhân sự sửa)" : "") +
                    (r.NvXn === "KHIEUNAI" && r.NvNoiDung ? " · nội dung: " + esc(r.NvNoiDung) : "") + "</small>" +
                    // 14/12 Workforce Đợt G: xác nhận «công & điểm KPI» — điểm tháng hiện tại + số đã chụp lúc mình xác nhận / khiếu nại
                    (r.DiemKpi != null || r.DiemKpiLuc != null ? "<small><i class='fa fa-medal' aria-hidden='true'></i> Điểm KPI tháng: <b>" + (r.DiemKpi != null ? esc(+r.DiemKpi) + (r.XepLoaiKpi ? " (" + esc(r.XepLoaiKpi) + ")" : "") : "—") + "</b>" +
                        (r.DiemKpiLuc != null ? " · lúc bạn xác nhận: " + esc(+r.DiemKpiLuc) + (r.XepLoaiLuc ? " (" + esc(r.XepLoaiLuc) + ")" : "") + (r.DiemKpi != null && +r.DiemKpi !== +r.DiemKpiLuc ? " — đã thay đổi" : "") : r.CoXacNhan ? " · xác nhận bảng công là xác nhận cả điểm này" : "") + "</small>" : "") + "</div>" +
                    (r.CoXacNhan && r.NvXn !== "DONGY" ? "<div class='nut'>" + (th !== st3.thang ? "<button type='button' class='cn-nut xn-xem'><i class='fa fa-calendar-alt' aria-hidden='true'></i> Xem tháng " + esc(th.slice(5)) + "</button>" : "") +
                        "<button type='button' class='cn-nut chinh xn-dy'><i class='fa fa-check' aria-hidden='true'></i> Đồng ý</button>" +
                        (r.NvXn !== "KHIEUNAI" ? "<button type='button' class='cn-nut xn-kn'><i class='fa fa-comment-exclamation' aria-hidden='true'></i> Khiếu nại</button>" : "") + "</div>" :
                     r.CoXacNhan ? "<div class='nut'><button type='button' class='cn-nut xn-kn'><i class='fa fa-comment-exclamation' aria-hidden='true'></i> Khiếu nại</button></div>" : "") +
                    (r.NvTraLoi ? "<div class='tl'><i class='fa fa-reply' aria-hidden='true'></i> " + esc(r.NvNguoiXuLy || "") + " trả lời: " + esc(r.NvTraLoi) + "</div>" : "") + "<div class='kn-o' style='display:contents'></div></div>";
                var gui = function (dy, nd, ngay, b) {
                    if (b) b.disabled = true;
                    api("ctytd-bc-xacnhan", { Thang: th, DongY: dy, NoiDung: nd || "", Ngay: ngay || [] }).then(function (x) {
                        thongBao(dy ? "Đã xác nhận đồng ý bảng công." : "Đã gửi khiếu nại tới người quản lý."); ve2(x);
                    }, function (m) { if (b) b.disabled = false; thongBao(m, true); });
                };
                var bx = o.querySelector(".xn-xem"); if (bx) bx.onclick = function () { st3.thang = th; st3.chon = null; tai(); };
                var bd = o.querySelector(".xn-dy"); if (bd) bd.onclick = function () { gui(true, "", [], bd); };
                var bk = o.querySelector(".xn-kn"); if (bk) bk.onclick = function () {
                    var k = o.querySelector(".kn-o"); if (k.innerHTML) { k.innerHTML = ""; return; }
                    k.innerHTML = "<div class='kn'><input type='text' class='kn-ngay' inputmode='numeric' placeholder='Ngày sai (ví dụ: 3, 4, 17) — không bắt buộc' aria-label='Ngày sai'>" +
                        "<textarea rows='2' class='kn-nd' placeholder='Sai gì? Ví dụ: ngày 3 tôi đi công tác Cà Mau, bảng công ghi vắng' aria-label='Nội dung khiếu nại'></textarea>" +
                        "<div class='nut'><button type='button' class='cn-nut chinh kn-gui'><i class='fa fa-paper-plane' aria-hidden='true'></i> Gửi khiếu nại</button><button type='button' class='cn-nut kn-huy'><i class='fa fa-times' aria-hidden='true'></i> Huỷ</button></div></div>";
                    k.querySelector(".kn-nd").focus();
                    k.querySelector(".kn-huy").onclick = function () { k.innerHTML = ""; };
                    k.querySelector(".kn-gui").onclick = function () {
                        var ngay = (k.querySelector(".kn-ngay").value.match(/\d+/g) || []).map(Number).filter(function (n) { return n >= 1 && n <= 31; });
                        gui(false, k.querySelector(".kn-nd").value, ngay, this);
                    };
                };
                if (st3.cuonXn) { st3.cuonXn = 0; o.scrollIntoView({ behavior: "smooth", block: "center" }); }
            };
            api("ctytd-bc-toi", { Thang: th }).then(ve2, function () { o.innerHTML = ""; });   // lỗi / chưa có SP → ẩn khối
        }
        function tai() {
            if (!st3.d) host.innerHTML = "<div class='cnct'><div class='hn-rong' style='padding:40px;text-align:center'>Đang tải…</div></div>";
            var t = st3.thang;
            $.when(api("ct-thang", { Thang: t }), api("ctytd-cuatoi", { Thang: t }).then(null, function () { return $.Deferred().resolve(null).promise(); }))   // Đợt 5: phần bổ sung lỗi / chưa có → vẫn hiện lịch cũ
            .then(function (d, x) {
                if (!host.isConnected || t !== st3.thang) return;
                st3.x = {}; (x && x.Ngay || []).forEach(function (n) { st3.x[n.Ngay] = n; }); d.x = x; st3.d = d; ve();
            }, function (m) { host.innerHTML = "<div class='cnct'><p style='padding:24px;text-align:center'>" + esc(m) + "</p></div>"; });
        }
        tai();
    }

    /* ---------- 05/12: BẢNG CÔNG THÁNG (đợt 3) — ma trận người × ngày, chốt 3 cấp, sửa ngày có lý do, xuất Excel ----------
       Lệnh bc-thang / bc-sua / bc-chot / bc-mokhoa. Mã: X đủ công · TR thiếu giờ ra · NP nghỉ phép · KL không lương · WFH tại nhà · CT công tác · V vắng. */
    var BC_MA = { X: ["ok", "Đủ công"], TR: ["cam", "Thiếu giờ ra"], NP: ["xam", "Nghỉ phép"], KL: ["xam", "Nghỉ không lương"], WFH: ["xanh", "Làm tại nhà"], CT: ["xanh", "Công tác"], DA: ["xanh", "Chấm công ở dự án"], L: ["xam", "Nghỉ lễ"], V: ["do", "Vắng"] };   // 10/12 Đợt 6: + DA, L (sp_HR_CongThang_TongHop)
    var BC_TT = ["Tạm tính", "TP đã duyệt", "KT đã duyệt", "Đã chốt"];
    function cssBc() {
        if (!document.getElementById("sbCnBcCss")) {
            var c = document.createElement("style"); c.id = "sbCnBcCss";
            c.textContent =
                ".cnbc{font-size:13px;line-height:1.3}.cnbc .bc-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px;margin-bottom:10px}.cnbc .bc-dau b{font-size:15px;margin-right:auto}" +
                ".cnbc .bc-dau input[type=month]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px}" +
                ".cnbc .bc-han{display:flex;gap:8px;align-items:flex-start;padding:8px 12px;margin-bottom:10px;border:1px solid var(--border-color-grid,#ecf0f5);border-radius:10px;font-size:13px;line-height:1.5;color:var(--text-color,#4c5768)}.cnbc .bc-han i{color:var(--primary-color,#3166b3);margin-top:3px}" +
                ".cnbc .bc-han.cam{border-color:color-mix(in srgb,var(--color-warning,#d97706) 40%,transparent);background:var(--color-warning-bg,#fff8ec)}.cnbc .bc-han.cam i{color:var(--color-warning-text, #d9822b)}.cnbc .bc-han.do{border-color:color-mix(in srgb,var(--color-danger,#dc2626) 35%,transparent);background:var(--color-danger-bg,#fff3f3)}.cnbc .bc-han.do i{color:var(--color-danger-text, #d64545)}" +
                ".cnbc .bc-tong{display:grid;grid-template-columns:repeat(auto-fill,minmax(118px,1fr));gap:8px;margin-bottom:10px}.cnbc .bc-tong div{padding:7px 11px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff)}" +
                ".cnbc .bc-tong b{display:block;font-size:18px}.cnbc .bc-tong span{font-size:11.5px;color:var(--font-color,#7a869c)}.cnbc .bc-tong .do b{color:var(--color-danger-text,#c0392b)}.cnbc .bc-tong .cam b{color:var(--color-warning-text,#c77700)}" +
                ".cnbc .bc-khung{overflow:auto;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;background:var(--color-white,#fff);min-height:413px;max-height:calc(100vh - 260px);isolation:isolate}" +
                ".cnbc table{border-collapse:separate;border-spacing:0;width:max-content;min-width:100%}.cnbc th,.cnbc td{border-bottom:1px solid var(--border-color,#eef1f4);border-right:1px solid var(--border-color,#eef1f4);padding:0;text-align:center;white-space:nowrap}" +
                ".cnbc thead th{position:sticky;top:0;z-index:2;background:var(--bg-color,#f5f7fa);font-weight:600;font-size:11.5px;padding:5px 3px}.cnbc thead th.bc-cn{color:var(--color-danger-text,#c0392b)}" +
                ".cnbc .ten{position:sticky;left:0;z-index:1;background:var(--color-white,#fff);text-align:left;padding:5px 8px;min-width:200px;max-width:240px}.cnbc thead .ten{z-index:3;background:var(--bg-color,#f5f7fa)}" +
                ".cnbc .ten label{display:flex;gap:6px;align-items:center;margin:0;font-weight:600;cursor:pointer}.cnbc .ten small{display:block;font-weight:400;color:var(--font-color,#7a869c);font-size:11px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
                ".cnbc .o{width:36px;min-width:36px;height:34px;padding:2px 1px;font-size:10.5px;font-weight:700;cursor:pointer;position:relative}.cnbc .o.k{cursor:default}.cnbc .o small.bc-gio{display:block;font-size:9.5px;line-height:1.15;font-weight:400;color:var(--font-color,#7a869c);white-space:nowrap;margin-top:1px}.cnbc .o small.bc-gio i.md{font-style:italic;opacity:.6}.cnbc .o.cnn{background:var(--bg-color,#f7f8fa)}" +
                ".cnbc .o.ok{color:var(--color-success-text,#1f9d55)}.cnbc .o.cam{color:var(--color-warning-text,#c77700);background:color-mix(in srgb,var(--warning-color,#c77700) 9%,#fff)}.cnbc .o.do{color:var(--color-danger-text,#c0392b);background:color-mix(in srgb,var(--danger-color,#c0392b) 8%,#fff)}" +
                ".cnbc .o.xam{color:var(--font-color,#7a869c)}.cnbc .o.xanh{color:var(--primary-color,#3166b3)}.cnbc .o.s::after{content:'';position:absolute;top:3px;right:3px;width:5px;height:5px;border-radius:50%;background:var(--primary-color,#3166b3)}" +
                ".cnbc .o.mu{box-shadow:inset 0 -3px 0 var(--warning-color,#c77700)}.cnbc .o.tru{box-shadow:inset 0 0 0 2px var(--danger-color,#c0392b)}.cnbc .o.chotru{box-shadow:inset 0 0 0 2px var(--border-color,#c9d1dc)}.cnbc .o.mu.tru{box-shadow:inset 0 0 0 2px var(--danger-color,#c0392b),inset 0 -4px 0 var(--warning-color,#c77700)}.cnbc .o:not(.k):hover{outline:2px solid var(--primary-color,#3166b3);outline-offset:-2px}" +
                ".cnbc .so{padding:5px 7px;font-variant-numeric:tabular-nums;min-width:44px}.cnbc .so.do{color:var(--color-danger-text,#c0392b);font-weight:700}.cnbc .so.cam{color:var(--color-warning-text,#c77700);font-weight:700}" +
                ".cnbc .tt{padding:5px 8px;font-size:11.5px}.cnbc .tt.t3{color:var(--color-success-text,#1f9d55);font-weight:700}.cnbc .tt.lech{color:var(--color-danger-text,#c0392b)}" +
                ".cnbc .nhom td{background:var(--bg-color,#f5f7fa);text-align:left;font-weight:700;padding:5px 8px}" +
                ".cnbc .bc-chu{display:flex;flex-wrap:wrap;gap:6px 12px;margin:8px 0;font-size:12px;color:var(--font-color,#7a869c)}.cnbc .bc-chu i{font-style:normal;font-weight:700}" +
                ".cnbc .bc-sua{position:fixed;z-index:1080;width:min(340px,calc(100vw - 26px));background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;box-shadow:0 12px 30px rgba(20,40,80,.18);padding:12px}" +
                ".cnbc .bc-sua select,.cnbc .bc-sua textarea{width:100%;min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px 10px;margin-top:6px;font:inherit}.cnbc .bc-sua .hang2{display:flex;gap:8px;margin-top:8px}.cnbc .bc-sua .hang2 .cn-nut{flex:1}" +
                "@media (max-width:767.98px){.cnbc .bc-dau b{flex:1 1 100%}.cnbc .bc-dau input[type=month]{flex:1 1 100%}.cnbc .bc-dau .cn-nut{flex:1 1 0;min-width:max-content}" +
                ".cnbc .bc-tong{grid-template-columns:repeat(3,1fr);gap:6px}.cnbc .bc-tong div{padding:6px 8px}.cnbc .bc-tong b{font-size:16px}.cnbc .ten{min-width:128px;max-width:140px}.cnbc .bc-khung{max-height:calc(100vh - 150px)}}" +
                ".cnbc .bc-che{display:inline-flex;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;overflow:hidden}.cnbc .bc-che button{min-height:41px;min-width:max-content;display:inline-flex;align-items:center;gap:6px;padding:0 14px;border:0;background:var(--color-white,#fff);color:inherit;font-weight:600;cursor:pointer}" +
                ".cnbc .bc-che button.on{background:var(--primary-color-soft,#e8eefb);color:var(--primary-color,#3166b3)}.cnbc .bc-che button+button{border-left:1px solid var(--border-color,#e2e7ee)}" +
                ".cnbc a.cn-nut{text-decoration:none;display:inline-flex;align-items:center;justify-content:center;gap:6px}" +
                ".cnbc .cp-bao{padding:9px 12px;border-radius:10px;margin-bottom:10px;background:var(--primary-color-soft,#eef3fb);font-size:12.5px}.cnbc .cp-bao.cam{background:color-mix(in srgb,var(--warning-color,#c77700) 10%,#fff)}" +
                ".cnbc .cp-hai{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:10px;margin-bottom:10px}.cnbc .cp-hai .bc-khung,.cnbc .cp-don{min-height:0}" +
                ".cnbc .cp-bang td,.cnbc .cp-bang th{padding:6px 9px;text-align:right}.cnbc .cp-bang td:first-child,.cnbc .cp-bang th:first-child{text-align:left;white-space:normal;min-width:180px}" +
                ".cnbc .cp-bang .cb{color:var(--color-warning-text,#c77700);font-size:11.5px;white-space:normal;text-align:left;min-width:220px}.cnbc .cp-bang tfoot td{font-weight:700;background:var(--bg-color,#f5f7fa);position:sticky;bottom:0}" +
                ".cnbc .cp-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin:4px 0 8px}.cnbc .cp-loc label{display:flex;gap:6px;align-items:center;margin:0;min-height:41px}.cnbc .cp-loc input[type=search]{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;flex:1 1 200px}" +
                "@media (max-width:767.98px){.cnbc .cp-hai{grid-template-columns:1fr}}" +
                ".cnbc .o.otl{box-shadow:inset 0 3px 0 var(--warning-color,#c77700)}.cnbc .otk{display:block;font-size:10.5px;color:var(--font-color,#7a869c);font-weight:400}.cnbc .otk.lech{color:var(--color-warning-text,#c77700);font-weight:700}" +   // 10/12 Đợt 7
                ".cnbc .nvxn{display:block;font-size:10.5px;font-weight:600;margin-top:2px;color:var(--font-color,#7a869c)}.cnbc .nvxn.ok{color:var(--color-success-text,#1f9d55)}.cnbc .nvxn.cam{color:var(--color-warning-text,#c77700)}" +
                ".cnbc button.nvxn{border:1px solid currentColor;border-radius:8px;background:transparent;padding:2px 6px;min-height:28px;cursor:pointer;margin:2px auto 0}.cnbc .nvxn.do{color:var(--color-danger-text,#c0392b)}" +
                ".cnbc details{margin-top:10px}.cnbc details summary{cursor:pointer;font-weight:600;color:var(--primary-color,#3166b3)}.cnbc details li{font-size:12px}";
            document.head.appendChild(c);
        }
    }
    /* 10/12 Đợt 7: CA LÀM VIỆC THEO NGƯỜI — danh mục ca CHUNG với chấm công sản lượng dự án (DM_CALAMVIEC). Gán nhiều người một lần từ ngày;
       đi muộn / về sớm / thiếu giờ ra / giờ nhắc chưa chấm tính theo ca gán; không gán → ca theo giờ vào như trước. Lệnh ctytd-ca-ds / -gan / -xoa.
       Cửa sổ nổi có ✕, Esc, bấm nền để đóng. */
    function moCaNguoi(sauLuu) {
        if (!document.getElementById("sbCnCaCss")) {
            var c = document.createElement("style"); c.id = "sbCnCaCss";
            c.textContent =
                ".cnca-nen{position:fixed;inset:0;z-index:1075;background:rgba(15,30,60,.38);display:flex;align-items:center;justify-content:center;padding:16px}" +
                ".cnca{width:min(760px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;background:var(--color-white,#fff);border-radius:10px;box-shadow:0 18px 44px rgba(20,40,80,.25);font-size:13.5px}" +
                ".cnca .dau{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e2e7ee)}.cnca .dau b{flex:1;font-size:15px}" +
                ".cnca .dau .tat{width:41px;height:41px;border:0;border-radius:8px;background:transparent;font-size:18px;cursor:pointer;color:var(--font-color,#7a869c)}.cnca .dau .tat:hover{background:var(--bg-color,#f5f7fa)}" +
                ".cnca .form{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:12px 14px}.cnca .form label{display:flex;flex-direction:column;gap:2px;margin:0;font-size:12.5px;color:var(--font-color,#7a869c)}" +
                ".cnca .form .rong{grid-column:1/-1}.cnca input,.cnca select{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font:inherit;color:var(--text-color,#333)}" +
                ".cnca .ds{flex:1;overflow:auto;border-top:1px solid var(--border-color,#e2e7ee);min-height:220px}.cnca .ng{display:flex;gap:10px;align-items:flex-start;padding:8px 14px;border-bottom:1px solid var(--border-color,#eef1f4)}" +
                ".cnca .ng label{display:flex;gap:8px;align-items:center;margin:0;flex:1;min-width:0;cursor:pointer;min-height:32px}.cnca .ng small{display:block;color:var(--font-color,#7a869c);font-size:12px}" +
                ".cnca .ng .ca{font-size:12.5px;text-align:right;min-width:max-content}.cnca .ng .ca.co{color:var(--primary-color,#3166b3);font-weight:600}" +
                ".cnca .ls{font-size:12px;color:var(--font-color,#7a869c);margin-top:3px}.cnca .ls button{border:0;background:transparent;color:var(--color-danger-text,#c0392b);cursor:pointer;padding:0 4px;min-height:24px}" +
                ".cnca .chan{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee)}.cnca .chan span{flex:1;font-size:12px;color:var(--font-color,#7a869c);min-width:200px}" +
                ".cnca .chan .cn-nut{min-width:max-content}.cnca .rong-tb{padding:40px;text-align:center;color:var(--font-color,#7a869c)}" +
                "@media (max-width:767.98px){.cnca-nen{padding:0}.cnca{width:100%;height:100%;max-height:none;border-radius:0}.cnca .form{grid-template-columns:1fr}.cnca .chan .cn-nut{flex:1 1 0}}";
            document.head.appendChild(c);
        }
        var nen = document.createElement("div"); nen.className = "cnca-nen";
        nen.innerHTML = "<div class='cnca' role='dialog' aria-modal='true' aria-label='Ca làm việc theo người'><div class='dau'><b><i class='fa fa-user-clock' style='color:var(--primary-color)' aria-hidden='true'></i> Ca làm việc theo người</b>" +
            "<button type='button' class='tat' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div><div class='than'><div class='rong-tb'>Đang tải…</div></div></div>";
        document.body.appendChild(nen);
        var daLuu = false, dong = function () { document.removeEventListener("keydown", esc1); nen.remove(); if (daLuu && sauLuu) sauLuu(); };
        var esc1 = function (e) { if (e.key === "Escape") dong(); };
        document.addEventListener("keydown", esc1);
        nen.addEventListener("click", function (e) { if (e.target === nen) dong(); });
        nen.querySelector(".tat").onclick = dong;
        var chon = {}, d = null, tim = "";
        function ve() {
            var th = nen.querySelector(".than"), ds = (d.Nguoi || []).filter(function (x) { return !tim || (x.HoTen + " " + (x.PhongBan || "")).toLowerCase().indexOf(tim) >= 0 || (window.sbCo && window.sbCo(x.HoTen + " " + (x.PhongBan || ""), tim)); });
            var soChon = Object.keys(chon).length;
            th.style.cssText = "display:flex;flex-direction:column;min-height:0;flex:1";
            th.innerHTML = "<div class='form'><label>Ca<select class='ca-chon'>" + (d.Cas || []).map(function (c) { return "<option value='" + esc(c.Id) + "'>" + esc(c.TenCa + " · " + c.Bd + "–" + c.Kt) + "</option>"; }).join("") +
                "<option value=''>Bỏ gán — ca theo giờ vào (như trước)</option></select></label>" +
                "<label>Từ ngày<input type='date' class='ca-tu' min='" + esc(d.TuNgayMin) + "' value='" + esc(homNay()) + "'></label>" +
                "<label class='rong' style='flex-direction:row;align-items:center;gap:8px;min-height:36px;color:var(--text-color,#333);cursor:pointer'><input type='checkbox' class='ca-tuan'" + (ve.tuan ? " checked" : "") + "> Lịch theo thứ trong tuần (mỗi thứ một ca; để trống = theo giờ vào)</label>" +   // 10/12 Đợt 8
                "<div class='rong ca-lich' style='display:" + (ve.tuan ? "grid" : "none") + ";grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px'>" + ["T2", "T3", "T4", "T5", "T6", "T7", "CN"].map(function (t, i) {
                    return "<label>" + t + "<select data-thu='" + (i + 1) + "'><option value=''>Theo giờ vào</option>" + (d.Cas || []).map(function (c) { return "<option value='" + esc(c.Id) + "'" + ((ve.lich || {})[i + 1] === c.Id ? " selected" : "") + ">" + esc(c.TenCa) + "</option>"; }).join("") + "</select></label>";
                }).join("") + "</div>" +
                "<label class='rong'>Ghi chú (không bắt buộc)<input type='text' class='ca-gc' maxlength='300' placeholder='Ví dụ: làm ca chiều theo lịch học'></label>" +
                "<label class='rong'>Tìm nhân viên<input type='search' class='ca-tim' value='" + esc(tim) + "' placeholder='Tên hoặc phòng ban'></label></div>" +
                "<div class='ds'>" + (ds.length ? ds.map(function (x) {
                    return "<div class='ng'><label><input type='checkbox' data-tk='" + esc(x.TkId) + "'" + (chon[x.TkId] ? " checked" : "") + "> <span>" + esc(x.HoTen) + "<small>" + esc(x.PhongBan || "Chưa có phòng ban") + "</small>" +
                        ((x.LichSu || []).length ? "<div class='ls'>" + x.LichSu.slice(0, 3).map(function (l) {
                            return esc(l.TuNgay.slice(8) + "/" + l.TuNgay.slice(5, 7)) + ": " + (l.Thu ? esc(["", "T2", "T3", "T4", "T5", "T6", "T7", "CN"][l.Thu] + " ") : "") + esc(l.TenCa) + (l.GhiChu ? " (" + esc(l.GhiChu) + ")" : "") + (l.CoXoa ? "<button type='button' data-xoa='" + esc(l.Id) + "' title='Xoá dòng gán này' aria-label='Xoá dòng gán'>✕</button>" : "");
                        }).join(" · ") + "</div>" : "") + "</span></label>" +
                        "<div class='ca" + (x.CaId ? " co" : "") + "'>" + (x.CaId ? esc(x.TenCa) + "<small>" + esc(x.Bd + "–" + x.Kt) + "</small>" : "<small>theo giờ vào</small>") + "</div></div>";
                }).join("") : "<div class='rong-tb'>Không có dữ liệu.</div>") + "</div>" +
                "<div class='chan'><span>Danh mục ca dùng chung với chấm công dự án. Ngày đã qua (từ đầu tháng) được tính lại đi muộn / về sớm.</span>" +
                "<button type='button' class='cn-nut ca-het'>" + (ds.length && ds.every(function (x) { return chon[x.TkId]; }) ? "Bỏ chọn" : "Chọn tất cả") + "</button>" +
                "<button type='button' class='cn-nut chinh ca-luu'" + (soChon ? "" : " disabled") + "><i class='fa fa-check' aria-hidden='true'></i> Gán ca" + (soChon ? " (" + soChon + ")" : "") + "</button>" +
                "<button type='button' class='cn-nut ca-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            var giu = { ca: th.querySelector(".ca-chon"), tu: th.querySelector(".ca-tu"), gc: th.querySelector(".ca-gc") };
            if (ve.gt) { giu.ca.value = ve.gt.ca; giu.tu.value = ve.gt.tu; giu.gc.value = ve.gt.gc; }
            var nho = function () { ve.gt = { ca: giu.ca.value, tu: giu.tu.value, gc: giu.gc.value }; };
            [giu.ca, giu.tu, giu.gc].forEach(function (i) { i.onchange = nho; });
            var oTuan = th.querySelector(".ca-tuan"), oLich = th.querySelector(".ca-lich");   // 10/12 Đợt 8: lịch theo thứ
            var docLich = function () { var l = {}; oLich.querySelectorAll("select[data-thu]").forEach(function (s2) { if (s2.value) l[s2.dataset.thu] = s2.value; }); ve.lich = l; return l; };
            oTuan.onchange = function () { ve.tuan = oTuan.checked; oLich.style.display = oTuan.checked ? "grid" : "none"; giu.ca.closest("label").style.display = oTuan.checked ? "none" : ""; };
            oLich.querySelectorAll("select").forEach(function (s2) { s2.onchange = docLich; });
            if (ve.tuan) giu.ca.closest("label").style.display = "none";
            var ti = th.querySelector(".ca-tim"); ti.oninput = function () { nho(); tim = ti.value.trim().toLowerCase(); var vt = ti.selectionStart; ve(); var t2 = nen.querySelector(".ca-tim"); t2.focus(); try { t2.setSelectionRange(vt, vt); } catch (z) { } };
            th.querySelectorAll("[data-tk]").forEach(function (b) { b.onchange = function () { nho(); if (b.checked) chon[b.dataset.tk] = 1; else delete chon[b.dataset.tk]; ve(); }; });
            th.querySelector(".ca-het").onclick = function () { nho(); var het = ds.every(function (x) { return chon[x.TkId]; }); ds.forEach(function (x) { if (het) delete chon[x.TkId]; else chon[x.TkId] = 1; }); ve(); };
            th.querySelector(".ca-dong").onclick = dong;
            th.querySelectorAll("[data-xoa]").forEach(function (b) {
                b.onclick = function (e) {
                    e.preventDefault(); e.stopPropagation(); nho();
                    hoi("Xoá lần gán ca này (cả lịch theo thứ cùng ngày bắt đầu)? Các ngày đã qua được tính lại theo ca trước đó.", "Xoá", true).then(function (ok) {
                        if (ok) api("ctytd-ca-xoa", { Id: b.dataset.xoa }).then(function () { daLuu = true; thongBao("Đã xoá dòng gán ca."); tai(); }, function (m) { thongBao(m, true); });
                    });
                };
            });
            th.querySelector(".ca-luu").onclick = function () {
                nho(); var b = this, ids = Object.keys(chon);
                if (!giu.tu.value) { thongBao("Chọn ngày bắt đầu.", true); return; }
                b.disabled = true; b.innerHTML = "<i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang gán…";
                var lich = ve.tuan ? docLich() : null, lichDs = lich ? Object.keys(lich).map(function (t) { return { Thu: +t, CaId: lich[t] }; }) : null;
                if (lich && !lichDs.length) { b.disabled = false; b.innerHTML = "<i class='fa fa-check' aria-hidden='true'></i> Gán ca (" + ids.length + ")"; thongBao("Chọn ca cho ít nhất một thứ.", true); return; }
                api("ctytd-ca-gan", lichDs ? { TkIds: ids, Lich: lichDs, TuNgay: giu.tu.value, GhiChu: giu.gc.value } : { TkIds: ids, CaId: giu.ca.value, TuNgay: giu.tu.value, GhiChu: giu.gc.value }).then(function (r) {   // 10/12 Đợt 8: Lich = lịch theo thứ
                    daLuu = true; chon = {};
                    thongBao("Đã gán ca cho " + r.SoNguoi + " người" + (r.SoNgayChotLai ? " · tính lại " + r.SoNgayChotLai + " ngày đã qua" : "") + ".");
                    tai();
                }, function (m) { b.disabled = false; b.innerHTML = "<i class='fa fa-check' aria-hidden='true'></i> Gán ca (" + ids.length + ")"; thongBao(m, true); });
            };
        }
        function tai() {
            api("ctytd-ca-ds", {}).then(function (r) { if (!nen.isConnected) return; d = r; ve(); },
                function (m) { if (nen.isConnected) nen.querySelector(".than").innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
        }
        tai();
    }
    /* 10/12 Đợt 8: ĐỔI CA — nhân viên xin đổi sang ca khác hoặc đổi với đồng nghiệp (đồng nghiệp đồng ý → người quản lý / ceo duyệt);
       ca đã duyệt thắng lịch ca gán ngày đó (dbo.fn_CC_CaNguoi), ngày đã qua tự tính lại đi muộn / về sớm. Lệnh ctytd-doica-ds / -gui / -dt / -duyet / -huy.
       PHÉP NĂM: cùng công thức màn «Phép tồn luỹ kế» (sp_HR_PhepTon_DanhSach), đơn nghỉ vẫn gửi ở màn Nghỉ phép sẵn có (/NghiPhep). */
    var DC_TT = { CHO_DT: ["cam", "Chờ đồng nghiệp đồng ý"], CHO: ["cam", "Chờ người quản lý duyệt"], DUYET: ["ok", "Đã duyệt"], TUCHOI: ["do", "Từ chối"], HUY: ["xam", "Đã huỷ"] };
    function cssDoiCa() {
        if (document.getElementById("sbCnDcCss")) return;
        var c = document.createElement("style"); c.id = "sbCnDcCss";
        c.textContent =
            ".cndc-nen{position:fixed;inset:0;z-index:1075;background:rgba(15,30,60,.38);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".cndc{width:min(760px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;background:var(--color-white,#fff);border-radius:10px;box-shadow:0 18px 44px rgba(20,40,80,.25);font-size:13.5px}" +
            ".cndc .dau{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e2e7ee)}.cndc .dau b{flex:1;font-size:15px}" +
            ".cndc .dau .tat{width:41px;height:41px;border:0;border-radius:8px;background:transparent;font-size:18px;cursor:pointer;color:var(--font-color,#7a869c)}.cndc .dau .tat:hover{background:var(--bg-color,#f5f7fa)}" +
            ".cndc .than{flex:1;min-height:0;overflow:auto;display:flex;flex-direction:column}" +
            ".cndc .form{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:12px 14px}.cndc .form label{display:flex;flex-direction:column;gap:2px;margin:0;font-size:12.5px;color:var(--font-color,#7a869c)}" +
            ".cndc .form .rong{grid-column:1/-1}.cndc .form.cc5{grid-template-columns:auto auto 1fr auto auto;align-items:center}.cndc input[type=date],.cndc input[type=text],.cndc select{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 10px;font:inherit;color:var(--text-color,#333)}" +
            ".cndc .caht{display:flex;flex-direction:column;justify-content:center;gap:2px;padding:4px 10px;border-radius:8px;background:var(--bg-color,#f5f7fa)}.cndc .caht small{font-size:12px;color:var(--font-color,#7a869c)}" +
            ".cndc .kieu{display:flex;flex-wrap:wrap;gap:8px 18px}.cndc .kieu label{flex-direction:row;align-items:center;gap:6px;min-height:36px;font-size:13.5px;color:var(--text-color,#333);cursor:pointer}" +
            ".cndc .nutf{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:0 14px 12px}.cndc .nutf span{flex:1 1 260px;font-size:12px;color:var(--font-color,#7a869c)}.cndc .nutf .cn-nut{min-width:max-content}" +
            ".cndc .ds{border-top:1px solid var(--border-color,#e2e7ee);min-height:180px}.cndc .tde{padding:8px 14px;font-weight:600;font-size:13px;background:var(--bg-color,#f5f7fa)}" +
            ".cndc .dong{display:flex;flex-wrap:wrap;gap:6px 10px;align-items:center;padding:8px 14px;border-bottom:1px solid var(--border-color,#eef1f4)}.cndc .dong .nd{flex:1 1 280px;min-width:0}" +
            ".cndc .dong small{display:block;color:var(--font-color,#7a869c);font-size:12px;margin-top:2px}.cndc .dong .nut{display:flex;flex-wrap:wrap;gap:6px}.cndc .dong .nut .cn-nut{min-width:max-content;min-height:36px}" +
            ".cndc .tt{font-size:11.5px;font-weight:600;padding:1px 8px;border-radius:8px;border:1px solid currentColor;width:max-content}" +
            ".cndc .cam{color:var(--color-warning-text,#c77700)}.cndc .ok{color:var(--color-success-text,#1f9d55)}.cndc .do{color:var(--color-danger-text,#c0392b)}.cndc .xam{color:var(--font-color,#7a869c)}" +
            ".cndc table{width:100%;border-collapse:collapse}.cndc th,.cndc td{padding:7px 10px;border-bottom:1px solid var(--border-color,#eef1f4);text-align:right;white-space:nowrap}.cndc th:first-child,.cndc td:first-child{text-align:left;white-space:normal}" +
            ".cndc th{font-size:12px;color:var(--font-color,#7a869c);font-weight:600;background:var(--bg-color,#f5f7fa)}" +
            ".cndc .chan{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee)}.cndc .chan .cn-nut{min-width:max-content}" +
            ".cndc .rong-tb{padding:40px;text-align:center;color:var(--font-color,#7a869c)}" +
            "@media (max-width:767.98px){.cndc-nen{padding:0}.cndc{width:100%;height:100%;max-height:none;border-radius:0}.cndc .form{grid-template-columns:1fr}.cndc .form.cc5{grid-template-columns:auto 1fr auto}.cndc .form.cc5 b{text-align:center}.cndc .form.cc5 select{grid-column:1/-1;order:4}.cndc .form.cc5 .cn-nut:last-child{grid-column:1/-1;order:5}.cndc .chan .cn-nut,.cndc .nutf .cn-nut{flex:1 1 0}}";
        document.head.appendChild(c);
    }
    function khungNoi(tieuDe, icon, sauDong) {   // khung nổi dùng chung Đợt 8: ✕ / Esc / bấm nền đều đóng
        cssDoiCa();
        var nen = document.createElement("div"); nen.className = "cndc-nen";
        nen.innerHTML = "<div class='cndc' role='dialog' aria-modal='true' aria-label='" + esc(tieuDe) + "'><div class='dau'><b><i class='fa " + icon + "' style='color:var(--primary-color)' aria-hidden='true'></i> " + esc(tieuDe) + "</b>" +
            "<button type='button' class='tat' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div><div class='than'><div class='rong-tb'>Đang tải…</div></div></div>";
        document.body.appendChild(nen);
        var k = { nen: nen, than: nen.querySelector(".than"), doi: false };
        var esc1 = function (e) { if (e.key === "Escape" && !document.querySelector(".cn-hoi")) k.dong(); };
        k.dong = function () { document.removeEventListener("keydown", esc1); nen.remove(); if (k.doi && sauDong) sauDong(); };
        document.addEventListener("keydown", esc1);
        nen.addEventListener("click", function (e) { if (e.target === nen) k.dong(); });
        nen.querySelector(".tat").onclick = k.dong;
        return k;
    }
    function ngVN(d) { d = String(d || ""); return d.length >= 10 ? d.slice(8, 10) + "/" + d.slice(5, 7) + "/" + d.slice(0, 4) : d; }
    function moDoiCa(opt, sauDong) {
        opt = opt || {};
        var k = khungNoi("Đổi ca làm việc", "fa-exchange-alt", sauDong), d = null, gt = { ngay: opt.ngay || "", kieu: "ca", ca: "", dv: "", ld: "" };
        function nho() {
            var t = k.than; if (!t.querySelector(".dc-ngay")) return;
            gt = { ngay: t.querySelector(".dc-ngay").value, kieu: (t.querySelector("input[name=dckieu]:checked") || {}).value || "ca", ca: t.querySelector(".dc-ca").value, dv: t.querySelector(".dc-dv").value, ld: t.querySelector(".dc-ld").value };
        }
        function dong(x) {
            var t = DC_TT[x.TrangThai] || ["", x.TrangThai], nut = "";
            if (x.LaDoiTac && x.TrangThai === "CHO_DT") nut += "<button type='button' class='cn-nut chinh' data-dc='dt1'><i class='fa fa-check' aria-hidden='true'></i> Đồng ý đổi</button><button type='button' class='cn-nut' data-dc='dt0'>Không đồng ý</button>";
            if (x.CoDuyet) nut += "<button type='button' class='cn-nut chinh' data-dc='duyet'><i class='fa fa-check' aria-hidden='true'></i> Duyệt</button><button type='button' class='cn-nut do' data-dc='tuchoi'>Từ chối</button>";
            if (x.LaToi && (x.TrangThai === "CHO" || x.TrangThai === "CHO_DT")) nut += "<button type='button' class='cn-nut' data-dc='huy'><i class='fa fa-times' aria-hidden='true'></i> Huỷ đề nghị</button>";
            else if (x.CoHuyDuyet) nut += "<button type='button' class='cn-nut do' data-dc='huyduyet'>Huỷ duyệt</button>";
            return "<div class='dong' data-id='" + esc(x.Id) + "'><div class='nd'><b>" + esc(ngVN(x.Ngay)) + " · " + esc(x.HoTen || "") + (x.DoiVoi ? " ⇄ " + esc(x.DoiVoi) : "") + "</b>" +
                "<small>" + esc((x.CaCu || "chưa gán ca") + " → " + (x.CaMoi || "?") + (x.CaMoiGio ? " (" + x.CaMoiGio + ")" : "")) + (x.LyDo ? " · " + esc(x.LyDo) : "") +
                (x.NguoiDuyet ? " · " + esc(x.NguoiDuyet + (x.GhiChuDuyet ? ": " + x.GhiChuDuyet : "")) : "") + "</small></div>" +
                "<span class='tt " + t[0] + "'>" + esc(t[1]) + "</span>" + (nut ? "<div class='nut'>" + nut + "</div>" : "") + "</div>";
        }
        function xong(m) { return function (r) { k.doi = true; thongBao(m + (r && r.SoNgayChotLai ? " Đã tính lại " + r.SoNgayChotLai + " ngày công." : "")); tai(); }; }
        function loi(m) { thongBao(m, true); }
        function ve() {
            var ct = d.CaToi, ds = d.Ds || [], dn = (d.DongNghiep || []).filter(function (x) { return x.CaId; });
            var choToi = ds.filter(function (x) { return (x.LaDoiTac && x.TrangThai === "CHO_DT") || x.CoDuyet; }).length;
            if (gt.kieu === "dn" && !(ct && dn.length)) gt.kieu = "ca";
            var caMd = gt.ca || ((d.Cas || []).filter(function (c) { return !ct || c.Id !== ct.CaId; })[0] || {}).Id || "";
            k.than.innerHTML = "<div class='form'>" +
                "<label>Ngày đổi ca<input type='date' class='dc-ngay' min='" + esc(d.NgayMin) + "' max='" + esc(d.NgayMax) + "' value='" + esc(gt.ngay || d.Ngay) + "'></label>" +
                "<div class='caht'><small>Ca của bạn ngày này</small><b>" + (ct ? esc(ct.TenCa + " " + ct.Bd + "–" + ct.Kt) + (ct.Nguon === "DOI" ? " (đã đổi)" : "") : "Chưa gán ca — tính theo giờ vào") + "</b></div>" +
                "<div class='rong kieu'><label><input type='radio' name='dckieu' value='ca'" + (gt.kieu !== "dn" ? " checked" : "") + "> Đổi sang ca khác</label>" +
                "<label title='" + (ct ? "" : "Cần được gán ca ngày này mới đổi với đồng nghiệp") + "'><input type='radio' name='dckieu' value='dn'" + (gt.kieu === "dn" ? " checked" : "") + (ct && dn.length ? "" : " disabled") + "> Đổi ca với đồng nghiệp</label></div>" +
                "<label class='o-ca rong'>Ca mới<select class='dc-ca'>" + (d.Cas || []).map(function (c) { return "<option value='" + esc(c.Id) + "'" + (c.Id === caMd ? " selected" : "") + ">" + esc(c.TenCa + " · " + c.Bd + "–" + c.Kt) + "</option>"; }).join("") + "</select></label>" +
                "<label class='o-dv rong'>Đồng nghiệp (ca ngày đó)<select class='dc-dv'><option value=''>— Chọn đồng nghiệp —</option>" + dn.map(function (x) {
                    return "<option value='" + esc(x.TkId) + "'" + (x.TkId === gt.dv ? " selected" : "") + ">" + esc(x.HoTen + (x.PhongBan ? " · " + x.PhongBan : "") + " — " + x.TenCa + " " + x.Bd + "–" + x.Kt) + "</option>"; }).join("") + "</select></label>" +
                "<label class='rong'>Lý do<input type='text' class='dc-ld' maxlength='300' value='" + esc(gt.ld) + "' placeholder='Ví dụ: đi khám bệnh buổi sáng'></label></div>" +
                "<div class='nutf'><span class='dc-gy'></span><button type='button' class='cn-nut chinh dc-gui'><i class='fa fa-paper-plane' aria-hidden='true'></i> Gửi đề nghị</button></div>" +
                "<div class='ds'><div class='tde'>Đề nghị đổi ca 45 ngày gần đây" + (choToi ? " · <span class='cam'>" + choToi + " chờ bạn xử lý</span>" : "") + "</div>" +
                (ds.length ? ds.map(dong).join("") : "<div class='rong-tb'>Không có dữ liệu.</div>") + "</div>" +
                "<div class='chan'><button type='button' class='cn-nut dc-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            var t = k.than, kieu = function () {
                var dn2 = (t.querySelector("input[name=dckieu]:checked") || {}).value === "dn";
                t.querySelector(".o-ca").style.display = dn2 ? "none" : ""; t.querySelector(".o-dv").style.display = dn2 ? "" : "none";
                t.querySelector(".dc-gy").textContent = (dn2 ? "Đồng nghiệp đồng ý trước, rồi người quản lý duyệt." : "Người quản lý của bạn duyệt.") + " Ca đã duyệt thay ca gán ngày đó; đi muộn / về sớm tính theo ca mới.";
            };
            t.querySelectorAll("input[name=dckieu]").forEach(function (r) { r.onchange = function () { nho(); kieu(); }; }); kieu();
            t.querySelector(".dc-ngay").onchange = function () { nho(); tai(); };
            t.querySelector(".dc-dong").onclick = k.dong;
            t.querySelector(".dc-gui").onclick = function () {
                nho(); var b = this, dn2 = gt.kieu === "dn";
                if (!gt.ngay) { loi("Chọn ngày đổi ca."); return; }
                if (dn2 && !gt.dv) { loi("Chọn đồng nghiệp đổi ca."); return; }
                if (gt.ld.trim().length < 3) { loi("Nhập lý do đổi ca."); t.querySelector(".dc-ld").focus(); return; }
                b.disabled = true;
                api("ctytd-doica-gui", dn2 ? { Ngay: gt.ngay, DoiVoi: gt.dv, LyDo: gt.ld } : { Ngay: gt.ngay, CaId: gt.ca, LyDo: gt.ld }).then(function (r) {
                    gt.ld = ""; gt.dv = "";
                    xong(r.TrangThai === "CHO_DT" ? "Đã gửi — chờ đồng nghiệp đồng ý, sau đó người quản lý duyệt." : r.TrangThai === "DUYET" ? "Đã đổi ca." : "Đã gửi — chờ người quản lý duyệt.")(r);
                }, function (m) { b.disabled = false; loi(m); });
            };
            t.querySelectorAll("[data-dc]").forEach(function (b) {
                b.onclick = function () {
                    nho(); var id = b.closest(".dong").dataset.id, l = b.dataset.dc;
                    if (l === "dt1") api("ctytd-doica-dt", { Id: id, DongY: true }).then(xong("Đã đồng ý — đề nghị chuyển người quản lý duyệt."), loi);
                    else if (l === "duyet") api("ctytd-doica-duyet", { Id: id, Duyet: true }).then(xong("Đã duyệt đổi ca."), loi);
                    else if (l === "huy") hoi("Huỷ đề nghị đổi ca này?", "Huỷ đề nghị", true).then(function (ok) { if (ok) api("ctytd-doica-huy", { Id: id }).then(xong("Đã huỷ đề nghị."), loi); });
                    else nhap(l === "dt0" ? "Lý do không đồng ý (không bắt buộc):" : l === "tuchoi" ? "Lý do từ chối (bắt buộc):" : "Lý do huỷ đổi ca đã duyệt — ngày đó quay về ca gán:", "", l === "dt0" ? "Gửi" : l === "tuchoi" ? "Từ chối" : "Huỷ duyệt", true).then(function (v) {
                        if (v == null) return;
                        if (l === "dt0") api("ctytd-doica-dt", { Id: id, DongY: false, GhiChu: v }).then(xong("Đã báo không đồng ý."), loi);
                        else if (l === "tuchoi") api("ctytd-doica-duyet", { Id: id, Duyet: false, GhiChu: v }).then(xong("Đã từ chối đổi ca."), loi);
                        else api("ctytd-doica-huy", { Id: id, GhiChu: v }).then(xong("Đã huỷ đổi ca."), loi);
                    });
                };
            });
        }
        function tai() {
            api("ctytd-doica-ds", gt.ngay ? { Ngay: gt.ngay } : {}).then(function (r) { if (!k.nen.isConnected) return; d = r; ve(); },
                function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
        }
        tai();
    }
    function gioNgay(g) { g = +g || 0; var n = Math.round(g / 8 * 10) / 10; return n.toLocaleString("vi-VN") + " ngày" + (g % 8 ? " (" + (+g.toFixed(1)).toLocaleString("vi-VN") + " giờ)" : ""); }
    function moPhep(sauDong) {
        var k = khungNoi("Phép năm của tôi", "fa-umbrella-beach", sauDong);
        api("ctytd-phep-toi", {}).then(function (r) {
            if (!k.nen.isConnected) return;
            var TT = { 0: ["cam", "Chờ duyệt"], 1: ["cam", "Chờ duyệt"], 2: ["ok", "Đã duyệt"], 3: ["do", "Từ chối"] };
            k.than.innerHTML = "<div style='padding:12px 14px 4px;font-size:12.5px;color:var(--font-color,#7a869c)'>Năm " + esc(r.Nam) + " · 1 ngày = 8 giờ · cùng số màn «Phép tồn luỹ kế»; «Đang xử lý» = đơn chờ duyệt (chưa trừ).</div>" +
                "<div style='overflow:auto'><table><thead><tr><th>Loại phép</th><th>Được hưởng</th><th>Tồn đầu kỳ</th><th>Đã nghỉ</th><th>Đang xử lý</th><th>Còn lại</th></tr></thead><tbody>" +
                ((r.Loai || []).length ? r.Loai.map(function (x) {
                    return "<tr><td>" + (x.LaPhepNam ? "<b>" + esc(x.TenLoaiPhep) + "</b> <span class='tt ok' style='margin-left:4px'>phép năm</span>" : esc(x.TenLoaiPhep)) + "</td><td>" + gioNgay(x.MucNam) + "</td><td>" + gioNgay(x.TonDauKy) + "</td><td>" + gioNgay(x.DaNghi) + "</td>" +
                        "<td" + (x.DangXuLy > 0 ? " class='cam'" : "") + ">" + gioNgay(x.DangXuLy) + "</td><td class='" + (x.ConLai < 0 ? "do" : x.LaPhepNam ? "ok" : "") + "'><b>" + gioNgay(x.ConLai) + "</b></td></tr>";
                }).join("") : "<tr><td colspan='6' class='rong-tb'>Không có dữ liệu.</td></tr>") + "</tbody></table></div>" +
                "<div class='ds'><div class='tde'>Đơn nghỉ năm " + esc(r.Nam) + "</div>" + ((r.Don || []).length ? r.Don.map(function (x) {
                    var t = TT[x.TrangThai] || ["", ""];
                    return "<div class='dong'><div class='nd'><b>" + esc(ngVN(x.TuNgay) + (x.DenNgay && x.DenNgay.slice(0, 10) !== x.TuNgay.slice(0, 10) ? " – " + ngVN(x.DenNgay) : "")) + " · " + esc(x.LoaiPhep || "") + " · " + gioNgay(x.Gio) + "</b><small>" + esc(x.LyDo || "") + "</small></div>" + (t[1] ? "<span class='tt " + t[0] + "'>" + t[1] + "</span>" : "") + "</div>";
                }).join("") : "<div class='rong-tb'>Không có dữ liệu.</div>") + "</div>" +
                "<div class='chan'><button type='button' class='cn-nut chinh ph-xin'><i class='fa fa-umbrella-beach' aria-hidden='true'></i> Xin nghỉ phép</button><button type='button' class='cn-nut ph-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            k.than.querySelector(".ph-dong").onclick = k.dong;
            k.than.querySelector(".ph-xin").onclick = function () {
                k.dong();
                if (typeof showModal === "function") { showModal("/NghiPhep/ShowInsertPopup", "lg"); var w = $("#popupWindowModal").data("kendoWindow"); if (w && sauDong) w.one("deactivate", sauDong); } else location.href = "/NghiPhep#sbthem";
            };
        }, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
    }
    /* 10/12/2026 Đợt 9: NGHỈ BÙ — ngày nghỉ theo lịch (Thứ 7 / CN / lễ) có chấm công: chọn một — khai tăng ca trong công việc, hoặc chọn nghỉ bù (ctytd-nghibu-*).
       Quỹ nghỉ bù dùng bằng đơn nghỉ phép sẵn có, loại «Nghỉ bù». Khung nổi có ✕ / Esc / bấm nền. */
    function moNghiBu(opt, sauDong) {
        opt = opt || {};
        var k = khungNoi("Nghỉ bù" + (opt.ten ? " · " + opt.ten : " của tôi"), "fa-bed", sauDong);
        var TT = { 0: ["cam", "Chờ duyệt"], 1: ["cam", "Chờ duyệt"], 2: ["ok", "Đã duyệt"], 3: ["do", "Từ chối"] };
        var ve = function (r) {
            if (!k.nen.isConnected) return;
            var q0 = r.Quy || {}, ng = r.Ngay || [];
            k.than.innerHTML = "<div style='padding:12px 14px 4px;font-size:12.5px;color:var(--font-color,#7a869c)'>Năm " + esc(r.Nam) + " · làm vào ngày nghỉ (Thứ 7, Chủ nhật, lễ) thì <b>chọn một</b>: khai tăng ca trong công việc <i>hoặc</i> chọn nghỉ bù. " +
                    "Giờ được bù = giờ có mặt (trừ nghỉ trưa) − giờ đã khai tăng ca ngày đó, làm tròn xuống 0,5 giờ. Dùng quỹ bằng đơn nghỉ phép loại «Nghỉ bù», trong năm.</div>" +
                "<div class='form' style='grid-template-columns:repeat(4,1fr)'>" + [["Được bù", q0.Duoc], ["Đã nghỉ", q0.DaNghi], ["Chờ duyệt", q0.DangXuLy], ["Còn lại", q0.ConLai]].map(function (a, i) {
                    return "<div class='caht'><small>" + a[0] + "</small><b class='" + (i === 3 ? (a[1] < 0 ? "do" : "ok") : "") + "'>" + gioNgay(a[1] || 0) + "</b></div>"; }).join("") + "</div>" +
                "<div class='ds'><div class='tde'>Ngày nghỉ đã đi làm</div>" + (ng.length ? ng.map(function (x) {
                    var co = !!x.NbId, gv = (x.GioVao || "").slice(11), gr = (x.GioRa || "").slice(11);
                    return "<div class='dong'><div class='nd'><b>" + esc(ngVN(x.Ngay)) + " · " + esc(x.TenNghi || "Ngày nghỉ") + "</b><small>" + esc(gv + "–" + (gr || "?")) +
                        (x.GioCoMat != null ? " · có mặt " + (+x.GioCoMat) + " giờ" : " · thiếu / sai giờ ra") + (x.GioOT > 0 ? " · đã khai tăng ca " + (+x.GioOT) + " giờ" + (x.OtDuyet > 0 ? " (" + (+x.OtDuyet) + " giờ đã duyệt)" : "") : "") +
                        (co ? " · <b>nghỉ bù " + (+x.SoGio) + " giờ</b>" + (x.GhiChu ? " — " + esc(x.GhiChu) : "") : "") + "</small></div>" +
                        (co ? "<span class='tt ok'>Đã chọn nghỉ bù</span>" + (r.DuocHuy ? "<button type='button' class='cn-nut' data-nbhuy='" + esc(x.NbId) + "'>Huỷ</button>" : "")
                            : r.DuocChon && x.GioCoMat > 0 ? "<button type='button' class='cn-nut chinh' data-nbchon='" + esc(x.Ngay) + "'><i class='fa fa-bed' aria-hidden='true'></i> Chọn nghỉ bù</button>" : "") + "</div>";
                }).join("") : "<div class='rong-tb'>Không có dữ liệu — năm nay chưa có ngày nghỉ nào có chấm công.</div>") + "</div>" +
                "<div class='ds'><div class='tde'>Đơn nghỉ bù năm " + esc(r.Nam) + "</div>" + ((r.Don || []).length ? r.Don.map(function (x) {
                    var t = TT[x.TrangThai] || ["", ""];
                    return "<div class='dong'><div class='nd'><b>" + esc(ngVN(x.TuNgay) + (x.DenNgay && x.DenNgay.slice(0, 10) !== x.TuNgay.slice(0, 10) ? " – " + ngVN(x.DenNgay) : "")) + " · " + gioNgay(x.Gio) + "</b><small>" + esc(x.LyDo || "") + "</small></div>" + (t[1] ? "<span class='tt " + t[0] + "'>" + t[1] + "</span>" : "") + "</div>";
                }).join("") : "<div class='rong-tb'>Không có dữ liệu.</div>") + "</div>" +
                "<div class='chan'>" + (r.DuocChon ? "<button type='button' class='cn-nut chinh nb-don'" + (q0.ConLai > 0 ? "" : " disabled title='Chưa có quỹ nghỉ bù'") + "><i class='fa fa-umbrella-beach' aria-hidden='true'></i> Gửi đơn nghỉ bù</button>" : "") +
                "<button type='button' class='cn-nut nb-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            k.than.querySelector(".nb-dong").onclick = k.dong;
            var bd = k.than.querySelector(".nb-don"); if (bd) bd.onclick = function () {
                k.dong(); thongBao("Đơn đã chọn sẵn loại «Nghỉ bù» (quỹ còn " + gioNgay(q0.ConLai) + ") — chọn ngày nghỉ rồi gửi.");   // 10/12 Đợt 10
                if (typeof showModal === "function") { showModal("/NghiPhep/ShowInsertPopup?loaiPhepId=9B000000-0000-4000-8000-000000000001&gio=" + encodeURIComponent(+q0.ConLai > 8 ? 8 : +q0.ConLai || 0), "lg"); var w = $("#popupWindowModal").data("kendoWindow"); if (w && sauDong) w.one("deactivate", sauDong); } else location.href = "/NghiPhep#sbthem";
            };
            k.than.querySelectorAll("[data-nbchon]").forEach(function (b) {
                b.onclick = function () {
                    var x = ng.filter(function (y) { return y.Ngay === b.dataset.nbchon; })[0] || {};
                    var gc = window.prompt("Chọn nghỉ bù ngày " + ngVN(x.Ngay) + ": được khoảng " + Math.max(0, Math.floor(((+x.GioCoMat || 0) - (+x.GioOT || 0)) * 2) / 2) + " giờ (đã trừ giờ khai tăng ca). " +
                        "Từ nay ngày này không khai tăng ca nữa. Ghi chú (không bắt buộc):", "");
                    if (gc === null) return;
                    b.disabled = true;
                    api("ctytd-nghibu-chon", { Ngay: x.Ngay, GhiChu: gc }).then(function (r2) { k.doi = true; thongBao("Đã chọn nghỉ bù ngày " + ngVN(x.Ngay) + "."); ve(r2); }, function (m) { b.disabled = false; thongBao(m, true); });
                };
            });
            k.than.querySelectorAll("[data-nbhuy]").forEach(function (b) {
                b.onclick = function () {
                    var ly = window.prompt("Huỷ ngày nghỉ bù — lý do (không bắt buộc):", ""); if (ly === null) return;
                    b.disabled = true;
                    api("ctytd-nghibu-huy", { Id: b.dataset.nbhuy, LyDo: ly }).then(function (r2) { k.doi = true; thongBao("Đã huỷ nghỉ bù."); ve(r2); }, function (m) { b.disabled = false; thongBao(m, true); });
                };
            });
        };
        api("ctytd-nghibu-ds", opt.tkId ? { TkId: opt.tkId } : {}).then(ve, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
    }
    /* Đợt 9: LƯỢT CHẤM TRONG NGÀY (nhiều lượt ra vào: máy chấm công + điện thoại) — giờ có mặt cộng theo từng cặp vào–ra. */
    /* 14/12 Workforce Đợt B: tên gọn thiết bị từ User-Agent lượt chấm điện thoại (CC_CONGTY_SUKIEN.ThietBi); IP + chuỗi đầy đủ ở title */
    function tenThietBi(ua) {
        ua = String(ua || ""); if (!ua) return "";
        var hdh = /iPhone|iPad/.test(ua) ? "iPhone/iPad" : /Android/.test(ua) ? "Android" : /Windows/.test(ua) ? "Windows" : /Mac OS X|Macintosh/.test(ua) ? "Mac" : /Linux/.test(ua) ? "Linux" : "";
        var tr = /Edg\//.test(ua) ? "Edge" : /Zalo/i.test(ua) ? "Zalo" : /CriOS|Chrome\//.test(ua) ? "Chrome" : /FxiOS|Firefox\//.test(ua) ? "Firefox" : /Safari\//.test(ua) ? "Safari" : "";
        return [hdh, tr].filter(Boolean).join(" · ") || ua.slice(0, 30);
    }
    function moLuot(tkId, ngay, ten) {
        var k = khungNoi("Lượt chấm " + ngVN(ngay) + (ten ? " · " + ten : ""), "fa-fingerprint");
        api("ctytd-luot", tkId ? { TkId: tkId, Ngay: ngay } : { Ngay: ngay }).then(function (r) {
            if (!k.nen.isConnected) return;
            var cc = r.ChamCong || {};
            k.than.innerHTML = "<div style='padding:12px 14px 4px;font-size:13px'>Bảng công dùng giờ vào sớm nhất <b>" + esc((cc.GioVao || "?").slice(11)) + "</b> và giờ ra muộn nhất <b>" + esc((cc.GioRa || "?").slice(11)) + "</b>" +
                    (cc.GioRa && cc.GioVao && cc.GioRa.slice(0, 10) !== cc.GioVao.slice(0, 10) ? " (" + esc(ngVN(cc.GioRa)) + ")" : "") + ". " +
                    (r.SoLuot > 2 ? "Có mặt theo từng cặp vào–ra: <b>" + (+r.GioCoMatCap || 0) + " giờ</b>." : "") + (r.LeLuot ? " <span style='color:var(--color-warning-text,#c77700)'>Số lượt lẻ — thiếu một lượt ra.</span>" : "") + "</div>" +
                "<div style='overflow:auto'><table><thead><tr><th>#</th><th>Giờ</th><th>Lượt</th><th>Nguồn</th><th>Thiết bị</th></tr></thead><tbody>" +
                ((r.Luot || []).length ? r.Luot.map(function (x, i) {
                    return "<tr><td>" + (i + 1) + "</td><td>" + esc(x.Gio.slice(0, 10) !== ngay ? ngVN(x.Gio) + " " + x.Gio.slice(11) : x.Gio.slice(11)) + "</td><td>" + (x.Loai === "RA" ? "Ra" : "Vào") + "</td><td>" + esc(x.Nguon) + "</td><td" + (x.IP || x.ThietBi ? " title='" + esc((x.IP ? "IP " + x.IP : "") + (x.ThietBi ? (x.IP ? " · " : "") + x.ThietBi : "")) + "'" : "") + ">" + esc(tenThietBi(x.ThietBi) || (x.IP ? "IP " + x.IP : "—")) + "</td></tr>";
                }).join("") : "<tr><td colspan='5' class='rong-tb'>Không có dữ liệu — chưa có lượt chấm gốc (máy chấm công chưa gửi lượt, hoặc chấm trước khi có nhật ký lượt).</td></tr>") + "</tbody></table></div>" +
                "<div class='chan'><button type='button' class='cn-nut lt-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            k.than.querySelector(".lt-dong").onclick = k.dong;
        }, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
    }
    /* 14/12 Đợt 4 ĐIỂM DANH THEO VAI TRÒ — NHẬT KÝ CHẤM CÔNG GỐC (nhân sự / kế toán, quyền fn_CC_XemGio_TatCa ở SQL):
       mỗi người × ngày: từng lượt quẹt + phương thức, vào / ra, tổng giờ, tăng ca, muộn / về sớm / thiếu ra, đơn + trạng thái duyệt + lý do; lọc ngày (≤ 31), phòng ban, tìm; Xuất Excel. */
    function moNhatKyGoc(thang) {
        var k = khungNoi("Nhật ký chấm công gốc", "fa-stream"); k.nen.querySelector(".cndc").style.width = "min(1200px,100%)";
        var hn = homNay(), tu0 = thang && thang < hn.slice(0, 7) ? thang + "-01" : hn.slice(0, 8) + "01";
        var den0 = thang && thang < hn.slice(0, 7) ? (function () { var d = new Date(+thang.slice(0, 4), +thang.slice(5, 7), 0); return thang + "-" + ("0" + d.getDate()).slice(-2); })() : hn;
        var st = { tu: tu0, den: den0, pb: "", tim: "", d: null };
        var TT = { "Đã duyệt": "ok", "Chờ duyệt": "cho", "Chưa gửi": "nghi", "Từ chối": "vang", "Không duyệt": "vang" };
        function dong(x) {
            var tt = [];
            if (x.Muon) tt.push("<span class='sb-tt sb-tt--chua'>Muộn " + x.Muon + "′</span>");
            if (x.VeSom) tt.push("<span class='sb-tt sb-tt--chua'>Về sớm " + x.VeSom + "′</span>");
            if (x.ThieuRa) tt.push("<span class='sb-tt sb-tt--vang'>Thiếu giờ ra</span>");
            if (!x.GioVao && x.TrangThai === "CHUA") tt.push("<span class='sb-tt sb-tt--vang'>Không chấm</span>");
            if (x.SoSua) tt.push("<span class='sb-tt sb-tt--nghi'>Sửa giờ " + x.SoSua + " lần</span>");
            if (x.TuBoSung) tt.push("<span class='sb-tt sb-tt--nghi'>Từ đơn bổ sung</span>");
            var don = (x.Don || []).map(function (y) { return "<span class='sb-tt sb-tt--" + (TT[y.TrangThai] || "nghi") + "'" + (y.LyDo ? " data-sbtip='" + esc(y.Loai + " · " + y.TrangThai + "\nLý do: " + y.LyDo) + "'" : "") + ">" + esc(y.Loai) + " · " + esc(y.TrangThai) + "</span>"; }).join(" ");
            return "<tr><td class='nk-ng'>" + esc(x.Ngay.slice(8) + "/" + x.Ngay.slice(5, 7)) + "</td><td class='nk-ten'><b>" + esc(x.HoTen) + "</b><small>" + esc((x.MaNv ? x.MaNv + " · " : "") + (x.PhongBan || "")) + "</small></td>" +
                "<td>" + esc(x.GioVao || "–") + "</td><td>" + esc(x.GioRa || "–") + "</td><td class='so'>" + (x.SoGio != null ? String(x.SoGio).replace(".", ",") : "–") + "</td><td class='so'>" + (x.Ot ? String(x.Ot).replace(".", ",") : "") + "</td>" +
                "<td class='nk-luot'>" + (x.SoLuot ? "<b>" + x.SoLuot + "</b> · " + esc(x.Luot || "") : "<span class='nk-mo'>—</span>") + (x.PhuongThuc ? "<small>" + esc(x.PhuongThuc) + "</small>" : "") + "</td>" +
                "<td>" + (tt.join(" ") || "<span class='nk-mo'>—</span>") + "</td><td>" + (don || "<span class='nk-mo'>—</span>") + "</td></tr>";
        }
        var bo = function (v) { return String(v || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").trim(); };
        function loc() { var q = bo(st.tim); return (st.d.Ds || []).filter(function (x) { return !q || bo(x.HoTen + " " + (x.MaNv || "") + " " + (x.PhongBan || "")).indexOf(q) >= 0; }); }
        function ve() {
            var d = st.d, ds = loc();
            k.than.innerHTML = "<div class='nkg'><div class='nk-loc'><label>Từ<input type='date' class='nk-tu' value='" + esc(st.tu) + "' max='" + hn + "'></label><label>Đến<input type='date' class='nk-den' value='" + esc(st.den) + "' max='" + hn + "'></label>" +
                "<label>Phòng ban<select class='nk-pb'><option value=''>Mọi phòng ban</option>" + (d.PhongBans || []).map(function (p) { return "<option" + (p.Ten === st.pb ? " selected" : "") + ">" + esc(p.Ten) + "</option>"; }).join("") + "</select></label>" +
                "<label class='nk-q'>Tìm<input type='search' class='nk-tim' placeholder='Tên, mã nhân sự…' value='" + esc(st.tim) + "'></label>" +
                "<button type='button' class='cn-nut nk-xuat' title='Xuất Excel đúng danh sách đang lọc'><i class='fa fa-file-excel' aria-hidden='true'></i> Xuất Excel</button></div>" +
                "<p class='nk-ghi'>" + esc(ngVN(d.Tu) + " – " + ngVN(d.Den)) + " · " + ds.length + " dòng. Tối đa 31 ngày một lần xem. Lượt quẹt gồm máy chấm công và điện thoại / từ xa / công tác / dự án; rê chuột vào đơn để xem lý do.</p>" +
                "<div class='nk-boc'><table class='nk-bang'><thead><tr><th>Ngày</th><th>Nhân sự</th><th>Vào</th><th>Ra</th><th>Giờ</th><th>OT</th><th>Lượt quẹt · phương thức</th><th>Ghi nhận</th><th>Đơn · duyệt</th></tr></thead><tbody>" +
                (ds.length ? ds.map(dong).join("") : "<tr><td colspan='9' class='rong-tb'>Không có dữ liệu</td></tr>") + "</tbody></table></div>" +
                "<div class='chan'><button type='button' class='cn-nut nk-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div></div>";
            var t = k.than, q2 = function (s2) { return t.querySelector(s2); };
            q2(".nk-dong").onclick = k.dong;
            q2(".nk-tu").onchange = function () { st.tu = this.value || st.tu; tai(); };
            q2(".nk-den").onchange = function () { st.den = this.value || st.den; tai(); };
            q2(".nk-pb").onchange = function () { st.pb = this.value; tai(); };
            var hen; q2(".nk-tim").oninput = function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.tim = v; var p0 = q2(".nk-tim").selectionStart; ve(); var o2 = q2(".nk-tim"); o2.focus(); try { o2.setSelectionRange(p0, p0); } catch (z) { } }, 250); };
            q2(".nk-xuat").onclick = function () { xuat(loc()); };
        }
        function xuat(ds) {
            if (!window.kendo || !kendo.ooxml) { thongBao("Chưa sẵn sàng để xuất.", true); return; }
            var rows = [{ cells: [{ value: "NHẬT KÝ CHẤM CÔNG GỐC " + ngVN(st.d.Tu) + " – " + ngVN(st.d.Den) + (st.pb ? " · " + st.pb : ""), bold: true, fontSize: 14 }] },
                        { cells: ["Ngày", "Mã NS", "Họ tên", "Phòng ban", "Vào", "Ra", "Giờ", "OT", "Số lượt", "Lượt quẹt", "Phương thức", "Muộn (phút)", "Về sớm (phút)", "Thiếu ra", "Sửa giờ", "Đơn · trạng thái · lý do"].map(function (v) { return { value: v, bold: true, background: "#e8eef9" }; }) }];
            ds.forEach(function (x) { rows.push({ cells: [x.Ngay, x.MaNv || "", x.HoTen, x.PhongBan || "", x.GioVao || "", x.GioRa || "", x.SoGio != null ? x.SoGio : "", x.Ot || "", x.SoLuot || 0, x.Luot || "", x.PhuongThuc || "", x.Muon || "", x.VeSom || "", x.ThieuRa ? "Có" : "", x.SoSua || "",
                (x.Don || []).map(function (y) { return y.Loai + " · " + y.TrangThai + (y.LyDo ? " · " + y.LyDo : ""); }).join(" | ")].map(function (v) { return { value: v }; }) }); });
            var wb = new kendo.ooxml.Workbook({ sheets: [{ title: "Nhat ky goc", columns: [70, 110, 170, 150, 55, 55, 50, 45, 55, 260, 150, 70, 70, 60, 60, 320].map(function (wd) { return { width: wd }; }), rows: rows }] });
            kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "NhatKyChamCongGoc_" + st.d.Tu + "_" + st.d.Den + ".xlsx" });
        }
        function tai() {
            k.than.innerHTML = "<div class='rong-tb'>Đang tải…</div>";
            api("ctytd-nhatkygoc", { Tu: st.tu, Den: st.den, PhongBan: st.pb || null }).then(function (r) {
                if (!k.nen.isConnected) return; st.d = r || { Ds: [] }; st.tu = st.d.Tu || st.tu; st.den = st.d.Den || st.den; ve();
            }, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
        }
        cssNkg(); tai();
    }
    function cssNkg() {
        if (document.getElementById("sbNkgCss")) return;
        var c = document.createElement("style"); c.id = "sbNkgCss";
        c.textContent = ".nkg{display:flex;flex-direction:column;min-height:0;flex:1}.nkg .nk-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:flex-end;padding:12px 14px 4px}" +
            ".nkg .nk-loc label{display:flex;flex-direction:column;gap:2px;font-size:12.5px;margin:0}.nkg .nk-loc input,.nkg .nk-loc select{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:6px 10px;font:inherit;background:var(--bg-card,#fff);color:inherit}" +
            ".nkg .nk-q{flex:1 1 180px}.nkg .nk-q input{width:100%}.nkg .nk-ghi{margin:4px 14px 8px;font-size:12px;color:var(--text-muted,#6b7785)}" +
            ".nkg .nk-boc{flex:1;min-height:413px;overflow:auto;margin:0 14px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px}" +
            ".nkg .nk-bang{width:100%;border-collapse:collapse;font-size:12.5px}.nkg .nk-bang th{position:sticky;top:0;z-index:1;background:var(--bg-card,#fff);text-align:left;padding:8px;border-bottom:1px solid var(--border-color,#e2e7ee);white-space:nowrap;font-weight:600}" +
            ".nkg .nk-bang td{text-align:left;padding:7px 8px;border-bottom:1px solid var(--border-color,#eef1f5);vertical-align:top}.nkg .nk-bang td.so{text-align:right;white-space:nowrap}.nkg .nk-ng{white-space:nowrap}" +
            ".nkg .nk-ten b{display:block;white-space:nowrap}.nkg .nk-ten small,.nkg .nk-luot small{display:block;color:var(--text-muted,#6b7785)}.nkg .nk-luot{min-width:220px}.nkg .nk-mo{color:var(--text-muted,#9aa5b4)}" +
            ".nkg .sb-tt{margin:0 4px 3px 0}.nkg .chan{padding:10px 14px}" +
            "@media (max-width:767.98px){.nkg .nk-loc>label:not(.nk-q){flex:1 1 calc(50% - 8px)}.nkg .nk-loc select,.nkg .nk-loc input{width:100%}.nkg .nk-xuat{flex:1 1 100%}.nkg .nk-boc{margin:0 10px}}";
        document.head.appendChild(c);
    }
    /* Đợt 9: GIỜ SAI — giờ ra ≤ giờ vào, hoặc ra khác ngày vào mà không phải ca qua đêm (90 ngày) → sửa tại chỗ bằng «Sửa giờ» (lý do + lịch sử). */
    function moGioSai(sauDong) {
        var k = khungNoi("Giờ chấm công sai (90 ngày)", "fa-exclamation-triangle", sauDong);
        var tai = function () {
            api("ctytd-giosai", {}).then(function (ds) {
                if (!k.nen.isConnected) return;
                ds = ds || [];
                k.than.innerHTML = "<div style='padding:12px 14px 4px;font-size:12.5px;color:var(--font-color,#7a869c)'>Giờ ra trước giờ vào, hoặc giờ ra sang ngày khác mà người đó không làm ca qua đêm — thường do máy / điện thoại lệch giờ. Bấm «Sửa giờ» (ghi lý do, có lịch sử + phục hồi).</div>" +
                    "<div class='ds'>" + (ds.length ? ds.map(function (x, i) {
                        return "<div class='dong'><div class='nd'><b>" + esc(x.HoTen) + " · " + esc(ngVN(x.Ngay)) + "</b><small>" + esc(x.PhongBan || "") + (x.TenCa ? " · " + esc(x.TenCa) : "") + " · vào " + esc(x.GioVao.slice(11)) + (x.GioVao.slice(0, 10) !== x.Ngay ? " (" + esc(ngVN(x.GioVao)) + ")" : "") +
                            " · ra " + esc(x.GioRa.slice(11)) + (x.GioRa.slice(0, 10) !== x.Ngay ? " (" + esc(ngVN(x.GioRa)) + ")" : "") + "</small></div><span class='tt do'>" + (x.Loai === "RA_TRUOC" ? "Ra trước vào" : "Ra khác ngày") + "</span>" +
                            "<button type='button' class='cn-nut' data-gsl='" + i + "'>Lượt chấm</button><button type='button' class='cn-nut chinh' data-gs='" + i + "'><i class='fa fa-user-clock' aria-hidden='true'></i> Sửa giờ</button></div>";
                    }).join("") : "<div class='rong-tb'>Không có dữ liệu — không có giờ chấm công sai.</div>") + "</div>" +
                    "<div class='chan'><button type='button' class='cn-nut gs-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
                k.than.querySelector(".gs-dong").onclick = k.dong;
                k.than.querySelectorAll("[data-gsl]").forEach(function (b) { b.onclick = function () { var x = ds[+b.dataset.gsl]; moLuot(x.TkId, x.Ngay, x.HoTen); }; });
                k.than.querySelectorAll("[data-gs]").forEach(function (b) {
                    b.onclick = function () { var x = ds[+b.dataset.gs]; suaGio({ TkId: x.TkId, HoTen: x.HoTen, CoSua: 1, GioVao: x.GioVao.slice(11), GioRa: x.GioRa.slice(11) }, x.Ngay, function () { k.doi = true; tai(); }); };
                });
            }, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
        };
        tai();
    }
    /* Đợt 9: LỊCH CA TUẦN theo người (ca gán / đổi ca đã duyệt, đổi ca đang chờ, nghỉ phép, ngày nghỉ) — xem theo tuần, lọc phòng ban, xuất Excel (CSV UTF-8). */
    function moLichCa() {
        var k = khungNoi("Lịch ca tuần", "fa-calendar-week"), st = { tu: homNay(), pb: "" }, r0 = null;
        k.nen.querySelector(".cndc").style.width = "min(1100px,100%)";
        var THU7 = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
        var cong = function (d, n) { var t = new Date(d + "T00:00:00"); t.setDate(t.getDate() + n); return t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2) + "-" + ("0" + t.getDate()).slice(-2); };
        var oCa = function (y) { return y.NghiPhep ? "Nghỉ phép" : y.KyHieu || y.TenCa || ""; };
        var ve = function (r) {
            r0 = r; var ngs = r.Ngay || [], ds = r.Ds || [], pbs = [];
            ds.forEach(function (x) { if (pbs.indexOf(x.PhongBan) < 0) pbs.push(x.PhongBan); });
            var dsL = st.pb ? ds.filter(function (x) { return x.PhongBan === st.pb; }) : ds, dc = {}; (r.DoiCa || []).forEach(function (x) { dc[x.TrangThai] = x.So; });
            k.than.innerHTML = "<div class='form cc5'>" +
                    "<button type='button' class='cn-nut lc-truoc' aria-label='Tuần trước' title='Tuần trước'><i class='fa fa-chevron-left' aria-hidden='true'></i></button>" +
                    "<b style='white-space:nowrap'>" + esc(ngVN(r.Tu)) + " – " + esc(ngVN(r.Den)) + "</b>" +
                    "<select class='lc-pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban (" + ds.length + " người)</option>" + pbs.map(function (p) { return "<option" + (p === st.pb ? " selected" : "") + ">" + esc(p) + "</option>"; }).join("") + "</select>" +
                    "<button type='button' class='cn-nut lc-sau' aria-label='Tuần sau' title='Tuần sau'><i class='fa fa-chevron-right' aria-hidden='true'></i></button>" +
                    "<button type='button' class='cn-nut lc-xuat'><i class='fa fa-file-excel' aria-hidden='true'></i> Xuất Excel</button></div>" +
                "<div style='padding:0 14px 6px;font-size:12.5px;color:var(--font-color,#7a869c)'>" + (r.Ca || []).map(function (c) { return "<b>" + esc(c.KyHieu || c.TenCa) + "</b> " + esc(c.TenCa) + " " + esc(c.Bd + "–" + c.Kt) + (c.QuaDem ? " (qua đêm)" : ""); }).join(" · ") +
                    " · ô trống = ca mặc định · <span style='color:var(--primary-color)'>xanh</span> = đổi ca đã duyệt" + (dc.DUYET || dc.CHO || dc.CHO_DT ? " · tuần này: " + (dc.DUYET || 0) + " đổi ca đã duyệt, " + ((dc.CHO || 0) + (dc.CHO_DT || 0)) + " đang chờ" : "") + "</div>" +
                "<div style='overflow:auto'><table><thead><tr><th>Nhân viên</th>" + ngs.map(function (n, i) { return "<th style='text-align:center" + (n.HeSo === 0 ? ";color:var(--color-danger-text,#c0392b)" : "") + "' title='" + esc(n.TenNghi || "") + "'>" + THU7[i] + "<br><small>" + esc(n.Ngay.slice(8) + "/" + n.Ngay.slice(5, 7)) + "</small></th>"; }).join("") + "</tr></thead><tbody>" +
                (dsL.length ? dsL.map(function (x) {
                    return "<tr><td style='min-width:190px;white-space:nowrap'><b>" + esc(x.HoTen) + "</b><br><small>" + esc(x.PhongBan) + "</small></td>" + (x.Ngay || []).map(function (y, i) {
                        var nghi = ngs[i] && ngs[i].HeSo === 0;
                        return "<td style='text-align:center" + (nghi ? ";background:var(--bg-color,#f5f7fa)" : "") + (y.Nguon === "DOI" ? ";color:var(--primary-color);font-weight:600" : "") + "' title='" + esc((y.TenCa ? y.TenCa + " " + (y.Bd || "") + "–" + (y.Kt || "") : "Ca mặc định") + (y.Nguon === "DOI" ? " · đổi ca đã duyệt" : "") + (y.DoiCho ? " · đổi ca đang chờ" : "") + (y.NghiPhep ? " · nghỉ phép đã duyệt" : "")) + "'>" +
                            esc(oCa(y)) + (y.DoiCho ? " <span class='hn-nhan cam' style='font-size:11px'>chờ</span>" : "") + "</td>";
                    }).join("") + "</tr>";
                }).join("") : "<tr><td colspan='8' class='rong-tb'>Không có dữ liệu.</td></tr>") + "</tbody></table></div>" +
                "<div class='chan'><button type='button' class='cn-nut lc-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            var q = function (c) { return k.than.querySelector(c); };
            q(".lc-dong").onclick = k.dong;
            q(".lc-truoc").onclick = function () { st.tu = cong(r.Tu, -7); tai(); };
            q(".lc-sau").onclick = function () { st.tu = cong(r.Tu, 7); tai(); };
            q(".lc-pb").onchange = function () { st.pb = this.value; ve(r0); };
            q(".lc-xuat").onclick = function () {
                var dong = [["Nhân viên", "Phòng ban"].concat(ngs.map(function (n, i) { return THU7[i] + " " + ngVN(n.Ngay); }))].concat(dsL.map(function (x) {
                    return [x.HoTen, x.PhongBan].concat((x.Ngay || []).map(function (y) { return (y.TenCa ? y.TenCa + " " + (y.Bd || "") + "-" + (y.Kt || "") : "Ca mặc định") + (y.Nguon === "DOI" ? " (đổi ca)" : "") + (y.DoiCho ? " (đổi ca chờ)" : "") + (y.NghiPhep ? " (nghỉ phép)" : ""); }));
                }));
                var csv = "﻿" + dong.map(function (d) { return d.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? "\"" + v.replace(/"/g, "\"\"") + "\"" : v; }).join(","); }).join("\r\n");
                var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" })); a.download = "LichCa_" + r.Tu + "_" + r.Den + ".csv";
                document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
            };
        };
        var tai = function () {
            k.than.innerHTML = "<div class='rong-tb'>Đang tải…</div>";
            api("ctytd-lichca", { Tu: st.tu }).then(function (r) { if (k.nen.isConnected) ve(r); }, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
        };
        tai();
    }
    /* 10/12/2026 Đợt 10: BÁO CÁO TĂNG CA & NGHỈ BÙ theo tháng (ctytd-bc-otnb, chỉ đọc) — tăng ca theo luồng QLCV (đã duyệt / chờ), ngày lệch chấm công,
       ngày nghỉ đi làm, nghỉ bù đã chọn / đã nghỉ / chờ duyệt / còn trong năm. Lọc phòng ban, xuất Excel; ✕ / Esc / bấm nền. */
    function moBcOtNb(thang) {
        var k = khungNoi("Tăng ca & nghỉ bù theo tháng", "fa-business-time"), st = { th: thang || homNay().slice(0, 7), pb: "", tat: false }, r0 = null;
        k.nen.querySelector(".cndc").style.width = "min(1100px,100%)";
        var gio = function (v) { v = +v || 0; return v ? String(Math.round(v * 100) / 100).replace(".", ",") : "–"; };
        var dich = function (t, n) { var d = new Date(+t.slice(0, 4), +t.slice(5, 7) - 1 + n, 1); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2); };
        var COT = [["OtDuyet", "Tăng ca đã duyệt (giờ)"], ["OtCho", "Tăng ca chờ duyệt (giờ)"], ["NgayLech", "Ngày tăng ca lệch chấm công"], ["NgayNghiLam", "Ngày nghỉ đi làm"],
                   ["GioNghiLam", "Giờ có mặt ngày nghỉ"], ["NbChon", "Nghỉ bù đã chọn (giờ)"], ["NbDaNghi", "Nghỉ bù đã nghỉ (giờ)"], ["NbCho", "Nghỉ bù chờ duyệt (giờ)"], ["NbConLai", "Nghỉ bù còn trong năm (giờ)"]];
        var gt = function (x, c) { return c === "OtCho" ? (+x.OtChoCon || 0) + (+x.OtChoHt || 0) : x[c]; };
        /* 10/12/2026 Đợt 10b (chủ dự án «Hiện người duyệt giờ trong báo cáo tăng ca»): người duyệt việc con OT (+ giờ) · người duyệt hoàn thành việc chính ·
           phần chờ → người quản lý trực tiếp; người duyệt khác quản lý trực tiếp hiện nay thì ghi chú (không chặn). */
        var soVi = function (s) { return String(s || "").replace(/(\d)\.0 g\)/g, "$1 g)").replace(/(\d)\.(\d) g\)/g, "$1,$2 g)"); };
        var duyet = function (x) {
            x = Object.assign({}, x, { DuyetCon: soVi(x.DuyetCon) });
            var cho = (+x.OtChoCon || 0) + (+x.OtChoHt || 0), d = [];
            var cungNguoi = x.DuyetCon && x.DuyetHt && x.DuyetHt.split(", ").every(function (n) { return x.DuyetCon.indexOf(n) >= 0; });
            if (cungNguoi) d.push(x.DuyetCon);   // một người duyệt cả việc con lẫn hoàn thành → ghi gọn
            else { if (x.DuyetCon) d.push("Việc con: " + x.DuyetCon); if (x.DuyetHt) d.push("Hoàn thành: " + x.DuyetHt); }
            if (cho > 0) d.push("Chờ: " + (x.QuanLy || "quản lý trực tiếp"));
            var khac = x.QuanLy && (x.DuyetCon || x.DuyetHt) && (x.DuyetCon || "").indexOf(x.QuanLy) < 0 && (x.DuyetHt || "").indexOf(x.QuanLy) < 0;
            return { txt: d.join(" · "), khac: khac ? "Quản lý trực tiếp hiện nay: " + x.QuanLy : "" };
        };
        var ve = function (r) {
            r0 = r; var ds = (r.Ds || []).filter(function (x) { return !st.pb || x.PhongBan === st.pb; }), t = r.Tong || {};
            var the = function (nhan, v, tde) { return "<div style='flex:1 1 110px;min-width:0;border:1px solid var(--border-color,#e3e7ee);border-radius:10px;padding:8px 10px' title='" + esc(tde) + "'><small style='color:var(--font-color,#7a869c)'>" + esc(nhan) + "</small><div style='font-size:18px;font-weight:700'>" + v + "</div></div>"; };
            k.than.innerHTML = "<div class='form cc5'>" +
                    "<button type='button' class='cn-nut ob-truoc' aria-label='Tháng trước' title='Tháng trước'><i class='fa fa-chevron-left' aria-hidden='true'></i></button>" +
                    "<b style='white-space:nowrap'>Tháng " + esc(r.Thang.slice(5) + "/" + r.Thang.slice(0, 4)) + "</b>" +
                    "<select class='ob-pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option>" + (r.PhongBan || []).map(function (p) { return "<option" + (p.Ten === st.pb ? " selected" : "") + ">" + esc(p.Ten) + "</option>"; }).join("") + "</select>" +
                    "<button type='button' class='cn-nut ob-sau' aria-label='Tháng sau' title='Tháng sau'" + (r.Thang >= homNay().slice(0, 7) ? " disabled" : "") + "><i class='fa fa-chevron-right' aria-hidden='true'></i></button>" +
                    "<button type='button' class='cn-nut ob-xuat'" + (ds.length ? "" : " disabled") + "><i class='fa fa-file-excel' aria-hidden='true'></i> Xuất Excel</button></div>" +
                "<div style='display:flex;flex-wrap:wrap;gap:8px;padding:0 14px 8px'>" +
                    the("Tăng ca đã duyệt", gio(t.OtDuyet), "Việc con OT đã duyệt và việc chính đã hoàn thành (cùng số Sổ lương)") +
                    the("Tăng ca chờ duyệt", gio(t.OtCho), "Việc con OT chưa duyệt hoặc việc chính chưa duyệt hoàn thành") +
                    the("Ngày lệch chấm công", t.NgayLech || "–", "Ngày khai tăng ca nhưng không chấm công / vượt giờ có mặt — xem ở Duyệt việc con") +
                    the("Ngày nghỉ đi làm", t.NgayNghiLam || "–", "Thứ 7 / Chủ nhật / lễ theo lịch có chấm công") +
                    the("Nghỉ bù đã chọn", gio(t.NbChon), "Giờ nghỉ bù nhân viên chọn cho ngày làm trong tháng") +
                    the("Nghỉ bù còn (năm)", gio(t.NbConLai), "Quỹ nghỉ bù còn trong năm (trừ đơn đã duyệt và đang chờ)") + "</div>" +
                "<label style='display:flex;gap:6px;align-items:center;padding:0 14px 6px;font-size:13px'><input type='checkbox' class='ob-tat'" + (st.tat ? " checked" : "") + "> Hiện cả người không có tăng ca / nghỉ bù</label>" +
                (ds.length ? "<div style='overflow:auto'><table><thead><tr><th style='min-width:190px;text-align:left'>Nhân viên</th>" + COT.map(function (c, i) { return "<th style='text-align:right;min-width:96px'>" + esc(c[1]) + "</th>" + (i === 1 ? "<th style='min-width:200px;text-align:left'>Người duyệt</th>" : ""); }).join("") + "</tr></thead><tbody>" +
                (ds.length ? ds.map(function (x) {
                    var u = duyet(x);
                    return "<tr><td style='min-width:190px;white-space:nowrap'><b>" + esc(x.HoTen) + "</b><br><small>" + esc(x.PhongBan) + "</small></td>" + COT.map(function (c, i) {
                        var v = gt(x, c[0]), lech = c[0] === "NgayLech" && v > 0;
                        return "<td style='text-align:right" + (lech ? ";color:var(--color-warning-text,#c77700);font-weight:700" : "") + "'>" + (/^Ngay/.test(c[0]) ? (v || "–") : gio(v)) + "</td>" +
                            (i === 1 ? "<td style='min-width:200px;font-size:12.5px;line-height:1.35'>" + (u.txt ? esc(u.txt) : "–") +
                                (u.khac ? "<br><small style='color:var(--color-warning-text,#c77700)'>" + esc(u.khac) + "</small>" : "") + "</td>" : "");
                    }).join("") + "</tr>";
                }).join("") : "") + "</tbody></table></div>" : "<div class='rong-tb' style='text-align:center;padding:40px 10px'>Không có dữ liệu.</div>") +
                "<div style='padding:6px 14px;font-size:12.5px;color:var(--font-color,#7a869c)'>Chọn một: một ngày nghỉ đi làm hoặc tính tăng ca (khai việc con OT, duyệt ở Quản lý công việc), hoặc chọn nghỉ bù (Công của tôi). Báo cáo chỉ đọc, không đổi Sổ lương.</div>" +
                "<div class='chan'><button type='button' class='cn-nut ob-dong'><i class='fa fa-times' aria-hidden='true'></i> Đóng</button></div>";
            var q = function (c) { return k.than.querySelector(c); };
            q(".ob-dong").onclick = k.dong;
            q(".ob-truoc").onclick = function () { st.th = dich(r.Thang, -1); tai(); };
            q(".ob-sau").onclick = function () { st.th = dich(r.Thang, 1); tai(); };
            q(".ob-pb").onchange = function () { st.pb = this.value; ve(r0); };
            q(".ob-tat").onchange = function () { st.tat = this.checked; tai(); };
            q(".ob-xuat").onclick = function () {
                var dong = [["Nhân viên", "Phòng ban"].concat(COT.map(function (c) { return c[1]; }), ["Người duyệt việc con", "Người duyệt hoàn thành", "Quản lý trực tiếp"])].concat(ds.map(function (x) { return [x.HoTen, x.PhongBan].concat(COT.map(function (c) { return String(+gt(x, c[0]) || 0).replace(".", ","); }), [soVi(x.DuyetCon), x.DuyetHt || "", x.QuanLy || ""]); }));
                var csv = "﻿" + dong.map(function (d) { return d.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? "\"" + v.replace(/"/g, "\"\"") + "\"" : v; }).join(","); }).join("\r\n");
                var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" })); a.download = "TangCa_NghiBu_" + r.Thang + ".csv";
                document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
            };
        };
        var tai = function () {
            k.than.innerHTML = "<div class='rong-tb'>Đang tải…</div>";
            api("ctytd-bc-otnb", { Thang: st.th, TatCa: st.tat ? 1 : 0 }).then(function (r) { if (k.nen.isConnected) ve(r); }, function (m) { if (k.nen.isConnected) k.than.innerHTML = "<div class='rong-tb'>" + esc(m) + "</div>"; });
        };
        tai();
    }
    function bangCong(host) {
        if (!host) return; css();
        cssBc();   // 10/12/2026: CSS bảng tháng dùng chung với bảng điểm danh người lao động (ddBang)
        var st4 = { thang: homNay().slice(0, 7), d: null, chon: {}, che: "cong", cp: null, chiCb: false, tim: "" };
        try { var thq = new URLSearchParams(location.search).get("thang"); if (/^\d{4}-\d{2}$/.test(thq || "") && thq <= homNay().slice(0, 7)) st4.thang = thq; } catch (z) { }   // 10/12 Đợt 7: chuông khiếu nại → &thang=yyyy-mm
        var THU = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
        function ve() {
            var d = st4.d, ds = d.Ds || [], soNgay = new Date(+st4.thang.slice(0, 4), +st4.thang.slice(5, 7), 0).getDate();
            var t0 = (new Date(+st4.thang.slice(0, 4), +st4.thang.slice(5, 7) - 1, 1).getDay() + 6) % 7;
            var tg = { n: ds.length, cong: 0, gio: 0, muon: 0, tr: 0, v: 0, cho: 0, lech: 0 };
            ds.forEach(function (x) { tg.cong += x.NgayCong; tg.gio += x.GioCong; tg.muon += x.SoMuon; tg.tr += x.ThieuRa; tg.v += x.Vang; if (x.TrangThai < 3) tg.cho++; if (x.LechSauChot) tg.lech++; });
            var nut = d.LaCeo ? "Chốt (khoá)" : d.LaKeToan ? "Kế toán duyệt" : "Trưởng phòng duyệt";
            // 10/12/2026: thiếu chấm công tại công ty → trừ điểm tháng (bcxn-ds); mục thang điểm THIEU_CHAMCONG chưa có / điểm 0 → ẩn
            var xn = st4.xn && st4.xn.Thang === st4.thang ? st4.xn : null, xnBat = !!(xn && +xn.DiemMoiNgay > 0), xnNg = {};
            if (xnBat) (xn.Ds || []).forEach(function (y) { var m2 = {}; (y.Ngay || []).forEach(function (o) { m2[o.n] = o.t; }); xnNg[y.TkId] = { x: y, n: m2 }; });
            var nhom = {}, thu = []; ds.forEach(function (x) { var k = x.PhongBan || "Chưa có phòng ban"; if (!nhom[k]) { nhom[k] = []; thu.push(k); } nhom[k].push(x); });
            var dau = "<tr><th class='ten'><label><input type='checkbox' class='bc-het' aria-label='Chọn tất cả'> Nhân viên</label></th>";
            for (var i = 1; i <= soNgay; i++) { var w = (t0 + i - 1) % 7; dau += "<th class='" + (w === 6 ? "bc-cn" : "") + "'>" + i + "<br><span style='font-weight:400'>" + THU[w] + "</span></th>"; }
            dau += "<th>Công /<br>chuẩn</th><th>Giờ</th><th>OT</th><th>Muộn</th><th>Thiếu<br>ra</th><th>Vắng</th><th>NP</th><th>Tại<br>nhà</th><th>Công<br>tác</th>" + (xnBat ? "<th title='Thiếu chấm công tại công ty trừ điểm tháng (đã xác nhận)'>Trừ<br>điểm</th>" : "") + "<th>Trạng thái</th></tr>";
            var than = thu.map(function (k) {
                return "<tr class='nhom'><td class='ten' colspan='1'>" + esc(k) + " · " + nhom[k].length + "</td><td colspan='" + (soNgay + (xnBat ? 11 : 10)) + "'></td></tr>" + nhom[k].map(function (x) {
                    var xt = xnNg[x.TkId] || { x: null, n: {} };
                    var khoa = x.TrangThai === 3 || (x.LaToi && !d.LaCeo), ng = {}; (x.Ngay || []).forEach(function (o) { ng[o.n] = o; });
                    var r = "<tr><td class='ten'><label><input type='checkbox' data-chon='" + esc(x.TkId) + "'" + (st4.chon[x.TkId] ? " checked" : "") + (x.TrangThai === 3 && !d.LaCeo ? " disabled" : "") + "> " + esc(x.HoTen) + "</label><small>" + esc(x.PhongBan || "") + "</small></td>";
                    for (var i = 1; i <= soNgay; i++) {
                        var o = ng[i] || {}, m = BC_MA[o.m], w = (t0 + i - 1) % 7;
                        r += "<td class='o" + (m ? " " + m[0] : "") + (w >= 5 ? " cnn" : "") + (o.s ? " s" : "") + (o.mu ? " mu" : "") + (o.ol ? " otl" : "") + (khoa ? " k" : "") + (i in xt.n ? (xt.n[i] ? " tru" : " chotru") : "") + "' data-tk='" + esc(x.TkId) + "' data-n='" + i + "' data-sbtip='" + esc(tipNgay(o, m ? m[1] : "—", st4.thang + "-" + ("0" + i).slice(-2), [o.ot ? "Tăng ca khai " + o.ot + " giờ" + (o.ol === "K" ? " — KHÔNG có chấm công ngày này" : o.ol === "V" ? " — vượt giờ có mặt ngoài ca" : "") : "", i in xt.n ? (xt.n[i] ? "TRỪ " + xn.DiemMoiNgay + " điểm tháng (thiếu chấm công) — có đi làm thì bấm, chọn X" : "Chờ trưởng phòng xác nhận (chưa trừ điểm)") : ""])) + "'>" + esc(o.m || "") +
                            gioO(o, x.TkId, i) + "</td>";   // 10/12: hiện luôn giờ vào / ra trong ô (thiếu giờ ở ngày có làm → giờ ca mặc định, chữ nghiêng)
                    }
                    return r + "<td class='so'>" + x.NgayCong + "/" + x.CongChuan + "</td><td class='so'>" + x.GioCong + "</td><td class='so'>" + (x.GioOT || "") + (x.OtKhai > 0 ? "<span class='otk" + (x.OtLech ? " lech" : "") + "' title='Tăng ca khai trong công việc (cùng số Sổ lương)" + (x.OtLech ? " · " + x.OtLech + " ngày lệch chấm công" : "") + "'>khai " + (+x.OtKhai) + (x.OtLech ? " ⚠" : "") + "</span>" : "") +
                        ((+x.OtChoCon || 0) + (+x.OtChoHt || 0) > 0 ? "<span class='otk lech' title='Tăng ca chưa duyệt xong trong Quản lý công việc: " + (+x.OtChoCon || 0) + " giờ chờ duyệt việc con · " + (+x.OtChoHt || 0) + " giờ chờ duyệt hoàn thành (Sổ lương chưa tính)" + (x.OtDuyet > 0 ? " · đã duyệt " + (+x.OtDuyet) + " giờ" : "") + "'>chờ " + ((+x.OtChoCon || 0) + (+x.OtChoHt || 0)) + "</span>" : "") + "</td><td class='so" + (x.SoMuon ? " cam" : "") + "'>" + (x.SoMuon ? x.SoMuon + " (" + x.PhutMuon + "′)" : "") + "</td>" +
                        "<td class='so" + (x.ThieuRa ? " cam" : "") + "'>" + (x.ThieuRa || "") + "</td><td class='so" + (x.Vang ? " do" : "") + "'>" + (x.Vang || "") + "</td><td class='so'" + (x.PhepConLai != null ? " title='Phép năm còn lại: " + esc(gioNgay(x.PhepConLai)) + "'" : "") + ">" + (x.NghiPhep || "") + (x.PhepConLai != null ? "<span class='otk" + (x.PhepConLai < 0 ? " lech" : "") + "'>còn " + (Math.round(x.PhepConLai / 8 * 10) / 10).toLocaleString("vi-VN") + "</span>" : "") + "</td><td class='so'>" + (x.LamTaiNha || "") + "</td><td class='so'>" + (x.CongTac || "") + "</td>" +
                        (xnBat ? "<td class='so" + (xt.x && xt.x.DiemTru > 0 ? " do" : "") + "' title='" + esc(xt.x ? xt.x.SoV + " ngày không chấm · " + xt.x.SoTR + " ngày thiếu giờ ra · tính " + xt.x.SoTinh + " ngày · " + ({ TP: "trưởng phòng đã duyệt", TUDONG: "tự xác nhận theo dữ liệu", CHUA: "chờ trưởng phòng xác nhận" }[xt.x.XacNhan] || "") : "Đủ chấm công") + "'>" +
                            (xt.x ? (xt.x.DiemTru > 0 ? "−" + (+xt.x.DiemTru).toLocaleString("vi-VN") : xt.x.XacNhan === "CHUA" ? "<span style='color:var(--font-color,#7a869c);font-weight:400'>chờ</span>" : "") : "") + "</td>" : "") +
                        "<td class='tt t" + x.TrangThai + (x.LechSauChot ? " lech" : "") + "' title='" + esc([x.NguoiDuyet1 && "TP: " + x.NguoiDuyet1, x.NguoiDuyet2 && "KT: " + x.NguoiDuyet2, x.NguoiChot && "Chốt: " + x.NguoiChot].filter(Boolean).join(" · ")) + "'>" + BC_TT[x.TrangThai] + (x.LechSauChot ? " · số gốc đã đổi" : "") + nvXnHtml(x) + "</td></tr>";
                }).join("");
            }).join("");
            var soChon = Object.keys(st4.chon).length;
            host.innerHTML = "<div class='cnbc'><div class='bc-dau'><b><i class='fa fa-table' style='color:var(--primary-color)' aria-hidden='true'></i> Bảng công tháng " + esc(st4.thang.slice(5) + "/" + st4.thang.slice(0, 4)) + "</b>" +
                cheHtml() + "<input type='month' class='bc-thang' value='" + esc(st4.thang) + "' max='" + homNay().slice(0, 7) + "' aria-label='Tháng'>" +
                "<button type='button' class='cn-nut bc-tai' title='Tổng hợp lại từ chấm công'><i class='fas fa-sync-alt'></i> Tổng hợp lại</button>" +
                "<button type='button' class='cn-nut bc-xuat'><i class='fa fa-file-excel'></i> Xuất Excel</button>" +
                "<button type='button' class='cn-nut bc-ca' title='Gán ca làm việc theo người (danh mục ca chung với chấm công dự án)'><i class='fa fa-user-clock' aria-hidden='true'></i> Ca làm việc</button>" +
                "<button type='button' class='cn-nut bc-lichca' title='Lịch ca tuần theo người — xem theo tuần, lọc phòng ban, xuất Excel'><i class='fa fa-calendar-week' aria-hidden='true'></i> Lịch ca tuần</button>" +   // 10/12 Đợt 9
                "<button type='button' class='cn-nut bc-giosai' title='Giờ ra trước giờ vào / sang ngày khác (không phải ca qua đêm) — sửa tại chỗ'><i class='fa fa-exclamation-triangle' aria-hidden='true'></i> Giờ sai</button>" +
                (st4.nkg ? "<button type='button' class='cn-nut bc-nkg' title='Nhật ký chấm công gốc: từng lượt quẹt, phương thức, tổng giờ, tăng ca, đơn và trạng thái duyệt — nhân sự / kế toán'><i class='fa fa-stream' aria-hidden='true'></i> Nhật ký gốc</button>" : "") +   // 14/12 Đợt 4
                "<button type='button' class='cn-nut bc-otnb' title='Tăng ca & nghỉ bù theo tháng — theo người, lọc phòng ban, xuất Excel'><i class='fa fa-business-time' aria-hidden='true'></i> Tăng ca & nghỉ bù</button>" +   // 10/12 Đợt 10
                "<button type='button' class='cn-nut bc-doica' title='Đề nghị đổi ca của nhân viên — duyệt / từ chối'><i class='fa fa-exchange-alt' aria-hidden='true'></i> Đổi ca" + (d.DoiCaCho ? " <span class='hn-nhan cam'>" + d.DoiCaCho + " chờ duyệt</span>" : "") + "</button>" +   // 10/12 Đợt 8   // 10/12 Đợt 7
                (d.LaCeo ? "<button type='button' class='cn-nut bc-mo'" + (soChon ? "" : " disabled") + "><i class='fa fa-lock-open'></i> Mở khoá</button>" : "") +
                "<button type='button' class='cn-nut chinh bc-chot'" + (soChon ? "" : " disabled") + "><i class='fa fa-check-double'></i> " + nut + (soChon ? " (" + soChon + ")" : "") + "</button></div>" +
                hanHtml(ds) + xnHtml(xn, xnBat) + knHtml(ds) +
                "<div class='bc-tong'><div><b>" + tg.n + "</b><span>Nhân viên</span></div><div><b>" + (tg.n ? (tg.cong / tg.n).toFixed(1) : 0) + "</b><span>Công TB / người · chuẩn " + (d.CongChuan || 0) + "</span></div><div><b>" + Math.round(tg.gio) + "</b><span>Tổng giờ công</span></div>" +
                "<div class='cam'><b>" + tg.muon + "</b><span>Lần đi muộn</span></div><div class='cam'><b>" + tg.tr + "</b><span>Ngày thiếu giờ ra</span></div><div class='do'><b>" + tg.v + "</b><span>Ngày vắng</span></div>" +
                "<div" + (tg.cho ? " class='cam'" : "") + "><b>" + tg.cho + "</b><span>Chưa chốt</span></div>" + (tg.lech ? "<div class='do'><b>" + tg.lech + "</b><span>Chốt rồi nhưng số gốc đổi</span></div>" : "") + "</div>" +
                "<div class='bc-khung'><table><thead>" + dau + "</thead><tbody>" + (than || "<tr><td class='ten' colspan='" + (soNgay + (xnBat ? 12 : 11)) + "' style='padding:40px;text-align:center'>Chưa có dữ liệu.</td></tr>") + "</tbody></table></div>" +
                "<div class='bc-chu'>" + Object.keys(BC_MA).map(function (k) { return "<span><i class='o " + BC_MA[k][0] + "' style='display:inline'>" + k + "</i> " + BC_MA[k][1] + "</span>"; }).join("") +
                (xnBat ? "<span><i class='o do tru' style='display:inline-block;width:auto;min-width:0;height:auto;padding:0 4px'>V</i> viền đỏ = trừ điểm tháng</span><span><i class='o do chotru' style='display:inline-block;width:auto;min-width:0;height:auto;padding:0 4px'>V</i> viền xám = chờ xác nhận</span>" : "") +
                "<span>● chấm xanh = đã sửa tay</span><span>gạch cam dưới = đi muộn</span><span>Bấm một ô để sửa (có lý do). Chốt 3 cấp: trưởng phòng → kế toán → ceo (khoá).</span></div>" +
                ((d.NhatKy || []).length ? "<details><summary>Nhật ký thao tác (" + d.NhatKy.length + ")</summary><ul>" + d.NhatKy.map(function (l) { return "<li>" + esc(l.Luc) + " · " + esc(l.Nguoi) + " · " + esc(l.HanhDong) + (l.HoTen ? " · " + esc(l.HoTen) : "") + " — " + esc(l.NoiDung || "") + "</li>"; }).join("") + "</ul></details>" : "") + "</div>";
            gan();
            var tdx = host.querySelector(".bc-xn-tudong"); if (tdx) tdx.onchange = function () {
                var on = tdx.checked; tdx.disabled = true;
                api("bcxn-tudong", { Thang: st4.thang, Bat: on }).then(function (r) { st4.xn = r; thongBao(on ? "Đã bật tự xác nhận theo dữ liệu chấm công cho cấp dưới." : "Đã tắt tự xác nhận — ngày thiếu chấm công của cấp dưới chờ bạn duyệt bảng công mới trừ điểm."); ve(); },
                    function (m) { tdx.disabled = false; tdx.checked = !on; thongBao(m, true); });
            };
            if (window.vhnLapDay) setTimeout(window.vhnLapDay, 30);
        }
        /* 10/12/2026 — thiếu chấm công tại công ty → trừ điểm tháng (thieu_chamcong_tru_diem_10-12.sql): chỉ trừ ngày ĐÃ XÁC NHẬN —
           trưởng phòng duyệt bảng công tháng, hoặc tự xác nhận theo dữ liệu (mặc định bật; trưởng phòng tắt cho cấp dưới của mình).
           Có đi làm thật (tháng cũ chưa chấm đủ) → bấm ô ngày, chọn «X — Đủ công» + lý do → không trừ. */
        /* 10/12 Đợt 7: nhân viên xác nhận bảng công — trạng thái dưới cột Trạng thái; khiếu nại chưa xử lý bấm để trả lời (duyệt / chốt bỏ qua người đó) */
        var NV_XN = { CHO: ["", "NV: chờ xác nhận"], TUDONG: ["", "NV: quá hạn = đồng ý"], DONGY: ["ok", "NV: đã đồng ý"], DOI: ["cam", "NV: số đổi sau đồng ý"], KHIEUNAI: ["do", "NV khiếu nại — trả lời"], DAXULY: ["cam", "NV: đã trả lời KN"] };
        function nvXnHtml(x) {
            var t = NV_XN[x.NvXn]; if (!t) return "";
            var tip = (x.NvNoiDung ? "Khiếu nại: " + x.NvNoiDung : "") + (x.NvTraLoi ? (x.NvNoiDung ? " · " : "") + "Trả lời (" + (x.NvNguoiXuLy || "") + "): " + x.NvTraLoi : "");
            return x.NvXn === "KHIEUNAI" ? "<button type='button' class='nvxn do' data-kn='" + esc(x.TkId) + "' title='" + esc(tip) + "'>" + t[1] + "</button>" : "<span class='nvxn " + t[0] + "' title='" + esc(tip) + "'>" + t[1] + "</span>";
        }
        function knHtml(ds) {
            var n = ds.filter(function (x) { return x.NvXn === "KHIEUNAI"; }).length, cho = ds.filter(function (x) { return x.NvXn === "CHO"; }).length;
            if (!n && !cho) return "";
            return "<div class='bc-han" + (n ? " do" : "") + "' role='note'><i class='fas fa-file-signature' aria-hidden='true'></i> <span style='flex:1'>" +
                (n ? "<b>" + n + "</b> nhân viên khiếu nại bảng công chưa được trả lời — bấm «NV khiếu nại — trả lời» ở cột Trạng thái; duyệt / chốt sẽ bỏ qua người đó đến khi trả lời. " : "") +
                (cho ? "<b>" + cho + "</b> người chưa xác nhận" + (st4.d && st4.d.HanXacNhan ? " (hạn " + st4.d.HanXacNhan.slice(8) + "/" + st4.d.HanXacNhan.slice(5, 7) + ", quá hạn = đồng ý)" : "") + "." : "") + "</span></div>";
        }
        function xnHtml(xn, xnBat) {
            if (!xnBat) return "";
            var tong = 0, nguoi = 0, cho = 0; (xn.Ds || []).forEach(function (y) { if (y.DiemTru > 0) { nguoi++; tong += +y.DiemTru; } if (y.XacNhan === "CHUA") cho++; });
            return "<div class='bc-han" + (nguoi ? " cam" : "") + "' role='note'><i class='fas fa-user-clock' aria-hidden='true'></i> <span style='flex:1'>Thiếu chấm công tại công ty (không chấm cả ngày / thiếu giờ ra) <b>trừ " + xn.DiemMoiNgay + " điểm tháng / ngày</b>" + (xn.TranDiem != null ? ", tối đa " + xn.TranDiem : "") +
                ". Tháng này: <b>" + nguoi + "</b> người bị trừ" + (cho ? " · <b>" + cho + "</b> người chờ xác nhận (chưa trừ)" : "") +
                ". Ô viền đỏ = ngày bị trừ; người đó <b>có đi làm</b> thì bấm ô, chọn <b>X — Đủ công</b> + lý do → không trừ. Duyệt bảng công = xác nhận.</span>" +
                (xn.LaQuanLy ? "<label style='display:flex;align-items:center;gap:6px;margin:0;min-height:41px;white-space:nowrap;cursor:pointer' title='Bật: ngày thiếu chấm công của cấp dưới tự được xác nhận theo dữ liệu (trừ điểm) khi bạn chưa duyệt bảng công. Tắt: chỉ trừ khi bạn duyệt.'><input type='checkbox' class='bc-xn-tudong'" + (xn.TuDongCuaToi ? " checked" : "") + "> Tự xác nhận theo dữ liệu</label>" : "") + "</div>";
        }
        function cheHtml() {
            return st4.d && st4.d.XemChiPhi ? "<div class='bc-che' role='tablist'><button type='button' data-che='cong' class='" + (st4.che === "cong" ? "on" : "") + "'>Công</button><button type='button' data-che='cp' class='" + (st4.che === "cp" ? "on" : "") + "'>Chi phí nhân công</button></div>" : "";
        }
        function ganChe() {
            host.querySelectorAll("[data-che]").forEach(function (b) { b.onclick = function () { if (st4.che === b.dataset.che) return; st4.che = b.dataset.che; if (st4.che === "cp") taiCp(); else ve(); }; });
        }
        var tr = function (v) { v = +v || 0; return (Math.abs(v) >= 1e9 ? (v / 1e9).toLocaleString("vi-VN", { maximumFractionDigits: 2 }) + " tỷ" : (v / 1e6).toLocaleString("vi-VN", { maximumFractionDigits: 1 }) + " tr"); };
        var dg = function (v) { return (+v || 0).toLocaleString("vi-VN"); };
        var NGUON = { BANGLUONG: "Bảng lương", KHOAN: "Khoán / CTV", CHINHLY: "Chỉnh lý (theo công)", KHONG_CO: "Chưa có lương" };
        var TTL = ["Tạm tính", "Tạm tính", "Đã duyệt", "Đã chi"];
        function veCp() {
            var c = st4.cp, ds = c.Nguoi || [], dangChay = c.TienDo < 1, cb = ds.filter(function (x) { return x.CanhBao; });
            var tim = st4.tim.toLowerCase(), loc = ds.filter(function (x) { return (!st4.chiCb || x.CanhBao) && (!tim || (x.HoTen + " " + (x.PhongBan || "") + " " + (x.DonVi || "")).toLowerCase().indexOf(tim) >= 0); });
            var sum = function (a, k) { return a.reduce(function (s, x) { return s + (+x[k] || 0); }, 0); };
            host.innerHTML = "<div class='cnbc'><div class='bc-dau'><b><i class='fa fa-coins' style='color:var(--primary-color)' aria-hidden='true'></i> Chi phí nhân công " + esc(st4.thang.slice(5) + "/" + st4.thang.slice(0, 4)) + "</b>" + cheHtml() +
                "<input type='month' class='bc-thang' value='" + esc(st4.thang) + "' max='" + homNay().slice(0, 7) + "' aria-label='Tháng'>" +
                "<button type='button' class='cn-nut cp-tai'><i class='fas fa-sync-alt'></i> Tính lại</button><button type='button' class='cn-nut cp-xuat'><i class='fa fa-file-excel'></i> Xuất Excel</button>" +
                "<a class='cn-nut' href='/DashBoardTaiChinh' target='_top' title='Lãi lỗ / điều hành tài chính dự án'><i class='fa fa-chart-line'></i> Lãi lỗ dự án</a></div>" +
                "<div class='cp-bao" + (c.SoTamTinh ? " cam" : "") + "'>" + (dangChay ? "Tháng đang chạy: <b>tạm tính đến hôm nay</b> = dự kiến cả tháng × " + c.NgayQua + "/" + c.NgayLV + " ngày làm việc đã qua (chỉnh lý tính theo công đã chấm). " : "") +
                (c.DaChotHet ? "Bảng lương tháng đã duyệt / chi hết — số là <b>số thật</b>." : "<b>" + c.SoTamTinh + "</b> người còn <b>tạm tính</b> (bảng lương chưa duyệt) — số đổi khi lương được tính lại.") +
                " Nguồn: bảng lương (+ BH công ty 21,5%), lương khoán, bảng lương dự án — cùng nguồn với Lãi lỗ dự án. Vào dự án theo giờ công việc đã ghi; phần còn lại là <b>chờ việc (BENCH)</b>.</div>" +
                "<div class='bc-tong'><div><b>" + tr(c.CaThang) + "</b><span>Dự kiến cả tháng</span></div><div><b>" + tr(c.DenNay) + "</b><span>" + (dangChay ? "Tạm tính đến hôm nay" : "Chi phí tháng") + "</span></div>" +
                "<div><b>" + tr(c.VaoDuAn) + "</b><span>Đã vào dự án (" + (c.DenNay ? Math.round(100 * c.VaoDuAn / c.DenNay) : 0) + "%)</span></div><div class='" + (c.Bench > 0.3 * c.DenNay ? "do" : "cam") + "'><b>" + tr(c.Bench) + "</b><span>Chờ việc / chưa ghi giờ (BENCH)</span></div>" +
                "<div><b>" + tr(c.TamUngDuAn) + "</b><span>Tạm ứng dự án (ngoài lương)</span></div><div" + (cb.length ? " class='cam'" : "") + "><b>" + cb.length + "</b><span>Người cần xem lại</span></div></div>" +
                "<div class='cp-hai'><div class='bc-khung cp-don' data-no-min><table class='cp-bang'><thead><tr><th>Đơn vị · nguồn</th><th>Người</th><th>Đến nay</th><th>Vào dự án</th><th>BENCH</th></tr></thead><tbody>" +
                (c.TheoDonVi || []).map(function (x) { return "<tr><td>" + esc((x.DonVi || "").trim()) + "</td><td>" + x.SoNguoi + "</td><td>" + dg(x.DenNay) + "</td><td>" + dg(x.VaoDuAn) + "</td><td>" + dg(x.Bench) + "</td></tr>"; }).join("") +
                (c.TheoNguon || []).map(function (x) { return "<tr><td style='color:var(--font-color,#7a869c)'>↳ " + esc(NGUON[x.Nguon] || x.Nguon) + "</td><td>" + x.SoNguoi + "</td><td>" + dg(x.DenNay) + "</td><td></td><td></td></tr>"; }).join("") + "</tbody></table></div>" +
                "<div class='bc-khung cp-don' data-no-min><table class='cp-bang'><thead><tr><th>Dự án</th><th>Nhân công</th><th>Tạm ứng</th><th>Giờ</th><th>Người</th></tr></thead><tbody>" +
                ((c.DuAn || []).map(function (x) { return "<tr><td title='" + esc(x.TenDuAn || "") + "'><b>" + esc(x.MaDuAn || "") + "</b><br><small>" + esc(x.TenDuAn || "") + "</small></td><td>" + dg(x.NhanCong) + "</td><td>" + (x.TamUng ? dg(x.TamUng) : "") + "</td><td>" + x.SoGio + "</td><td>" + x.SoNguoi + "</td></tr>"; }).join("") || "<tr><td colspan='5' style='text-align:center;padding:30px'>Chưa có giờ công việc gắn dự án.</td></tr>") + "</tbody></table></div></div>" +
                "<div class='cp-loc'><input type='search' class='cp-tim' placeholder='Tìm người, phòng ban, đơn vị…' value='" + esc(st4.tim) + "' aria-label='Tìm'><label><input type='checkbox' class='cp-chicb'" + (st4.chiCb ? " checked" : "") + "> Chỉ người cần xem lại (" + cb.length + ")</label></div>" +
                "<div class='bc-khung'><table class='cp-bang'><thead><tr><th>Nhân viên</th><th>Nguồn</th><th>Trạng thái</th><th>Dự kiến tháng</th><th>" + (dangChay ? "Đến nay" : "Chi phí") + "</th><th>Vào dự án</th><th>BENCH</th><th>Tạm ứng DA</th><th>Giờ việc / chuẩn</th><th>Ngày công</th><th style='text-align:left'>Cần xem lại</th></tr></thead><tbody>" +
                (loc.map(function (x) {
                    return "<tr><td><b>" + esc(x.HoTen || "") + "</b><br><small>" + esc([x.PhongBan, (x.DonVi || "").trim()].filter(Boolean).join(" · ")) + "</small></td><td>" + esc(NGUON[x.Nguon] || x.Nguon) + "</td><td class='tt" + (x.TrangThai >= 2 ? " t3" : "") + "'>" + TTL[x.TrangThai || 0] + "</td>" +
                        "<td>" + dg(x.CaThang) + "</td><td><b>" + dg(x.DenNay) + "</b></td><td>" + dg(x.VaoDuAn) + "</td><td class='so" + (x.Bench > 0.5 * x.DenNay && x.DenNay > 0 ? " do" : "") + "'>" + dg(x.Bench) + "</td><td>" + (x.TamUngDuAn ? dg(x.TamUngDuAn) : "") + "</td>" +
                        "<td>" + (x.GioViec || 0) + " / " + (x.GioChuan || 0) + "</td><td>" + (x.NgayCong != null ? x.NgayCong + "/" + x.CongChuan : "") + "</td><td class='cb'>" + esc((x.CanhBao || "").replace(/\s*·\s*$/, "")) + "</td></tr>";
                }).join("") || "<tr><td colspan='11' style='text-align:center;padding:40px'>Không có dữ liệu.</td></tr>") + "</tbody>" +
                "<tfoot><tr><td>Cộng " + loc.length + " người</td><td></td><td></td><td>" + dg(sum(loc, "CaThang")) + "</td><td>" + dg(sum(loc, "DenNay")) + "</td><td>" + dg(sum(loc, "VaoDuAn")) + "</td><td>" + dg(sum(loc, "Bench")) + "</td><td>" + dg(sum(loc, "TamUngDuAn")) + "</td><td></td><td></td><td></td></tr></tfoot></table></div></div>";
            var q = function (s) { return host.querySelector(s); };
            ganChe();
            q(".bc-thang").onchange = function () { st4.thang = this.value || homNay().slice(0, 7); st4.chon = {}; taiCp(); };
            q(".cp-tai").onclick = taiCp;
            q(".cp-xuat").onclick = xuatCp;
            q(".cp-chicb").onchange = function () { st4.chiCb = this.checked; veCp(); };
            var o = q(".cp-tim"); o.oninput = function () { st4.tim = o.value; clearTimeout(o._t); o._t = setTimeout(function () { var p = o.selectionStart; veCp(); var n = host.querySelector(".cp-tim"); n.focus(); n.setSelectionRange(p, p); }, 250); };
            if (window.vhnLapDay) setTimeout(window.vhnLapDay, 30);
        }
        function taiCp() {
            if (!st4.cp || st4.cp.Thang !== st4.thang) host.innerHTML = "<div class='cnbc'><div style='padding:40px;text-align:center'>Đang tính chi phí nhân công…</div></div>";
            api("bc-chiphi", { Thang: st4.thang }).then(function (c) { if (!host.isConnected) return; st4.cp = c; veCp(); }, function (m) { st4.che = "cong"; thongBao(m, true); ve(); });
        }
        function xuatCp() {
            var q2 = function (v) { v = v == null ? "" : String(v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; };
            var h = ["Nhân viên", "Phòng ban", "Đơn vị", "Nguồn", "Trạng thái", "Lương (đ)", "BH công ty (đ)", "Dự kiến tháng", "Đến nay", "Vào dự án", "BENCH", "Tạm ứng dự án", "Giờ việc", "Giờ chuẩn", "Ngày công", "Công chuẩn", "Cần xem lại"];
            var r = (st4.cp.Nguoi || []).map(function (x) { return [x.HoTen, x.PhongBan, (x.DonVi || "").trim(), NGUON[x.Nguon] || x.Nguon, TTL[x.TrangThai || 0], x.ChiPhiLuong, x.ChiPhiBH, x.CaThang, x.DenNay, x.VaoDuAn, x.Bench, x.TamUngDuAn, x.GioViec, x.GioChuan, x.NgayCong, x.CongChuan, (x.CanhBao || "").replace(/\s*·\s*$/, "")].map(q2).join(","); });
            r.push(""); r.push(["Dự án", "Tên dự án", "Nhân công", "Tạm ứng", "Giờ", "Người"].join(","));
            (st4.cp.DuAn || []).forEach(function (x) { r.push([x.MaDuAn, x.TenDuAn, x.NhanCong, x.TamUng, x.SoGio, x.SoNguoi].map(q2).join(",")); });
            var blob = new Blob(["\ufeff" + [h.join(",")].concat(r).join("\r\n")], { type: "text/csv;charset=utf-8" }), a = document.createElement("a");
            a.href = URL.createObjectURL(blob); a.download = "ChiPhiNhanCong_" + st4.thang + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
        }
        function gan() {
            var q = function (s) { return host.querySelector(s); };
            ganChe();
            q(".bc-thang").onchange = function () { st4.thang = this.value || homNay().slice(0, 7); st4.chon = {}; tai(); };
            q(".bc-tai").onclick = tai;
            q(".bc-xuat").onclick = xuat;
            q(".bc-het").onchange = function () { var on = this.checked; st4.chon = {}; if (on) host.querySelectorAll("[data-chon]:not(:disabled)").forEach(function (c) { st4.chon[c.dataset.chon] = 1; }); ve(); };
            host.querySelectorAll("[data-chon]").forEach(function (c) { c.onchange = function () { if (c.checked) st4.chon[c.dataset.chon] = 1; else delete st4.chon[c.dataset.chon]; ve(); }; });
            var ch = q(".bc-chot"); if (ch) ch.onclick = function () { api("bc-chot", { Thang: st4.thang, Ids: Object.keys(st4.chon) }).then(function (r) { thongBao("Đã xử lý " + r.SoXuLy + " người." + (r.SoKhieuNai ? " Bỏ qua " + r.SoKhieuNai + " người có khiếu nại chưa trả lời." : ""), !!r.SoKhieuNai); st4.chon = {}; tai(); }, function (m) { thongBao(m, true); }); };
            q(".bc-ca").onclick = function () { moCaNguoi(tai); };   // 10/12 Đợt 7
            q(".bc-doica").onclick = function () { moDoiCa({}, tai); };   // 10/12 Đợt 8
            q(".bc-lichca").onclick = function () { moLichCa(); };   // 10/12 Đợt 9
            q(".bc-giosai").onclick = function () { moGioSai(tai); };
            var bNkg = q(".bc-nkg"); if (bNkg) bNkg.onclick = function () { moNhatKyGoc(st4.thang); };   // 14/12 Đợt 4
            q(".bc-otnb").onclick = function () { moBcOtNb(st4.thang); };   // 10/12 Đợt 10
            host.querySelectorAll("[data-kn]").forEach(function (b) {
                b.onclick = function () {
                    var x = (st4.d.Ds || []).filter(function (y) { return y.TkId === b.dataset.kn; })[0] || {};
                    nhap((x.HoTen || "") + " khiếu nại: «" + (x.NvNoiDung || "") + "».\nSửa ngày công nếu cần (bấm ô), rồi trả lời (sửa gì / vì sao giữ nguyên):", "", "Gửi trả lời").then(function (v) {
                        if (v) api("ctytd-bc-kn-xl", { Thang: st4.thang, TaiKhoanId: b.dataset.kn, TraLoi: v }).then(function () { thongBao("Đã trả lời — nhân viên được báo để xác nhận lại."); tai(); }, function (m) { thongBao(m, true); });
                    });
                };
            });
            var mk = q(".bc-mo"); if (mk) mk.onclick = function () { nhap("Lý do mở khoá bảng công đã chốt:", "", "Mở khoá").then(function (v) { if (v) api("bc-mokhoa", { Thang: st4.thang, Ids: Object.keys(st4.chon), LyDo: v }).then(function (r) { thongBao("Đã mở khoá " + r.SoXuLy + " người."); st4.chon = {}; tai(); }, function (m) { thongBao(m, true); }); }); };
            host.querySelectorAll("td.o:not(.k)").forEach(function (td) { td.onclick = function () { suaO(td); }; });
        }
        /* 10/12/2026: dữ liệu cũ / sửa tay / công tác / dự án không có giờ chấm → hiện giờ Ca hành chính mặc định (DM_CALAMVIEC 8:00–17:15),
           chữ nghiêng mờ + chú thích «mặc định». Vắng / nghỉ / ngày nghỉ để trống; TR (thiếu giờ ra) giữ «–» ở giờ ra để không che lỗi. */
        // 10/12 Đợt 10c: giờ ca theo NGƯỜI từng ngày (ctytd-ca-thang: đổi ca đã duyệt > lịch gán theo thứ); chưa gán / lệnh chưa có → ca mặc định danh mục ca
        var CA_MD = { v: "08:00", r: "17:15" }, MA_LAM = { X: 1, WFH: 1, CT: 1, DA: 1, TR: 1 };
        function caNgay(tk, n) {
            var c = st4.ca && st4.ca.thang === st4.thang ? st4.ca : null, md = c && c.md ? c.md : CA_MD, k = String(tk || "").toLowerCase(), y = c && k && c.ng[k] && c.ng[k][n];
            return y ? { v: y.v, r: y.r, ten: y.ca ? "ca " + y.ca : "ca đã gán" } : { v: md.v, r: md.r, ten: md.ten || "ca mặc định" };
        }
        function gioO(o, tk, n) {
            if (!o.v && !o.r && !MA_LAM[o.m]) return "";
            var mv = !o.v && MA_LAM[o.m], mr = !o.r && MA_LAM[o.m] && o.m !== "TR", ca = caNgay(tk, n);
            var g = function (s, md) { return md ? "<i class='md'>" + esc(gioGon(s)) + "</i>" : esc(gioGon(s) || "–"); };
            return "<small class='bc-gio'" + (mv || mr ? " title='" + esc("Không có giờ chấm — hiện giờ " + ca.ten + " " + gioGon(ca.v) + "–" + gioGon(ca.r)) + "'" : "") + ">" +
                g(mv ? ca.v : o.v, mv) + "<br>" + g(mr ? ca.r : o.r, mr) + "</small>";
        }
        function gioGon(g) { g = String(g || "").slice(0, 5); return g.charAt(0) === "0" ? g.slice(1) : g; }   // «08:05» → «8:05» cho ô hẹp
        function suaO(td) {
            var cu = host.querySelector(".bc-sua"); if (cu) cu.remove();
            var r = td.getBoundingClientRect(), x = (st4.d.Ds || []).filter(function (y) { return y.TkId === td.dataset.tk; })[0], n = +td.dataset.n;
            var o0 = ((x && x.Ngay) || []).filter(function (y) { return +y.n === n; })[0] || {};
            var p = document.createElement("div"); p.className = "bc-sua"; p.setAttribute("role", "dialog");
            p.style.left = Math.max(13, Math.min(window.innerWidth - 353, r.left - 150)) + "px"; p.style.top = Math.max(13, Math.min(window.innerHeight - 260, r.bottom + 6)) + "px";
            p.innerHTML = "<div style='display:flex;align-items:center;gap:8px'><b style='flex:1'>" + esc(x.HoTen) + " · " + n + "/" + st4.thang.slice(5) + "</b><button type='button' class='cn-nut bc-x' aria-label='Đóng' style='width:41px;min-width:41px;padding:0'>&times;</button></div>" +
                "<select class='bc-ma'>" + Object.keys(BC_MA).filter(function (k) { return k !== "DA" && k !== "L"; }).map(function (k) { return "<option value='" + k + "'" + (td.textContent === k ? " selected" : "") + ">" + k + " — " + BC_MA[k][1] + "</option>"; }).join("") + "<option value='BO'>Bỏ sửa tay (lấy lại theo chấm công)</option></select>" +
                "<textarea class='bc-ly' rows='2' placeholder='Lý do (bắt buộc), ví dụ: công tác Đồng Nai, quên chấm ra'></textarea>" +
                // 10/12/2026: người quản lý sửa giờ vào / ra ngay từ bảng công — dùng ctytd-suagio sẵn có (máy chủ kiểm quyền cấp dưới / Sửa Quản lý chấm công, lý do + lịch sử + phục hồi)
                (o0.m !== "DA" ? "<button type='button' class='cn-nut bc-gio-sua' style='width:100%;margin-top:8px'><i class='fa fa-user-clock'></i> Sửa giờ vào / ra" + (o0.v || o0.r ? " (" + esc((o0.v || "–") + " – " + (o0.r || "–")) + ")" : "") + "</button>" : "") +
                "<div class='hang2'><button type='button' class='cn-nut bc-x'>Huỷ</button><button type='button' class='cn-nut chinh bc-luu'><i class='fa fa-check'></i> Lưu</button></div>";
            host.querySelector(".cnbc").appendChild(p);
            var dong = function () { p.remove(); document.removeEventListener("keydown", esc2); };
            var esc2 = function (e) { if (e.key === "Escape") dong(); }; document.addEventListener("keydown", esc2);
            p.querySelectorAll(".bc-x").forEach(function (b) { b.onclick = dong; });
            if (p.querySelector(".bc-gio-sua")) p.querySelector(".bc-gio-sua").onclick = function () {
                dong(); suaGio({ TkId: x.TkId, HoTen: x.HoTen, CoSua: 1, GioVao: String(o0.v || (MA_LAM[o0.m] ? caNgay(x.TkId, n).v : "")).slice(0, 5), GioRa: String(o0.r || (MA_LAM[o0.m] && o0.m !== "TR" ? caNgay(x.TkId, n).r : "")).slice(0, 5) }, st4.thang + "-" + ("0" + n).slice(-2), tai);
            };
            p.querySelector(".bc-luu").onclick = function () {
                var b = this; b.disabled = true;
                api("bc-sua", { Thang: st4.thang, TaiKhoanId: x.TkId, Ngay: st4.thang + "-" + ("0" + n).slice(-2), Ma: p.querySelector(".bc-ma").value, LyDo: p.querySelector(".bc-ly").value })
                    .then(function () { dong(); thongBao("Đã sửa — dòng này về «Tạm tính», cần duyệt lại."); tai(); }, function (m) { b.disabled = false; thongBao(m, true); });
            };
            p.querySelector(".bc-ma").focus();
        }
        function xuat() {   // CSV (Excel mở được, UTF-8 có BOM)
            var d = st4.d, soNgay = new Date(+st4.thang.slice(0, 4), +st4.thang.slice(5, 7), 0).getDate(), h = ["Nhân viên", "Phòng ban"];
            for (var i = 1; i <= soNgay; i++) h.push(String(i));
            h = h.concat(["Công", "Công chuẩn", "Giờ công", "Giờ OT", "Lần muộn", "Phút muộn", "Thiếu ra", "Vắng", "Nghỉ phép", "Không lương", "Tại nhà", "Công tác", "Trạng thái"]);
            var q2 = function (v) { v = v == null ? "" : String(v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; };
            var dong = (d.Ds || []).map(function (x) {
                var ng = {}; (x.Ngay || []).forEach(function (o) { ng[o.n] = o.m || ""; });
                var r = [x.HoTen, x.PhongBan]; for (var i = 1; i <= soNgay; i++) r.push(ng[i] || "");
                return r.concat([x.NgayCong, x.CongChuan, x.GioCong, x.GioOT, x.SoMuon, x.PhutMuon, x.ThieuRa, x.Vang, x.NghiPhep, x.NghiKhongLuong, x.LamTaiNha, x.CongTac, BC_TT[x.TrangThai]]).map(q2).join(",");
            });
            var blob = new Blob(["﻿" + [h.map(q2).join(",")].concat(dong).join("\r\n")], { type: "text/csv;charset=utf-8" }), a = document.createElement("a");
            a.href = URL.createObjectURL(blob); a.download = "BangCong_" + st4.thang + ".csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
        }
        /* 07/12/2026 — hạn chốt (Cấu hình chung CC_HAN_CHOT, mặc định hết ngày 01 tháng sau, từ kỳ 2026-12): chưa được KT duyệt / ceo chốt
           đến hạn → giờ OT tháng này dồn sang kỳ lương tháng sau (sp_HR_SOLUONG_GioCong); lương theo ngày công, phụ cấp giữ nguyên. */
        function hanHtml(ds) {
            var c = st4.han || { Bat: true, HanNgay: 1, TuThang: "2026-12" };
            if (c.Bat === false || !c.TuThang || st4.thang < c.TuThang) return "";
            var y = +st4.thang.slice(0, 4), m = +st4.thang.slice(5, 7), n = Math.min(28, Math.max(1, +c.HanNgay || 1));
            var han = new Date(y, m, n), het = new Date(y, m, n + 1), qua = new Date() >= het;
            var cho = ds.filter(function (x) { return x.TrangThai < 2; }).length, ngay = ("0" + n).slice(-2) + "/" + ("0" + (han.getMonth() + 1)).slice(-2) + "/" + han.getFullYear();
            return "<div class='bc-han" + (cho ? (qua ? " do" : " cam") : "") + "' role='note'><i class='fas fa-calendar-check' aria-hidden='true'></i> <span>Hạn chốt công + OT tháng: <b>hết ngày " + ngay + "</b> (Kế toán duyệt / CEO chốt). " +
                (cho ? (qua ? "Đã quá hạn — <b>" + cho + "</b> người chưa chốt: giờ OT tháng này <b>dồn sang kỳ lương tháng sau</b>, lương theo ngày công và phụ cấp giữ nguyên."
                            : "Còn <b>" + cho + "</b> người chưa chốt — chốt sau hạn thì giờ OT dồn sang kỳ lương tháng sau.")
                     : "Đã chốt đủ.") + "</span></div>";
        }
        if (!st4.hanTai) {
            st4.hanTai = 1;
            fetch("/CauHinhHeThong/ChungApi/doc", { method: "POST", headers: { "Content-Type": "application/json" }, credentials: "same-origin", body: JSON.stringify({ Loai: "CC_HAN_CHOT" }) })
                .then(function (r) { return r.json(); }).then(function (r) { var g = r && r.IsSuccess && r.Data && r.Data.CauHinh && r.Data.CauHinh.GiaTri; if (g) { st4.han = JSON.parse(g); if (st4.d && host.isConnected && st4.che !== "cp") ve(); } })
                .catch(function () { /* không có quyền Cấu hình hệ thống → dùng mặc định */ });
        }
        function tai() {
            if (!st4.d) host.innerHTML = "<div class='cnbc'><div style='padding:40px;text-align:center'>Đang tổng hợp…</div></div>";
            api("bc-thang", { Thang: st4.thang }).then(function (d) {
                if (!host.isConnected) return; st4.d = d; ve();
                if (st4.nkg == null) { st4.nkg = false; api("ctytd-nhatkygoc", { Kiem: 1 }).then(function (r) { if (r && r.Co && host.isConnected) { st4.nkg = true; if (st4.che !== "cp") ve(); } }, function () { }); }   // 14/12 Đợt 4: nút chỉ hiện khi có quyền
                if (!st4.daMoDc) { st4.daMoDc = 1; try { var qs0 = new URLSearchParams(location.search); if (qs0.get("doica") === "1") moDoiCa({}, tai); else if (qs0.get("giosai") === "1") moGioSai(tai); } catch (z) { } }   /* 10/12 Đợt 10: chuông giờ sai → &giosai=1 */   // 10/12 Đợt 8: chuông «đề nghị đổi ca chờ duyệt»
                var th = st4.thang;   // 10/12: ngày thiếu chấm công bị trừ điểm — lỗi / chưa có SP thì bỏ qua (không chặn bảng công)
                api("bcxn-ds", { Thang: th }).then(function (r) { if (!host.isConnected || th !== st4.thang) return; st4.xn = r; if (st4.che !== "cp") ve(); }, function () { });
                api("ctytd-ca-thang", { Thang: th, TkIds: (d.Ds || []).map(function (x) { return x.TkId; }) }).then(function (r) {   // 10/12 Đợt 10c: giờ ca theo người — lỗi / chưa deploy thì giữ ca mặc định
                    if (!host.isConnected || th !== st4.thang || !r) return;
                    var ng = {}; (r.Ds || []).forEach(function (y) { var m2 = {}; (y.Ngay || []).forEach(function (z) { m2[z.n] = z; }); ng[String(y.TkId).toLowerCase()] = m2; });
                    st4.ca = { thang: th, md: r.MacDinh ? { v: r.MacDinh.Bd, r: r.MacDinh.Kt, ten: r.MacDinh.TenCa } : null, ng: ng };
                    if (st4.che !== "cp") ve();
                }, function () { });
            }, function (m) { host.innerHTML = "<div class='cnbc'><div style='padding:40px;text-align:center'>" + esc(m) + "</div></div>"; });
        }
        tai();
    }

    /* 07/12/2026 Đợt 2 «người quản lý chấm công trên điện thoại» (thay nhận diện khuôn mặt): chụp ảnh MINH CHỨNG đóng dấu
       GIỜ MÁY CHỦ (tiêu đề Date của máy chủ, không lấy giờ điện thoại) + GPS + các dòng chữ (dự án, người, việc…) ngay trên ảnh.
       Thu nhỏ ≤1280px, JPEG ~0,75 → Promise {B64, Gps, Gio, GioMay}. Dùng chung: Ảnh tập thể (điểm danh) + 📷 Nhập nhanh sản lượng. */
    function anhDau(dong) {
        return new Promise(function (ok, loi) {
            var inp = document.createElement("input"); inp.type = "file"; inp.accept = "image/*"; inp.setAttribute("capture", "environment");
            inp.style.cssText = "position:fixed;left:-9999px;top:0;opacity:0"; document.body.appendChild(inp);
            inp.addEventListener("cancel", function () { inp.remove(); loi(""); });
            inp.onchange = function () {
                var f = inp.files && inp.files[0]; inp.remove(); if (!f) { loi(""); return; }
                var pGps = new Promise(function (r) {
                    if (!navigator.geolocation) { r(null); return; }
                    navigator.geolocation.getCurrentPosition(function (x) { r(x.coords); }, function () { r(null); }, { enableHighAccuracy: true, timeout: 8000, maximumAge: 60000 });
                });
                var pGio = fetch("/favicon.ico?_=" + Date.now(), { method: "HEAD", cache: "no-store", credentials: "same-origin" })
                    .then(function (r) { var d = r.headers.get("Date"); return d ? { t: new Date(d), may: 1 } : { t: new Date(), may: 0 }; }, function () { return { t: new Date(), may: 0 }; });
                var pAnh = new Promise(function (r, l) { var u = URL.createObjectURL(f), im = new Image(); im.onload = function () { r(im); }; im.onerror = function () { l("Không đọc được ảnh — chụp lại."); }; im.src = u; });
                Promise.all([pAnh, pGps, pGio]).then(function (a) {
                    var im = a[0], g = a[1], gio = a[2], k = Math.min(1, 1280 / Math.max(im.naturalWidth, im.naturalHeight));
                    var W = Math.round(im.naturalWidth * k), H = Math.round(im.naturalHeight * k), cv = document.createElement("canvas"); cv.width = W; cv.height = H;
                    var c = cv.getContext("2d"); c.drawImage(im, 0, 0, W, H); try { URL.revokeObjectURL(im.src); } catch (e) { }
                    var fs = Math.max(15, Math.round(Math.min(W, H) / 30)), lh = Math.round(fs * 1.3);
                    var ds = ["🕒 " + gio.t.toLocaleString("vi-VN", { timeZone: "Asia/Ho_Chi_Minh", hour12: false }) + (gio.may ? " (giờ máy chủ)" : " (giờ điện thoại)"),
                              "📍 " + (g ? g.latitude.toFixed(6) + ", " + g.longitude.toFixed(6) + " ±" + Math.round(g.accuracy) + " m" : "Không lấy được GPS")].concat((dong || []).filter(Boolean));
                    c.font = "600 " + fs + "px system-ui,-apple-system,Segoe UI,Roboto,Arial,sans-serif"; c.textBaseline = "top";
                    var cao = ds.length * lh + fs; c.fillStyle = "rgba(0,0,0,.55)"; c.fillRect(0, H - cao, W, cao);
                    c.fillStyle = "#fff"; ds.forEach(function (t, i) { c.fillText(String(t).slice(0, 90), Math.round(fs * .6), H - cao + Math.round(fs / 2) + i * lh, W - fs); });
                    var url = cv.toDataURL("image/jpeg", .75);
                    ok({ B64: url.slice(url.indexOf(",") + 1), Url: url, Gps: g, Gio: gio.t, GioMay: !!gio.may });
                }, loi);
            };
            inp.click();
        });
    }
    /* Đợt 2: ẢNH TẬP THỂ điểm danh — một ảnh cả tổ làm minh chứng (đóng dấu giờ máy chủ + GPS + dự án + số người), lưu vào nhật ký chấm công */
    function anhTapThe() {
        var el = st.el, da = duAn() || {}, ngay = el.querySelector(".ngay").value, kh = khoiChon();
        var n = st.dd.ds.filter(function (x) { return (!kh || (x.Khoi || "CHUAXAC") === kh) && /^(CM|M|NN)$/.test(st.dd.tt[x.Id] || ""); }).length;
        anhDau([(da.MaDuAn ? da.MaDuAn + " — " : "") + (da.TenDuAn || ""), "Ảnh tập thể điểm danh ngày " + ngayVN(ngay) + " · " + n + " người có mặt"]).then(function (a) {
            if (!st) return;
            var g = a.Gps || st.gps;
            return api("dd-anh", { DuAnId: el.querySelector(".da").value, Ngay: ngay, Anh: a.B64, SoNguoi: n, Lat: g ? g.latitude : null, Lon: g ? g.longitude : null, DoChinhXac: g ? Math.round(g.accuracy) : null })
                .then(function (r) { thongBao("Đã lưu ảnh tập thể làm minh chứng (" + n + " người, lúc " + String(r.Luc || "").slice(11, 16) + (r.KhoangCachM != null ? " · cách điểm dự án " + Math.round(r.KhoangCachM) + " m" : "") + ") — xem ở Nhật ký"); },
                      function (m) { thongBao(m, true); });
        }, function (m) { if (m) thongBao(m, true); });
    }

    /* ---------- 07/12 ĐỢT 3: HÀNG ĐỢI OFFLINE (chỉ điểm danh + nhập nhanh sản lượng; duyệt không xếp hàng) ----------
       Mất mạng lúc Lưu → thao tác cất vào IndexedDB trên máy (KhoaCl chống ghi trùng + TaiLuc lúc tải dữ liệu), có mạng lại tự gửi.
       Máy chủ: cùng KhoaCl → bỏ qua; người khác đã sửa khác sau TaiLuc → «[XUNG_DOT]» bản máy chủ thắng, người dùng chọn «Bỏ bản trên máy» / «Ghi đè».
       Tháng đã chốt / đã chi: máy chủ từ chối như cũ → thao tác nằm lại với lý do để người dùng xem rồi bỏ. */
    var HD = (function () {
        var TEN = "sb-hangdoi-cc", KHO = "tv", LS = "sbHangDoiCc", _db = null, dangGui = false, _n = 0;
        function lucMay() { var d = new Date(); return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 19); }
        function maMoi() {
            if (window.crypto && crypto.randomUUID) return crypto.randomUUID();
            return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); });
        }
        function moDb() {
            if (_db !== null) return $.Deferred().resolve(_db || null).promise();
            var d = $.Deferred();
            try {
                var r = indexedDB.open(TEN, 1);
                r.onupgradeneeded = function () { r.result.createObjectStore(KHO, { keyPath: "Khoa" }); };
                r.onsuccess = function () { _db = r.result; d.resolve(_db); };
                r.onerror = r.onblocked = function () { _db = false; d.resolve(null); };
            } catch (e) { _db = false; d.resolve(null); }
            return d.promise();
        }
        function lsDoc() { try { return JSON.parse(localStorage.getItem(LS) || "[]"); } catch (e) { return []; } }
        function ds() {
            return moDb().then(function (db) {
                if (!db) return lsDoc();
                var d = $.Deferred();
                try { var r = db.transaction(KHO).objectStore(KHO).getAll(); r.onsuccess = function () { d.resolve((r.result || []).sort(function (a, b) { return a.Luc < b.Luc ? -1 : 1; })); }; r.onerror = function () { d.resolve([]); }; }
                catch (e) { d.resolve([]); }
                return d.promise();
            });
        }
        function sua(x, xoa) {
            return moDb().then(function (db) {
                if (!db) { var a = lsDoc().filter(function (y) { return y.Khoa !== x.Khoa; }); if (!xoa) a.push(x); try { localStorage.setItem(LS, JSON.stringify(a)); } catch (e) { } return; }
                var d = $.Deferred();
                try { var t = db.transaction(KHO, "readwrite"), k = t.objectStore(KHO); if (xoa) k.delete(x.Khoa); else k.put(x); t.oncomplete = t.onerror = function () { d.resolve(); }; }
                catch (e) { d.resolve(); }
                return d.promise();
            }).then(veNut);
        }
        // một lần gửi: resolve(data) · reject({ mang }) mất mạng / hết phiên · reject({ loi, xung }) máy chủ từ chối
        function gui1(x, ghiDe) {
            var d = $.extend({}, x.Data, { KhoaCl: x.Khoa, GuiLuc: lucMay() });
            if (x.TaiLuc) d.TaiLuc = x.TaiLuc;   // 07/12: cả lúc CÓ MẠNG — người khác sửa sau lúc mở dữ liệu thì máy chủ giữ bản của họ (toàn vẹn thắng), không ghi đè âm thầm
            if (ghiDe) d.GhiDe = 1;
            return $.ajax({ url: x.Url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d), dataType: "json", global: false, timeout: 45000 })
                .then(function (r) {
                    if (r && r.IsSuccess) return r.Data;
                    var m = (r && r.Message) || "Lỗi máy chủ.";
                    return $.Deferred().reject({ loi: m.replace(/\s*\[XUNG_DOT\]\s*/, " ").trim(), xung: /\[XUNG_DOT\]/.test(m) });
                }, function (z) { return $.Deferred().reject({ mang: true, phien: z && (z.status === 200 || z.status === 401 || z.status === 403) }); });
        }
        // Lưu: có mạng → gửi ngay (kèm KhoaCl); mất mạng → cất máy, resolve({ XepHang: 1 }); máy chủ từ chối → reject(thông điệp)
        function gui(url, data, nhan, taiLuc) {
            var x = { Khoa: maMoi(), Url: url, Data: data, Nhan: nhan || "Chấm công", TaiLuc: taiLuc || lucMay(), Luc: lucMay() };
            var cat = function () { x.XepHang = 1; return sua(x).then(function () { return { XepHang: 1 }; }); };
            if (navigator.onLine === false) return cat();
            return gui1(x).then(function (r) { return r; }, function (e) {
                if (e.mang && !e.phien) return cat();
                if (e.xung) return $.Deferred().reject(String(e.loi || "").replace("Trong lúc bạn mất mạng, người khác", "Sau lúc bạn mở dữ liệu, người khác").replace("Bản trên máy chủ được giữ.", "Bản trên máy chủ được giữ — bấm Tải lại để xem số mới rồi sửa lại nếu cần."));
                return $.Deferred().reject(e.phien ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : e.loi);
            });
        }
        function guiHet(thuCong) {
            if (dangGui || navigator.onLine === false) return $.Deferred().resolve(0).promise();
            dangGui = true;
            return ds().then(function (a) {
                var ok = 0, xung = 0, i = 0, d = $.Deferred();
                (function tiep() {
                    var x = a[i++];
                    if (!x) return d.resolve();
                    if ((x.Loi || x.Xung) && !thuCong) return tiep();
                    gui1(x).then(function () { ok++; return sua(x, true).then(tiep); }, function (e) {
                        if (e.mang) return d.resolve();
                        x.Loi = e.loi; x.Xung = e.xung ? 1 : 0; if (e.xung) xung++;
                        sua(x).then(tiep);
                    });
                })();
                return d.then(function () {
                    dangGui = false;
                    if (ok) { thongBao("Đã gửi " + ok + " thao tác chấm công lưu trên máy lúc mất mạng."); document.dispatchEvent(new CustomEvent("sb:hangdoi-gui", { detail: { so: ok } })); }
                    if (xung) thongBao(xung + " thao tác lúc mất mạng bị người khác sửa trước — bản trên máy chủ được giữ. Bấm nút «chờ gửi» để xem / ghi đè.", true);
                    return ok;
                });
            }, function () { dangGui = false; return 0; });
        }
        function veNut() {
            return ds().then(function (a) {
                _n = a.length;
                var b = document.getElementById("sbHdNut");
                if (!a.length) { if (b) b.remove(); return; }
                if (!b) {
                    if (!document.getElementById("sbHdCss")) {
                        var s = document.createElement("style"); s.id = "sbHdCss";
                        s.textContent = "#sbHdNut{position:fixed;left:12px;bottom:84px;z-index:100050;min-height:44px;padding:0 14px;border-radius:22px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);color:var(--primary-color,#2563eb);font:600 14px/1.2 inherit;display:flex;align-items:center;gap:8px;box-shadow:0 4px 14px rgba(0,0,0,.15);cursor:pointer}" +
                            "#sbHdNut.loi{color:var(--color-danger-text,#c0392b);border-color:var(--danger-color,#c0392b)}" +
                            ".sb-hd-nen{position:fixed;inset:0;z-index:100060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:10px}" +
                            ".sb-hd-hop{background:var(--color-white,#fff);border-radius:10px;width:100%;max-width:560px;max-height:90vh;display:flex;flex-direction:column}" +
                            ".sb-hd-hop .dau{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e2e7ee)}.sb-hd-hop .dau b{flex:1}" +
                            ".sb-hd-hop .dau button{min-width:44px;min-height:44px;border:0;background:none;font-size:18px;cursor:pointer}" +
                            ".sb-hd-hop .than{overflow:auto;padding:10px 14px;display:flex;flex-direction:column;gap:10px}" +
                            ".sb-hd-dong{border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:10px}.sb-hd-dong small{display:block;color:var(--text-muted,#64748b);margin-top:2px}" +
                            ".sb-hd-dong .loi{color:var(--color-danger-text,#c0392b)}.sb-hd-dong .nut{display:flex;gap:8px;margin-top:8px;flex-wrap:wrap}" +
                            ".sb-hd-hop button.n{min-height:44px;min-width:max-content;flex:1;padding:0 12px;border-radius:8px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);color:var(--primary-color,#2563eb);font:inherit;font-weight:600;cursor:pointer}" +
                            ".sb-hd-hop button.n.do{color:var(--color-danger-text,#c0392b)}.sb-hd-hop .chan{display:flex;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#e2e7ee)}" +
                            "@media (max-width:767.98px){#sbHdNut{bottom:96px}.sb-hd-nen{padding:0}.sb-hd-hop{max-width:none;height:100%;max-height:none;border-radius:0}}";
                        document.head.appendChild(s);
                    }
                    b = document.createElement("button"); b.type = "button"; b.id = "sbHdNut"; b.onclick = moHop; document.body.appendChild(b);
                }
                var loi = a.some(function (x) { return x.Loi; });
                b.classList.toggle("loi", loi); datViTri(b);
                if (!b._vt) b._vt = setInterval(function () { if (!b.isConnected) { clearInterval(b._vt); return; } datViTri(b); }, 1000);
                b.innerHTML = "<i class='fa fa-" + (loi ? "exclamation-triangle" : "cloud-upload-alt") + "' aria-hidden='true'></i>" + a.length + " thao tác chờ gửi";
                b.title = "Chấm công lưu trên máy lúc mất mạng — bấm để xem / gửi lại";
            });
        }
        /* 07/12: không đè hàng nút chân màn (Chọn hết / Quét thẻ … của điểm danh, Lưu của sản lượng) — đặt nút ngay trên khối chân màn đang sát đáy */
        function datViTri(b) {
            var H = window.innerHeight, mac = window.innerWidth < 768 ? 96 : 84, tren = H;
            b.style.pointerEvents = "none";
            var e = document.elementFromPoint(Math.min(40, window.innerWidth / 2), H - 6);
            b.style.pointerEvents = "";
            while (e && e !== document.body && e !== b) {
                var r = e.getBoundingClientRect(), vt = getComputedStyle(e).position;
                if (r.bottom >= H - 2 && r.top > H * 0.45) tren = Math.min(tren, r.top);   // khối chân màn sát đáy
                if (vt === "fixed") break;
                e = e.parentElement;
            }
            b.style.bottom = (tren < H - 4 ? Math.max(mac, Math.round(H - tren + 10)) : mac) + "px";
        }
        function moHop() {
            var nen = document.createElement("div"); nen.className = "sb-hd-nen"; nen.setAttribute("role", "dialog"); nen.setAttribute("aria-label", "Thao tác chờ gửi");
            nen.innerHTML = "<div class='sb-hd-hop'><div class='dau'><b>Chấm công lưu trên máy (chờ gửi)</b><button type='button' data-x aria-label='Đóng'>✕</button></div><div class='than'></div>" +
                "<div class='chan'><button type='button' class='n' data-x>Đóng</button><button type='button' class='n' data-het><i class='fa fa-cloud-upload-alt'></i> Gửi tất cả</button></div></div>";
            document.body.appendChild(nen);
            var than = nen.querySelector(".than");
            function dong() { nen.remove(); document.removeEventListener("keydown", phim, true); }
            function phim(e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } }
            document.addEventListener("keydown", phim, true);
            nen.addEventListener("click", function (e) { if (e.target === nen) dong(); });
            nen.querySelectorAll("[data-x]").forEach(function (b) { b.onclick = dong; });
            nen.querySelector("[data-het]").onclick = function () { this.disabled = true; guiHet(true).then(ve); };
            function ve() {
                ds().then(function (a) {
                    if (!a.length) { dong(); return; }
                    than.innerHTML = (navigator.onLine === false ? "<div class='sb-hd-dong loi'>Đang mất mạng — có mạng lại sẽ tự gửi.</div>" : "") + a.map(function (x) {
                        return "<div class='sb-hd-dong' data-k='" + esc(x.Khoa) + "'><b>" + esc(x.Nhan) + "</b><small>Soạn lúc " + esc(x.Luc.slice(11, 16) + " " + x.Luc.slice(8, 10) + "/" + x.Luc.slice(5, 7)) + "</small>" +
                            (x.Loi ? "<small class='loi'>" + (x.Xung ? "⚠ Xung đột: " : "Máy chủ từ chối: ") + esc(x.Loi) + "</small>" : "<small>Chưa gửi được (mất mạng)</small>") +
                            "<div class='nut'>" + (x.Xung ? "<button type='button' class='n do' data-de>Ghi đè bản máy chủ</button>" : "<button type='button' class='n' data-lai>Gửi lại</button>") +
                            "<button type='button' class='n do' data-bo>Bỏ bản trên máy</button></div></div>";
                    }).join("");
                    than.querySelectorAll(".sb-hd-dong[data-k]").forEach(function (o) {
                        var x = a.filter(function (y) { return y.Khoa === o.dataset.k; })[0];
                        var bo = o.querySelector("[data-bo]"), lai = o.querySelector("[data-lai]"), de = o.querySelector("[data-de]");
                        function xacNhan(cau, nut, lam) {   // hỏi lại ngay trên dòng (hộp hỏi chung nằm dưới lớp này)
                            var n = o.querySelector(".nut"); n.innerHTML = "<small class='loi' style='flex:1 1 100%'>" + esc(cau) + "</small><button type='button' class='n' data-k0>Không</button><button type='button' class='n do' data-k1>" + esc(nut) + "</button>";
                            n.querySelector("[data-k0]").onclick = ve; n.querySelector("[data-k1]").onclick = lam;
                        }
                        bo.onclick = function () { xacNhan("Bỏ bản này? Thao tác sẽ KHÔNG được ghi vào máy chủ.", "Bỏ", function () { sua(x, true).then(ve); }); };
                        function chay(ghiDe) {
                            o.querySelectorAll("button").forEach(function (b) { b.disabled = true; });
                            gui1(x, ghiDe).then(function () { thongBao("Đã gửi «" + x.Nhan + "»."); document.dispatchEvent(new CustomEvent("sb:hangdoi-gui", { detail: { so: 1 } })); return sua(x, true); },
                                function (e) { if (e.mang) thongBao("Chưa có mạng — thử lại sau.", true); else { x.Loi = e.loi; x.Xung = e.xung ? 1 : 0; return sua(x); } }).always(ve);
                        }
                        if (lai) lai.onclick = function () { chay(false); };
                        if (de) de.onclick = function () { xacNhan("Ghi đè: bản trên máy sẽ thay phần người khác vừa sửa. Chắc chắn?", "Ghi đè", function () { chay(true); }); };
                    });
                });
            }
            ve();
        }
        window.addEventListener("online", function () { guiHet(false); });
        setInterval(function () { if (_n && navigator.onLine !== false) guiHet(false); }, 30000);
        $(function () { veNut().then(function () { if (_n) guiHet(false); }); });
        return { gui: gui, guiHet: guiHet, lucMay: lucMay, soCho: function () { return _n; }, mo: moHop };
    })();

    /* 08/12/2026 — QUÉT QR DỰ ÁN dùng chung (NV công ty / người quản lý mở camera trong app thay vì app camera ngoài).
       SBChamNhanh.quetMa({ tieuDe, moTa, onMa(txt, dong) })  →  mở khung camera (html5-qrcode sẵn có), mỗi mã gọi onMa.
       onMa trả về true = tiếp tục quét; ngược lại (hoặc gọi dong()) = đóng khung. Chỉ ĐỌC mã, không ghi gì — linh hoạt, chỉ ghi nhận. */
    function quetMa(opts) {
        opts = opts || {};
        var sc = null, daMa = {};
        var nen = document.createElement("div"); nen.className = "cn-quet"; nen.setAttribute("role", "dialog"); nen.setAttribute("aria-label", opts.tieuDe || "Quét mã QR");
        nen.innerHTML = "<div class='dau'><b>" + esc(opts.tieuDe || "Quét mã QR dự án") + "</b><button type='button' data-x aria-label='Đóng'>✕</button></div>" +
            "<div class='cam'><div id='cnQuetMaCam'></div></div><div class='ds' data-ds><div>" + esc(opts.moTa || "Đưa mã QR dự án vào khung — quét tự động, không cần bấm.") + "</div></div><button type='button' class='xong' data-xong>Đóng</button>";
        document.body.appendChild(nen);
        var dsEl = nen.querySelector("[data-ds]");
        function dong() { try { if (sc) sc.stop().catch(function () { }); } catch (z) { } nen.remove(); document.removeEventListener("keydown", phim, true); }
        function phim(e) { if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(); } }
        document.addEventListener("keydown", phim, true);
        nen.querySelector("[data-x]").onclick = dong; nen.querySelector("[data-xong]").onclick = dong;
        function bao(chu, loi) { var r = document.createElement("div"); if (loi) r.className = "loi"; r.textContent = chu; dsEl.insertBefore(r, dsEl.firstChild); }
        function doc(txt) {
            txt = String(txt || "").trim(); if (!txt || daMa[txt]) return; daMa[txt] = 1;
            if (navigator.vibrate) navigator.vibrate(40);
            var tiep = false;
            try { tiep = opts.onMa ? opts.onMa(txt, dong, bao) : false; } catch (z) { bao("Lỗi xử lý mã: " + (z && z.message || z), true); tiep = true; }
            if (!tiep) dong();
        }
        qrCss(); napQr().then(function () {
            if (!nen.isConnected) return;
            try { sc = new window.Html5Qrcode("cnQuetMaCam"); }
            catch (z) { bao("Máy này không mở được bộ quét mã.", true); return; }
            sc.start({ facingMode: "environment" }, { fps: 10, qrbox: 240 }, doc, function () { }).catch(function () { bao("Máy này không mở được camera (kiểm tra quyền camera của trình duyệt).", true); });
        }, function (m) { bao(m || "Không nạp được bộ quét mã.", true); });
        return { dong: dong };
    }
    // dùng lại ngoài popup (tab «Chấm công» trong chi tiết dự án / phân công dự án): xem · gửi Zalo, in mã chung, hộp hỏi
    window.SBChamNhanh = { mo: mo, dong: dong, quetMa: quetMa, xemMa: function (da, tok) { css(); xemDiem(da, tok); }, inMa: function (kho, da, tok) { inDiem(kho, da, tok); },
        hoi: function (a, b, c) { css(); return hoi(a, b, c); }, tienTrinh: function (a, b, c) { css(); return tienTrinh(a, b, c); }, anhDau: anhDau, nhap: function (a, b, c, d) { css(); return nhap(a, b, c, d); }, saoChep: saoChep, theoDoi: theoDoi, quanLyNhanh: quanLyNhanh, nhung: nhung, dieuHanh: dieuHanh, tongHop: tongHop, congKhai: congKhai, aiCoMat: aiCoMat, congKhaiHomNay: function () { return api("ctytd-congkhai", { Ngay: homNay() }); }, tipNgay: tipNgay, suaGio: suaGio, congToi: congToi, bangCong: bangCong,
        // có được thấy phần theo dõi chấm công không: ceo / quản trị, hoặc được CEO phân công ít nhất 1 dự án
        duan: function () { return layDuan(); },   // 13/12: dùng chung kết quả «duan» (sb-duan-toi.js)
        coQuyen: function () { return layDuan().then(function (d) { _duan = d; return (d.DuAn || []).length > 0; }, function () { return false; }); },
        // 05/12: rộng hơn coQuyen — cả người quản lý nhân sự công ty (ceo / quyền xem Quản lý chấm công / có cấp dưới): tab Chấm công ở Trang chủ, Quản lý công việc
        coQuanLy: function () { return layDuan().then(function (d) { _duan = d; return (d.DuAn || []).length > 0 || !!d.QuanLyNs; }, function () { return false; }); } };
    // 07/12/2026: mở thẳng MÃ QR CHẤM CÔNG của một dự án (tab «Mã chấm công»: QR chung + In A4/A5 + Xem · gửi Zalo · tải ảnh) — lối vào từ danh sách dự án / popup dự án.
    // Quyền sẵn có: chỉ dự án ceo / người được phân công quản lý chấm công thấy (máy chủ trả danh sách «duan»); không có → báo, mở «Mã các dự án» nếu có dự án khác.
    window.SBChamNhanh.maDuAn = function (duAnId, ten) {
        var id = String(duAnId || "").toUpperCase();
        return layDuan().then(function (d) {
            _duan = d; var ds = d.DuAn || [];
            if (id && ds.some(function (x) { return String(x.Id).toUpperCase() === id; })) return mo({ duAnId: duAnId, tab: "the" });
            thongBao("Bạn chưa được phân công quản lý chấm công " + (ten ? "dự án «" + ten + "»" : "dự án này") + " nên không xem được mã QR (ceo phân công ở Phân công dự án › Chấm công).", true);
            if (ds.length && !id) mo({ tab: "ma" });
        }, function (m) { thongBao(m || "Không tải được danh sách dự án chấm công.", true); });
    };
    /* ---------- NHẮC KHI ĐĂNG NHẬP (04/12): người được phân công thấy ngay việc chấm công cần theo dõi ----------
       Mỗi phiên trình duyệt hiện 1 lần ở góc dưới phải, CHỈ khi có việc: người mới đăng ký chờ xác nhận, ngày công chờ duyệt;
       kèm số lượt chấm / người vào ca hôm nay theo từng dự án được phân công. Bấm dự án → mở popup đúng tab. Có nút đóng. */
    function nhacDangNhap() {
        if (CFG || !document.querySelector("#idpagebodywrapper, .main-footer, .main-header") || /\/(Account|(ChamCongNhanVien|ChamCongChinhLy)\/Qr)/i.test(location.pathname)) return;
        var khoa = "sbCnNhac:" + new Date().toDateString(); try { if (sessionStorage.getItem(khoa)) return; } catch (z) { }
        layDuan().then(function (d) {
            _duan = d;
            var ds = (d.DuAn || []).filter(function (x) { return (x.SoChoDuyet || 0) + (x.SoDangKy || 0) > 0; });
            if (!ds.length) return;
            try { sessionStorage.setItem(khoa, "1"); } catch (z) { }
            css();
            var tong = function (f) { return ds.reduce(function (a, x) { return a + (x[f] || 0); }, 0); };
            var o = document.createElement("div"); o.className = "cn-nhac"; o.setAttribute("role", "status");
            o.style.cssText = "position:fixed;right:13px;bottom:26px;z-index:1055;width:min(360px,calc(100vw - 26px));background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-radius:10px;box-shadow:0 8px 30px rgba(20,40,80,.15);padding:12px;font-size:14px;line-height:1.45";
            o.innerHTML = "<div style='display:flex;align-items:center;gap:8px;margin-bottom:8px'><i class='fa fa-qrcode' style='color:var(--primary-color)' aria-hidden='true'></i><b style='flex:1'>Chấm công dự án cần theo dõi</b>" +
                "<button type='button' class='cn-nut cn-nhac-x' aria-label='Đóng' title='Đóng' style='width:41px;min-width:41px;padding:0'>&times;</button></div>" +
                "<div style='margin-bottom:8px'>" + (tong("SoDangKy") ? "<b style='color:var(--color-danger-text,#c0392b)'>" + tong("SoDangKy") + " người mới đăng ký</b> chờ xác nhận · " : "") +
                (tong("SoChoDuyet") ? "<b style='color:var(--color-danger-text,#c0392b)'>" + tong("SoChoDuyet") + " ngày công</b> chờ duyệt" : "") + "</div>" +
                ds.slice(0, 4).map(function (x) {
                    return "<button type='button' class='cn-nut cn-nhac-da' data-id='" + esc(x.Id) + "' style='width:100%;height:auto;min-height:41px;justify-content:flex-start;text-align:left;white-space:normal;margin-top:8px;padding:6px 10px'>" +
                        "<span><b>" + esc(x.MaDuAn) + "</b> · hôm nay " + (x.NguoiVaoHomNay || 0) + " người vào ca, " + (x.LuotHomNay || 0) + " lượt" +
                        (x.SoDangKy ? " · " + x.SoDangKy + " đăng ký" : "") + (x.SoChoDuyet ? " · " + x.SoChoDuyet + " chờ duyệt" : "") + "</span></button>";
                }).join("") + (ds.length > 4 ? "<div style='margin-top:8px;color:var(--font-color,#7a869c)'>và " + (ds.length - 4) + " dự án khác</div>" : "");
            document.body.appendChild(o);
            o.querySelector(".cn-nhac-x").onclick = function () { o.remove(); };
            o.querySelectorAll(".cn-nhac-da").forEach(function (b) { b.onclick = function () { o.remove(); mo({ duAnId: b.dataset.id, tab: "duyet" }); }; });
        });
    }
    /* ---------- THÔNG BÁO TỨC THÌ (04/12): có người chấm công ở dự án được phân công → hiện thông báo nổi trên màn hình quản lý / ceo ----------
       Hỏi máy chủ mỗi 30 giây (chỉ khi tab đang mở, không chạy trong khung nhúng), chỉ lấy lượt MỚI hơn lượt đã thấy (theo-doi Kieu 'moi');
       không báo lượt do chính mình chấm. Bấm thông báo → mở popup đúng dự án (Duyệt nếu gắn cờ / người mới, còn lại Nhật ký). Mỗi thông báo có nút đóng, tự ẩn sau 12 giây. */
    function baoMoi() {
        if (CFG || window.top !== window || !document.querySelector("#idpagebodywrapper, .main-footer, .main-header") || /\/(Account|(ChamCongNhanVien|ChamCongChinhLy)\/Qr)/i.test(location.pathname)) return;
        var KHOA = "sbCnMoiId", hop = null;
        function vung() {
            if (hop && hop.isConnected) return hop;
            hop = document.createElement("div"); hop.className = "cn-moi"; hop.setAttribute("aria-live", "polite");
            hop.style.cssText = "position:fixed;right:13px;bottom:80px;z-index:1056;display:flex;flex-direction:column;gap:8px;width:min(340px,calc(100vw - 26px));pointer-events:none";
            document.body.appendChild(hop); return hop;
        }
        function hien(x) {
            var o = document.createElement("div");
            o.style.cssText = "pointer-events:auto;background:var(--color-white,#fff);border:1px solid var(--border-color,#e2e7ee);border-left:4px solid " + (x.GanCo || x.NguoiMoi ? "var(--danger-color,#c0392b)" : "var(--primary-color,#3166b3)") + ";border-radius:10px;box-shadow:0 8px 24px rgba(20,40,80,.15);padding:8px 8px 8px 12px;display:flex;gap:8px;align-items:center;font-size:14px;line-height:1.4;cursor:pointer";
            o.innerHTML = "<i class='fa fa-user-clock' style='color:var(--primary-color)' aria-hidden='true'></i><div style='flex:1;min-width:0'><b>" + esc(x.HoTen || "Người mới") + "</b> vừa chấm <b>" + (x.Loai === "RA" ? "RA" : "VÀO") + "</b> " + esc(x.Gio || "") +
                "<div style='font-size:13px;color:var(--font-color,#7a869c)'>" + esc(x.MaDuAn || "") + (x.CachCham === "HO" ? " · chấm hộ" : "") + (x.GanCo ? " · <span style='color:var(--color-danger-text,#c0392b)'>gắn cờ, cần duyệt</span>" : "") + (x.NguoiMoi ? " · người mới" : "") + "</div></div>" +
                "<button type='button' class='cn-nut' aria-label='Đóng' title='Đóng' style='width:36px;min-width:36px;height:36px;padding:0'>&times;</button>";
            o.querySelector("button").onclick = function (e) { e.stopPropagation(); o.remove(); };
            o.onclick = function () { o.remove(); mo({ duAnId: x.DuAnId, tab: x.GanCo || x.NguoiMoi ? "duyet" : "log" }); };
            var h = vung(); h.insertBefore(o, h.firstChild);
            while (h.children.length > 4) h.lastChild.remove();
            setTimeout(function () { if (o.isConnected) o.remove(); }, 12000);
        }
        function hoi1() {
            if (document.hidden) return;
            var tu = null; try { tu = sessionStorage.getItem(KHOA); } catch (z) { }
            api("theo-doi", { Kieu: "moi", TuLogId: tu ? +tu : null }).then(function (r) {
                if (r && r.MaxId) try { if (!tu || +r.MaxId > +tu) sessionStorage.setItem(KHOA, r.MaxId); } catch (z) { }
                if (!tu || !r) return;
                var ds = (r.Ds || []).slice(0, 4).reverse(); css(); ds.forEach(hien);
                if ((r.Ds || []).length > 4) hien({ HoTen: (r.Ds.length - 4) + " lượt khác", Loai: "VAO", MaDuAn: "mở Theo dõi chấm công để xem đủ", DuAnId: r.Ds[0].DuAnId });
            });
        }
        window.SBChamNhanh.coQuyen().then(function (co) { if (!co) return; hoi1(); setInterval(hoi1, 30000); document.addEventListener("visibilitychange", function () { if (!document.hidden) hoi1(); }); });
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", function () { setTimeout(ganNut, 900); setTimeout(nhacDangNhap, 2500); setTimeout(baoMoi, 4000); }); else { setTimeout(ganNut, 900); setTimeout(nhacDangNhap, 2500); setTimeout(baoMoi, 4000); }
    try { var q0 = new URLSearchParams(location.search); if (q0.get("chamnhanh")) { var hostCn = document.querySelector(".content-wrapper .content, main .content, main, .content-wrapper"); setTimeout(function () { var o = { duAnId: q0.get("duAnId"), tab: q0.get("tab") }; if (hostCn) nhung(hostCn, o); else mo(o); if (st && /^(het|sap|co)$/.test(q0.get("han") || "")) st.maHan = q0.get("han"); }, 700); } } catch (z) { }   // 08/12: ?chamnhanh=1 NHÚNG trong trang (view) thay vì popup — 06/12: &han= lọc thời hạn mã
    /* ---------- 07/12/2026: MÃ QR CHẤM CÔNG NHỎ ở các màn dự án chính (Danh sách dự án, popup Xem dự án, Phân công dự án, Chấm công nhanh) ----------
       Màn nào cũng chỉ cần in ô chờ:  SBChamNhanh.qrNho(duAnId[, "lon"])  →  <button class='sbqr-nho' data-sbqr-da='…'>
       Cả trang dùng 1 bộ theo dõi: ô chờ xuất hiện → hỏi «ma-ds» MỘT lần (quyền sẵn có: ceo / người được phân công chấm công dự án),
       vẽ mã khi ô cuộn tới; dự án không có mã / không có quyền → ô tự ẩn. Bấm mã = xem lớn · gửi Zalo · lưu ảnh · in. */
    var _qrMa = null, _qrIo = null, _qrHen = 0;
    function qrNhoHtml(id, kieu) { return id ? "<button type='button' class='sbqr-nho" + (kieu === "lon" ? " lon" : "") + "' data-sbqr-da='" + esc(String(id)) + "'></button>" : ""; }
    function qrMa() {
        if (!_qrMa) _qrMa = maDs().then(function (d) { var m = {}; (d.DuAn || []).forEach(function (x) { if (x.Token) m[String(x.Id).toUpperCase()] = x; }); return m; }, function () { _qrMa = null; return null; });   // 07/12: lỗi (hết phiên…) thì không nhớ — lần sau gọi lại
        return _qrMa;
    }
    // 07/12: «ma-ds» một lần / trang, dùng chung cho QR và quyền. Chưa được phân quyền chấm công → nhớ là danh sách rỗng; lỗi khác (hết phiên, mạng) → không nhớ.
    var _maDs = null;
    function maDs() {
        if (!_maDs) _maDs = api("ma-ds", {}).then(null, function (m) {
            if (/phân quyền/i.test(String(m || ""))) return { DuAn: [], KhongQuyen: true };
            _maDs = null; return $.Deferred().reject(m);
        });
        return _maDs;
    }
    // 07/12: SBChamNhanh.quyenDa() → { "<ID HOA>": dòng ma-ds } = dự án người dùng có quyền chấm công (ceo/admin: mọi dự án đang chạy); null = chưa biết (lỗi) → màn gọi KHÔNG được ẩn.
    function quyenDa() { return maDs().then(function (d) { var m = {}; (d.DuAn || []).forEach(function (x) { m[String(x.Id).toUpperCase()] = x; }); return m; }, function () { return null; }); }
    function qrCss() {
        if (document.getElementById("sbqr-css")) return;
        var t = document.createElement("style"); t.id = "sbqr-css";
        t.textContent = ".sbqr-nho{display:inline-flex;align-items:center;justify-content:center;flex:0 0 auto;width:52px;height:52px;padding:3px;margin:0;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;background:var(--bg-card, #fff);cursor:zoom-in;vertical-align:middle;line-height:0}" +
            ".sbqr-nho:hover,.sbqr-nho:focus-visible{border-color:var(--primary-color,#3166b3);outline:none;box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color,#3166b3) 14%,transparent)}" +
            ".sbqr-nho svg{display:block;width:44px!important;height:44px!important}.sbqr-nho.lon{width:96px;height:96px;padding:5px;border-radius:10px}.sbqr-nho.lon svg{width:84px!important;height:84px!important}" +
            ".sbqr-nho.cho{visibility:hidden}.sbqr-nho.an{display:none!important}.sbqr-nho.het{opacity:.45}" +
            "html body:is(#idpagebodywrapper,*) #gridData td .pcnl-nut button.sbqr-nho{flex:0 0 auto!important;width:52px!important;min-width:52px!important;height:52px!important;min-height:52px!important;padding:3px!important;border-radius:8px!important}" +   /* lưới Phân công dự án ép kiểu nút */
            "@media (max-width:767.98px){.sbqr-nho{width:46px;height:46px}.sbqr-nho svg{width:38px!important;height:38px!important}}";
        document.head.appendChild(t);
    }
    function qrVe(b, x) {
        b.innerHTML = "";
        try { $(b).kendoQRCode({ value: location.origin + "/ChamCongNhanVien/Qr?d=" + x.Token, errorCorrection: "M", size: b.classList.contains("lon") ? 84 : 44, padding: 0, renderAs: "svg", border: { width: 0 } }); }
        catch (z) { b.classList.add("an"); return; }
        var hom = new Date(); hom = hom.getFullYear() + "-" + ("0" + (hom.getMonth() + 1)).slice(-2) + "-" + ("0" + hom.getDate()).slice(-2);
        if (x.HetHan && String(x.HetHan).slice(0, 10) < hom) { b.classList.add("het"); b.title = "Mã chấm công " + (x.MaDuAn || "") + " đã hết hạn — mở «Mã các dự án» › Thời hạn để gia hạn"; }
        b.classList.remove("cho");
    }
    function qrQuet() {
        _qrHen = 0;
        var ds = document.querySelectorAll(".sbqr-nho[data-sbqr-da]:not([data-sbqr-ok])"); if (!ds.length) return;
        qrCss();
        Array.prototype.forEach.call(ds, function (b) { b.setAttribute("data-sbqr-ok", "1"); b.classList.add("cho"); });
        qrMa().then(function (m) {
            if (!m) { Array.prototype.forEach.call(ds, function (b) { b.removeAttribute("data-sbqr-ok"); }); return setTimeout(qrHen, 15000); }   // lỗi tải mã → thử lại sau, không ẩn hẳn
            Array.prototype.forEach.call(ds, function (b) {
                var x = m[String(b.getAttribute("data-sbqr-da") || "").toUpperCase()];
                if (!x) { b.classList.add("an"); return; }
                b.title = b.title || ("Mã QR chấm công " + (x.MaDuAn || "") + " — bấm để xem lớn · gửi Zalo · in");
                b.setAttribute("aria-label", "Mã QR chấm công " + (x.MaDuAn || ""));
                b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); css(); xemDiem(x, x.Token); };
                if (!("IntersectionObserver" in window)) return qrVe(b, x);
                if (!_qrIo) _qrIo = new IntersectionObserver(function (es) { es.forEach(function (e) { if (e.isIntersecting) { _qrIo.unobserve(e.target); qrVe(e.target, e.target._sbqr); } }); }, { rootMargin: "300px 0px" });
                b._sbqr = x; _qrIo.observe(b);
            });
        });
    }
    /* ---------- 07/12/2026: MÃ QR THẺ RIÊNG NGƯỜI LAO ĐỘNG — nguyên tắc «QR dự án + người lao động luôn hiện» ----------
       Màn nào cũng chỉ in ô chờ:  SBChamNhanh.qrNguoi(nhanSuId[, duAnId][, "lon"])  →  <button class='sbqr-nho sbqr-ng' data-sbqr-ns='…' data-sbqr-nda='…'>
       - Có dự án: hỏi «the-ds» MỘT lần mỗi dự án (thẻ riêng của nhân lực dự án, quyền chấm công dự án sẵn có).
       - Không có dự án (hồ sơ, ngăn xem, NSCL): gom mọi người chưa biết → «the-ma» MỘT lần (thẻ đang hiệu lực, chỉ thẻ thuộc dự án người xem có quyền).
       - Chỉ đọc mã có sẵn, không sinh token ở FE. Chưa phát thẻ / không có quyền → ô tự ẩn. Hết hạn → mờ + lối gia hạn. Bấm = xem lớn · gửi Zalo · lưu · in. */
    var _qrNgDa = {}, _qrNgNs = {}, _qrNgIo = null;
    function qrNguoiHtml(nsId, daId, kieu) {
        if (daId === "lon") { kieu = daId; daId = null; }
        return nsId ? "<button type='button' class='sbqr-nho sbqr-ng" + (kieu === "lon" ? " lon" : "") + "' data-sbqr-ns='" + esc(String(nsId)) + "'" + (daId ? " data-sbqr-nda='" + esc(String(daId)) + "'" : "") + "></button>" : "";
    }
    function qrNgTheoDa(daId) {   // map NhanSuId → thẻ của 1 dự án
        var k = String(daId).toUpperCase();
        if (!_qrNgDa[k]) _qrNgDa[k] = api("the-ds", { DuAnId: daId }).then(function (ds) { var m = {}; (ds || []).forEach(function (x) { if (x.Token) m[String(x.NhanSuId).toUpperCase()] = $.extend({ DuAnId: daId }, x); }); return m; },
            function (loi) { if (/đăng nhập|kết nối/i.test(loi)) _qrNgDa[k] = null; return {}; });   // hết phiên / mất mạng: lần sau hỏi lại; không quyền: ẩn
        return _qrNgDa[k];
    }
    function qrNgTheoNguoi(ids) {   // người chưa biết → «the-ma» MỘT lần; mỗi người nhớ một promise (thẻ hoặc null)
        var can = ids.filter(function (i) { return !(i in _qrNgNs); }); if (!can.length) return;
        var p = api("the-ma", { NhanSuIds: can }).then(function (ds) { var m = {}; (ds || []).forEach(function (x) { if (x.Token) m[String(x.NhanSuId).toUpperCase()] = x; }); return m; },
            function (loi) { if (/đăng nhập|kết nối/i.test(loi)) can.forEach(function (i) { delete _qrNgNs[i]; }); return {}; });
        can.forEach(function (i) { _qrNgNs[i] = p.then(function (m) { return m[i] || null; }); });
    }
    function qrNgVe(b, x) {
        b.innerHTML = "";
        try { $(b).kendoQRCode({ value: urlThe(x), errorCorrection: "M", size: b.classList.contains("lon") ? 84 : 44, padding: 0, renderAs: "svg", border: { width: 0 } }); }
        catch (z) { b.classList.add("an"); return; }
        if (x.HetHan && String(x.HetHan).slice(0, 10) < homNay()) { b.classList.add("het"); b.title = "Thẻ chấm công của " + (x.HoTen || "") + " đã hết hạn — mở Chấm công nhanh › Thẻ QR › Thời hạn để gia hạn"; }
        b.classList.remove("cho");
    }
    function qrNgGan(b, x) {
        if (!x || !x.Token) { b.classList.add("an"); b.classList.remove("cho"); return; }
        b.title = b.title || ("Thẻ QR chấm công của " + (x.HoTen || "") + " — bấm để xem lớn · gửi Zalo · in");
        b.setAttribute("aria-label", "Thẻ QR chấm công của " + (x.HoTen || ""));
        b.onclick = function (e) {
            e.preventDefault(); e.stopPropagation(); css();
            var mo = function (m) { var da = m && x.DuAnId ? m[String(x.DuAnId).toUpperCase()] : null; anhThe(x, da || { MaDuAn: x.MaDuAn || "", TenDuAn: x.TenDuAn || "" }); };
            qrMa().then(mo, function () { mo(null); });
        };
        if (!("IntersectionObserver" in window)) return qrNgVe(b, x);
        if (!_qrNgIo) _qrNgIo = new IntersectionObserver(function (es) { es.forEach(function (e) { if (e.isIntersecting) { _qrNgIo.unobserve(e.target); qrNgVe(e.target, e.target._sbqrng); } }); }, { rootMargin: "300px 0px" });
        b._sbqrng = x; _qrNgIo.observe(b);
    }
    function qrNgQuet() {
        var ds = document.querySelectorAll(".sbqr-nho[data-sbqr-ns]:not([data-sbqr-ok])"); if (!ds.length) return;
        qrCss();
        var khongDa = [];
        Array.prototype.forEach.call(ds, function (b) {
            b.setAttribute("data-sbqr-ok", "1"); b.classList.add("cho");
            var ns = String(b.getAttribute("data-sbqr-ns") || "").toUpperCase(), da = b.getAttribute("data-sbqr-nda");
            if (da) qrNgTheoDa(da).then(function (m) { qrNgGan(b, m[ns]); });
            else khongDa.push(b);
        });
        if (!khongDa.length) return;
        var ids = []; khongDa.forEach(function (b) { var i = String(b.getAttribute("data-sbqr-ns")).toUpperCase(); if (ids.indexOf(i) < 0) ids.push(i); });
        qrNgTheoNguoi(ids);
        khongDa.forEach(function (b) { var i = String(b.getAttribute("data-sbqr-ns")).toUpperCase(); _qrNgNs[i].then(function (x) { qrNgGan(b, x); }); });
    }
    function qrHen() { if (!_qrHen) _qrHen = setTimeout(function () { qrQuet(); qrNgQuet(); }, 120); }
    window.SBChamNhanh.qrNguoi = qrNguoiHtml;
    window.SBChamNhanh.qrNho = qrNhoHtml;
    window.SBChamNhanh.hangDoi = HD;   // 07/12 Đợt 3: hàng đợi offline dùng chung (Nhập nhanh sản lượng)
    window.SBChamNhanh.quyenDa = quyenDa;
    window.SBChamNhanh.qrQuet = qrHen;
    if (!CFG && window.MutationObserver) {
        var qrMo = function () { new MutationObserver(function (ms) { for (var i = 0; i < ms.length; i++) if (ms[i].addedNodes.length) { qrHen(); return; } }).observe(document.body, { childList: true, subtree: true }); qrHen(); };
        if (document.body) qrMo(); else document.addEventListener("DOMContentLoaded", qrMo);
    }

})();
