/* =====================================================================================
 * 07/12/2026 — SỬA CHẤM CÔNG TẠI CHỖ (thao tác nhanh trên danh sách) — window.SBCcSua / window.sbCcSuaNhanh(opt)
 * Chủ dự án: «cho phép cập nhật chấm công trực tiếp trên thao tác nhanh trên danh sách … Nếu chưa chi thì cho phép
 * cập nhật, chi rồi, thì lưu lại lịch sử cập nhật».
 *  - Mở từ: Bảng công (/BangCong, nút ⚡ dòng), Phân công dự án (cột thao tác «Sửa công»), Chấm công nhanh (tab Vào/ra, nút ✎ từng người),
 *    lưới Chấm công lao động (/ChamCongNhanSuDuAn dùng SBCcSua.lyDo khi tháng đã chốt).
 *  - Đọc: /ChamCongNhanSuDuAn/GetListChamCongNew (cùng nguồn lưới sản lượng) · Ghi: /ChamCongNhanSuDuAn/UpdateChamCongGrid (đường lưu sẵn có,
 *    BE ghi lịch sử theo ô CL_CHAMCONG_O_LS) · Lịch sử: /ChamCongNhanSuDuAn/LichSuO. Không quyền mới, không controller mới.
 *  - Tháng CHƯA chốt / chi: sửa thẳng. Tháng ĐÃ chốt / chi (DaChi): vẫn sửa, bắt buộc lý do; BE giữ nguyên số tiền đã chi,
 *    ghi lịch sử kèm lý do (SauChi), dòng đã sửa sau chi tô đỏ; bảng lương CL tháng chốt tự đánh dấu «Lệch số chốt».
 *  opt = { duAnId, tenDuAn?, noiLamViecId?, ngay? (yyyy-mm-dd), nhanSuId?, hoTen?, neo?, xong?: fn, host?: phần tử }
 *  07/12: opt.host → gắn NHÚNG vào phần tử đó (ngăn dưới dòng dự án ở Phân công dự án), không lớp phủ; SBCcSua.dong(boQuaHoi) / soDoi() cho nơi nhúng.
 * ===================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBCcSua) return;
    var URL_DS = "/ChamCongNhanSuDuAn/GetListChamCongNew", URL_LUU = "/ChamCongNhanSuDuAn/UpdateChamCongGrid",
        URL_NLV = "/ChamCongNhanSuDuAn/GetListNoiLamViecByDuAnId_Combobox", URL_LS = "/ChamCongNhanSuDuAn/LichSuO";
    var TRUONG = [["TGian", "Giờ"], ["KLuong", "Khối lượng"], ["OT_TGian", "OT giờ"], ["OT_KLuong", "OT KL"]];
    var TEN_TRUONG = { TGian: "Giờ", KLuong: "Khối lượng", OT_TGian: "OT giờ", OT_KLuong: "OT khối lượng", TienThuongThem: "Thưởng thêm", NoiDung: "Nội dung", OT_NoiDung: "Nội dung OT", DinhMuc: "Định mức", DonVi: "Đơn vị", DonVi_GioCong: "Giờ công/đơn vị", MucCong: "Mức công", ThanhTien: "Thành tiền" };
    var lyDoNho = {};   // khoá (dự án|nơi làm việc|tháng) → { t: lý do, h: hết hạn } — hỏi 1 lần / 30 phút / tháng

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function ngayIso(v) {
        if (!v) return "";
        if (v instanceof Date) return v.getFullYear() + "-" + ("0" + (v.getMonth() + 1)).slice(-2) + "-" + ("0" + v.getDate()).slice(-2);
        var s = String(v), m = /\/Date\((\d+)/.exec(s); if (m) return ngayIso(new Date(+m[1]));
        m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s); if (m) return m[1] + "-" + m[2] + "-" + m[3];
        m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})/.exec(s); if (m) return m[3] + "-" + ("0" + m[2]).slice(-2) + "-" + ("0" + m[1]).slice(-2);
        return s.slice(0, 10);
    }
    function ngayVN(iso) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(iso || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function so(v) { if (v === "" || v == null) return null; var n = parseFloat(String(v).replace(/\s/g, "").replace(",", ".")); return isNaN(n) ? null : n; }
    function hienSo(v) { return v == null || v === "" ? "" : String(+(+v).toFixed(4)).replace(".", ","); }
    function bang(a, b) { return (a == null ? null : +a) === (b == null ? null : +b); }
    function tb(m, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(m); else alert(m); } else if (w.showSuccessNotify) showSuccessNotify(m); }
    function dong1(id) { return String(id || "").toLowerCase(); }

    var css = "" +
        ".ccs-nen{position:fixed;inset:0;z-index:10080;background:rgba(15,23,42,.38);display:flex;justify-content:flex-end}" +
        ".ccs{background:var(--bg-color,#fff);width:min(560px,100vw);height:100%;display:flex;flex-direction:column;box-shadow:-8px 0 28px rgba(15,23,42,.18);border-radius:var(--sb-bo-khung,10px) 0 0 var(--sb-bo-khung,10px);color:var(--text-title-color,#1e293b)}" +
        ".ccs-dau{display:flex;align-items:center;gap:10px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e3e8f0)}" +
        ".ccs-dau .tt{flex:1;min-width:0}.ccs-dau b{display:block;font-size:16px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
        ".ccs-dau small{display:block;font-size:13px;color:var(--font-color,#64748b);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
        ".ccs-x{width:41px;height:41px;flex:0 0 41px;border:1px solid var(--border-color,#e3e8f0);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--font-color,#64748b);font-size:18px;line-height:1}" +
        ".ccs-x:hover{color:var(--color-danger-text,#dc2626);border-color:var(--danger-color,#dc2626)}" +
        ".ccs-loc{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:10px 14px;border-bottom:1px solid var(--border-color,#e3e8f0)}" +
        ".ccs-loc label{display:flex;flex-direction:column;gap:3px;font-size:12px;color:var(--font-color,#64748b);min-width:0}" +
        ".ccs-loc select,.ccs-loc input{min-height:41px;border:1px solid var(--border-color,#d7dee8);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bg-card, #fff);font-size:14px;color:inherit;width:100%;min-width:0}" +
        ".ccs-loc .rong{grid-column:1/-1}" +
        ".ccs-loc .k-widget,.ccs-loc .k-datepicker{width:100%!important;min-width:0!important}" +
        ".ccs-chi{margin:10px 14px 0;padding:10px 12px;border-radius:var(--sb-bo-o,8px);background:rgba(220,38,38,.06);border:1px solid rgba(220,38,38,.35);font-size:13px;line-height:1.45}" +
        ".ccs-chi b{color:var(--color-danger-text,#dc2626)}" +
        ".ccs-than{flex:1;overflow:auto;padding:6px 14px 14px}" +
        ".ccs-nen.ccs-nhung{position:static;inset:auto;z-index:auto;background:none;display:block}.ccs-nhung .ccs{width:auto;height:auto;box-shadow:none;border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#e3e8f0)}.ccs-nhung .ccs-dau{display:none}.ccs-nhung .ccs-than{max-height:min(60vh,560px)}" +
        ".ccs-rong{min-height:240px;display:flex;align-items:center;justify-content:center;text-align:center;color:var(--font-color,#64748b);font-size:14px;padding:20px}" +
        ".ccs-ng{margin-top:10px;border:1px solid var(--border-color,#e3e8f0);border-radius:var(--sb-bo-khung,10px);overflow:hidden}" +
        ".ccs-ng>.ten{padding:8px 12px;background:var(--bg-hover,#f6f8fb);font-weight:600;font-size:14px;display:flex;gap:8px;align-items:center}" +
        ".ccs-ng>.ten small{font-weight:400;color:var(--font-color,#64748b)}" +
        ".ccs-cv{padding:8px 12px;border-top:1px solid var(--border-color,#eef1f5)}" +
        ".ccs-cv .cv{display:flex;align-items:center;gap:8px;font-size:13px;margin-bottom:6px;min-width:0}" +
        ".ccs-cv .cv span{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
        ".ccs-cv .cv .tien{flex:0 0 auto;color:var(--font-color,#64748b)}" +
        ".ccs-cv .the{flex:0 0 auto;font-size:12px;padding:1px 6px;border-radius:6px;background:rgba(220,38,38,.1);color:var(--color-danger-text,#dc2626)}" +
        ".ccs-cv.saucchi{box-shadow:inset 3px 0 0 var(--danger-color,#dc2626)}" +
        ".ccs-o{display:grid;grid-template-columns:repeat(4,minmax(0,1fr)) 41px;gap:8px;align-items:end}" +
        ".ccs-o label{display:flex;flex-direction:column;gap:2px;font-size:12px;color:var(--font-color,#64748b);min-width:0}" +
        ".ccs-o input{min-height:41px;width:100%;min-width:0;border:1px solid var(--border-color,#d7dee8);border-radius:var(--sb-bo-o,8px);padding:0 8px;text-align:right;font-size:14px;color:inherit;background:var(--bg-card, #fff)}" +
        ".ccs-o input.doi{border-color:var(--primary-color,#4B69BD);background:rgba(75,105,189,.06);font-weight:600}" +
        ".ccs-o button{height:41px;border:1px solid var(--border-color,#e3e8f0);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--primary-color,#4B69BD)}" +
        ".ccs-ls{margin-top:8px;font-size:12.5px;border-left:2px solid var(--border-color,#e3e8f0);padding-left:10px}" +
        ".ccs-ls div{padding:4px 0;display:flex;gap:8px;align-items:baseline;flex-wrap:wrap}" +
        ".ccs-ls .sc{color:var(--color-danger-text,#dc2626)}" +
        ".ccs-ls button{min-height:30px;border:1px solid var(--border-color,#e3e8f0);border-radius:6px;background:var(--bg-card, #fff);color:var(--primary-color,#4B69BD);font-size:12px;padding:0 8px}" +
        ".ccs-chan{display:flex;align-items:center;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#e3e8f0);background:var(--bg-color,#fff)}" +
        ".ccs-chan .dem{flex:1;font-size:13px;color:var(--font-color,#64748b);min-width:0}" +
        ".ccs-chan button{min-height:41px;min-width:max-content;padding:0 16px;border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d7dee8);background:var(--bg-card, #fff);color:var(--text-title-color,#1e293b);font-weight:600}" +
        ".ccs-chan button.chinh{border-color:var(--primary-color,#4B69BD);color:var(--primary-color,#4B69BD)}" +
        ".ccs-chan button:disabled{opacity:.5}" +
        ".ccs-hoi-nen{position:fixed;inset:0;z-index:10095;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
        ".ccs-hoi{background:var(--bg-card, #fff);border-radius:var(--sb-bo-khung,10px);width:min(460px,100%);box-shadow:0 18px 48px rgba(15,23,42,.25)}" +
        ".ccs-hoi .d{display:flex;align-items:center;gap:10px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e3e8f0)}.ccs-hoi .d b{flex:1;font-size:15px}" +
        ".ccs-hoi .n{padding:12px 14px;font-size:13.5px;line-height:1.5}" +
        ".ccs-hoi textarea{width:100%;min-height:84px;margin-top:8px;border:1px solid var(--border-color,#d7dee8);border-radius:var(--sb-bo-o,8px);padding:8px 10px;font-size:14px}" +
        ".ccs-hoi .goi{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px}.ccs-hoi .goi button{min-height:34px;border:1px solid var(--border-color,#d7dee8);border-radius:17px;background:var(--bg-card, #fff);font-size:12.5px;padding:0 12px}" +
        ".ccs-hoi .c{display:flex;justify-content:flex-end;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#e3e8f0)}" +
        ".ccs-hoi .c button{min-height:41px;min-width:max-content;padding:0 16px;border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d7dee8);background:var(--bg-card, #fff);font-weight:600}" +
        ".ccs-hoi .c button.chinh{border-color:var(--primary-color,#4B69BD);color:var(--primary-color,#4B69BD)}" +
        "@media (max-width:767.98px){.ccs{width:100vw;border-radius:0}.ccs-loc{padding:10px}.ccs-than{padding:4px 10px 10px}" +
        ".ccs-o{grid-template-columns:repeat(2,minmax(0,1fr)) 41px}.ccs-o label:nth-child(3){grid-column:1}.ccs-o button{grid-row:1;grid-column:3}" +
        ".ccs-chan{padding:10px calc(10px + env(safe-area-inset-right,0px)) calc(10px + env(safe-area-inset-bottom,0px)) 10px}.ccs-chan button{flex:1 1 0}.ccs-chan .dem{flex:1 1 100%}.ccs-chan{flex-wrap:wrap}}" +
        ".sb-cc-dachi td{color:inherit}.sb-cc-sauchi>td{box-shadow:inset 3px 0 0 var(--danger-color,#dc2626)}" +
        /* 07/12: chip thiếu CCCD / SĐT + hộp bổ sung */
        ".ccs-thieu{display:inline-flex;align-items:center;gap:5px;min-height:26px;max-width:100%;padding:2px 9px;border:1px solid rgba(217,119,6,.45)!important;border-radius:13px!important;background:#fff7e8!important;color:#b45309!important;box-shadow:none!important;font-size:12px;font-weight:600;line-height:1.2;white-space:nowrap;cursor:pointer;vertical-align:middle}" +
        ".ccs-thieu:hover{background:var(--warning-bg, #fdecc8)!important;border-color:var(--warning-color, #d97706)!important}.ccs-thieu i{font-size:11px}" +
        ".ccs-lh .d b{display:flex;flex-direction:column;min-width:0}.ccs-lh .d small{font-weight:400;font-size:12.5px;color:var(--font-color,#64748b);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
        ".ccs-lh .lh-o{display:grid;grid-template-columns:1fr 1fr;gap:10px}.ccs-lh .lh-o label{display:flex;flex-direction:column;gap:4px;font-size:12.5px;color:var(--font-color,#64748b);min-width:0}" +
        ".ccs-lh .lh-o input{min-height:41px;width:100%;min-width:0;border:1px solid var(--border-color,#d7dee8);border-radius:var(--sb-bo-o,8px);padding:0 10px;font-size:15px;letter-spacing:.3px;color:var(--text-title-color,#1e293b);background:var(--bg-card, #fff)}" +
        ".ccs-lh .lh-o input.doi{border-color:var(--primary-color,#4B69BD);background:rgba(75,105,189,.06);font-weight:600}.ccs-lh .lh-o input.sai{border-color:var(--danger-color,#dc2626)}" +
        ".ccs-lh .lh-o input[readonly]{background:var(--bg-hover,#f6f8fb)}.ccs-lh .lh-loi{min-height:15px;font-size:12px;color:var(--color-danger-text,#dc2626)}" +
        ".ccs-lh .lh-tt{margin-top:6px;padding:8px 10px;border-radius:var(--sb-bo-o,8px);background:var(--bg-hover,#f6f8fb);font-size:13px}.ccs-lh .lh-tt.thieu{background:rgba(245,158,11,.1);color:#92400e}" +
        ".ccs-lh .lh-lsnut{margin-top:10px;min-height:34px;border:0;background:none;color:var(--primary-color,#4B69BD);font-size:13px;padding:0}" +
        ".ccs-lh .lh-ls{margin-top:6px;max-height:180px;overflow:auto;font-size:12.5px;border-left:2px solid var(--border-color,#e3e8f0);padding-left:10px}.ccs-lh .lh-ls>div{padding:3px 0}.ccs-lh .lh-ls .tg{color:var(--font-color,#64748b)}" +
        ".ccs-lh .c button[disabled]{opacity:.5;cursor:not-allowed}" +
        "@media (max-width:767.98px){.ccs-lh-nen{align-items:flex-end;padding:0}.ccs-lh{width:100%;border-radius:var(--sb-bo-khung,10px) var(--sb-bo-khung,10px) 0 0}.ccs-lh .lh-o{grid-template-columns:1fr}" +
        ".ccs-lh .c{padding-bottom:calc(10px + env(safe-area-inset-bottom,0px))}.ccs-lh .c button{flex:1 1 0}.ccs-thieu{min-height:32px;font-size:12px}}";
    function napCss() { if (!document.getElementById("ccsCss")) { var s = document.createElement("style"); s.id = "ccsCss"; s.textContent = css; document.head.appendChild(s); } }

    /* ---------- hộp hỏi lý do sửa sau chi ---------- */
    function lyDo(ctx, cb) {
        // ctx = { khoa, lyDoChot, ten }; cb(lyDo|null)
        napCss();
        var k = ctx && ctx.khoa, nho = k && lyDoNho[k];
        if (nho && nho.h > Date.now() && !ctx.hoiLai) { cb(nho.t); return; }
        var nen = document.createElement("div"); nen.className = "ccs-hoi-nen";
        nen.innerHTML = "<div class='ccs-hoi' role='dialog' aria-modal='true' aria-label='Lý do sửa sau khi đã chi'><div class='d'><i class='fas fa-history' style='color:var(--color-danger-text,#dc2626)' aria-hidden='true'></i><b>Sửa chấm công tháng đã chốt / chi</b><button type='button' class='ccs-x' data-x aria-label='Đóng'>✕</button></div>" +
            "<div class='n'>" + (ctx && ctx.lyDoChot ? "<b>" + esc(ctx.lyDoChot) + "</b>. " : "") + "Vẫn sửa được, <b>số tiền đã chi giữ nguyên</b>; mỗi ô đổi được lưu lịch sử (ai, khi nào, cũ → mới, lý do), phục hồi được, bảng lương đánh dấu đỏ chỗ lệch." +
            "<textarea maxlength='500' placeholder='Lý do sửa (bắt buộc)…'></textarea>" +
            "<div class='goi'><button type='button'>Bổ sung công bị thiếu</button><button type='button'>Sửa nhầm số</button><button type='button'>Điều chỉnh theo nghiệm thu</button><button type='button'>Theo xác nhận của đội</button></div></div>" +
            "<div class='c'><button type='button' data-x>Huỷ</button><button type='button' class='chinh' data-ok>Ghi lý do &amp; lưu</button></div></div>";
        document.body.appendChild(nen);
        var ta = nen.querySelector("textarea"); ta.value = nho ? nho.t : ""; setTimeout(function () { ta.focus(); }, 30);
        function xong(v) { document.removeEventListener("keydown", phim, true); nen.remove(); cb(v); }
        function phim(e) { if (e.key === "Escape") { e.stopPropagation(); e.preventDefault(); xong(null); } }
        document.addEventListener("keydown", phim, true);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) xong(null); });
        nen.querySelectorAll("[data-x]").forEach(function (b) { b.onclick = function () { xong(null); }; });
        nen.querySelectorAll(".goi button").forEach(function (b) { b.onclick = function () { ta.value = (ta.value.trim() ? ta.value.trim() + "; " : "") + b.textContent; ta.focus(); }; });
        nen.querySelector("[data-ok]").onclick = function () {
            var v = ta.value.trim();
            if (v.length < 3) { ta.focus(); ta.style.borderColor = "var(--danger-color,#dc2626)"; return; }
            if (k) lyDoNho[k] = { t: v, h: Date.now() + 30 * 60000 };
            xong(v);
        };
    }
    function khoaThang(duAnId, nlvId, ngay) { return dong1(duAnId) + "|" + dong1(nlvId) + "|" + String(ngayIso(ngay)).slice(0, 7); }

    /* ---------- lưu 1 dòng qua đường sẵn có, tự xử lý hỏi lý do / xoá kèm chứng từ ---------- */
    function luuDong(r, tuy) {
        // r: dòng lưới (đủ trường như tuDongLuuChamCong); tuy = { lyDo, xoaKemCt }
        tuy = tuy || {};
        var p = $.extend({}, r);
        ["DaChi", "LyDoChot", "SuaSauChi", "_goc", "uid", "dirty", "dirtyFields"].forEach(function (k) { delete p[k]; });
        p.NgayChamCong = ngayIso(r.NgayChamCong) || null;
        p.XoaKemChungTu = !!tuy.xoaKemCt; p.LyDoSauChi = tuy.lyDo || null;
        return $.ajax({ url: URL_LUU, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(p) }).then(function (res) {
            var m = (res && res.Message) || "";
            if (res && res.IsSuccess) return { ok: true };
            if (m.indexOf("[CAN_LY_DO_SAU_CHI]") >= 0 && !tuy.daHoi) {
                var d = $.Deferred();
                lyDo({ khoa: khoaThang(r.DuAnId, r.NoiLamViecId, r.NgayChamCong), lyDoChot: m.replace("[CAN_LY_DO_SAU_CHI]", "").split(".")[0].trim(), hoiLai: true }, function (v) {
                    if (!v) d.resolve({ ok: false, huy: true, msg: "Chưa ghi lý do — chưa lưu." }); else luuDong(r, $.extend({}, tuy, { lyDo: v, daHoi: true })).then(d.resolve);
                });
                return d.promise();
            }
            if (m.indexOf("[XOA_KEM_CHUNG_TU]") >= 0 && !tuy.xoaKemCt) {
                if (confirm(m.replace("[XOA_KEM_CHUNG_TU]", "").trim() + "\n\nVẫn xoá số?")) return luuDong(r, $.extend({}, tuy, { xoaKemCt: true }));
                return { ok: false, huy: true, msg: "Đã giữ lại số (còn chứng từ)." };
            }
            return { ok: false, msg: m || "Lưu chấm công không thành công." };
        }, function (x) { return $.Deferred().resolve({ ok: false, msg: "Lỗi kết nối khi lưu (" + (x && x.status) + ")." }).promise(); });
    }

    /* ---------- bảng sửa nhanh ---------- */
    var st = null;
    function dong(boQuaHoi) {
        if (!st) return;
        if (boQuaHoi !== true && soDoi() && !confirm("Có " + soDoi() + " ô chưa lưu. Đóng và bỏ thay đổi?")) return;
        document.removeEventListener("keydown", st.phim, true);
        st.nen.remove(); var x = st.opt.xong, daLuu = st.daLuu; st = null;
        if (daLuu && typeof x === "function") try { x(); } catch (e) { }
    }
    function soDoi() {
        if (!st || !st.ds) return 0; var n = 0;
        st.ds.forEach(function (r) { TRUONG.forEach(function (t) { if (!bang(r._moi[t[0]], r[t[0]])) n++; }); });
        return n;
    }
    function capNhatChan() {
        var n = soDoi(), el = st.nen.querySelector(".ccs-chan");
        el.querySelector(".dem").textContent = n ? n + " ô đã đổi — chưa lưu" : (st.ds && st.ds.length ? "Sửa số rồi bấm Lưu (Ctrl+S)" : "");
        el.querySelector("[data-luu]").disabled = !n || st.dangLuu; el.querySelector("[data-bo]").disabled = !n || st.dangLuu;
    }
    function mo(opt) {
        opt = opt || {};
        if (!opt.duAnId) { tb("Chưa chọn dự án.", true); return; }
        if (st) { st.daLuu = false; dong(); if (st) return; }
        napCss();
        var nen = document.createElement("div"); nen.className = "ccs-nen" + (opt.host ? " ccs-nhung" : "");
        nen.innerHTML = "<div class='ccs' role='dialog' aria-modal='true' aria-label='Sửa chấm công tại chỗ'>" +
            "<div class='ccs-dau'><i class='fas fa-pen' style='color:var(--primary-color,#4B69BD)' aria-hidden='true'></i><div class='tt'><b>Sửa công " + esc(opt.hoTen || "") + "</b><small>" + esc(opt.tenDuAn || "Dự án") + "</small></div><button type='button' class='ccs-x' data-dong aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
            "<div class='ccs-loc'><label>Ngày<input type='date' class='ccs-ngay'></label><label>Nơi làm việc<select class='ccs-nlv'><option value=''>Đang tải…</option></select></label>" +
            "<label class='rong'>Người<select class='ccs-ns'><option value=''>Cả tổ</option></select></label></div>" +
            "<div class='ccs-chi' hidden></div><div class='ccs-than'><div class='ccs-rong'>Đang tải…</div></div>" +
            "<div class='ccs-chan'><span class='dem'></span><button type='button' data-bo disabled>Hoàn tác</button><button type='button' class='chinh' data-luu disabled><i class='fas fa-save' aria-hidden='true'></i> Lưu</button></div></div>";
        (opt.host || document.body).appendChild(nen);
        if (opt.host) nen.firstChild.removeAttribute("aria-modal");
        st = { opt: opt, nen: nen, ds: null, daLuu: false, nhanSuId: opt.nhanSuId || "" };
        var ngay = nen.querySelector(".ccs-ngay"); ngay.value = ngayIso(opt.ngay) || homNay();
        st.phim = function (e) {
            if (!st || document.querySelector(".ccs-hoi-nen")) return;
            if (e.key === "Escape") { e.preventDefault(); e.stopPropagation(); dong(); }
            else if ((e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S")) { e.preventDefault(); luu(); }
        };
        document.addEventListener("keydown", st.phim, true);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen && !opt.host) dong(); });
        nen.querySelector("[data-dong]").onclick = function () { dong(); };
        nen.querySelector("[data-luu]").onclick = luu;
        nen.querySelector("[data-bo]").onclick = function () { st.ds.forEach(function (r) { r._moi = {}; TRUONG.forEach(function (t) { r._moi[t[0]] = r[t[0]]; }); }); ve(); };
        $(ngay).on("change", function () { if (st) tai(); });
        nen.querySelector(".ccs-nlv").onchange = tai;
        nen.querySelector(".ccs-ns").onchange = function () { st.nhanSuId = this.value; ve(); };
        $.ajax({ url: URL_NLV, type: "POST", data: { Id: opt.duAnId }, dataType: "json" }).then(function (ds) {
            if (!st) return;
            var s = nen.querySelector(".ccs-nlv"); ds = ds || [];
            s.innerHTML = ds.length ? ds.map(function (x) { return "<option value='" + esc(x.Value) + "'>" + esc(x.Text) + "</option>"; }).join("") : "<option value=''>(chưa có nơi làm việc)</option>";
            if (opt.noiLamViecId) s.value = String(opt.noiLamViecId); if (!s.value && ds.length) s.value = ds[0].Value;
            s.closest("label").style.display = ds.length > 1 ? "" : "none";
            tai();
        }, function () { if (st) nen.querySelector(".ccs-than").innerHTML = "<div class='ccs-rong'>Không tải được nơi làm việc của dự án.</div>"; });
    }
    function tai() {
        if (!st) return;
        var nlv = st.nen.querySelector(".ccs-nlv").value, ngay = st.nen.querySelector(".ccs-ngay").value, than = st.nen.querySelector(".ccs-than");
        if (soDoi() && !confirm("Có ô chưa lưu. Tải lại và bỏ thay đổi?")) return;
        if (!nlv || !ngay) { than.innerHTML = "<div class='ccs-rong'>Chọn ngày và nơi làm việc.</div>"; st.ds = []; capNhatChan(); return; }
        than.innerHTML = "<div class='ccs-rong'>Đang tải…</div>";
        var so0 = st.lan = (st.lan || 0) + 1;
        $.ajax({ url: URL_DS, type: "POST", dataType: "json", data: { DuAnId: st.opt.duAnId, NoiLamViecId: nlv, NgayChamCong: ngay } }).then(function (r) {
            if (!st || so0 !== st.lan) return;
            if (r && r.Errors) { than.innerHTML = "<div class='ccs-rong'>" + esc(typeof r.Errors === "string" ? r.Errors : "Không tải được chấm công.") + "</div>"; return; }
            st.ds = (r && r.Data) || [];
            st.ds.forEach(function (x) { x._moi = {}; TRUONG.forEach(function (t) { x._moi[t[0]] = x[t[0]]; }); });
            var ng = {}, sel = st.nen.querySelector(".ccs-ns"), cu = st.nhanSuId;
            st.ds.forEach(function (x) { ng[dong1(x.NhanSuId)] = x.NhanSuHienThi || x.HoTen; });
            sel.innerHTML = "<option value=''>Cả tổ (" + Object.keys(ng).length + " người)</option>" + Object.keys(ng).map(function (k) { return "<option value='" + esc(k) + "'>" + esc(ng[k]) + "</option>"; }).join("");
            sel.value = dong1(cu); if (sel.value !== dong1(cu)) { sel.value = ""; st.nhanSuId = ""; }
            ve();
        }, function (x) { if (st && so0 === st.lan) than.innerHTML = "<div class='ccs-rong'>Không tải được chấm công (" + esc(x && x.status) + ").</div>"; });
    }
    function ve() {
        if (!st) return;
        var than = st.nen.querySelector(".ccs-than"), chi = st.nen.querySelector(".ccs-chi"), ns = dong1(st.nhanSuId);
        var ds = (st.ds || []).filter(function (x) { return !ns || dong1(x.NhanSuId) === ns; });
        var d0 = (st.ds || [])[0];
        if (d0 && d0.DaChi) {
            chi.hidden = false;
            chi.innerHTML = "<b><i class='fas fa-lock' aria-hidden='true'></i> " + esc(d0.LyDoChot || "Tháng đã chốt / chi") + "</b> — vẫn sửa được, cần ghi lý do. Số tiền đã chi giữ nguyên; mỗi lần sửa lưu lịch sử, phục hồi được, bảng lương đánh dấu đỏ chỗ lệch.";
        } else chi.hidden = true;
        var tenNg = st.nen.querySelector(".ccs-dau small");
        tenNg.textContent = (st.opt.tenDuAn || "Dự án") + " · " + ngayVN(st.nen.querySelector(".ccs-ngay").value);
        if (!ds.length) { than.innerHTML = "<div class='ccs-rong'>" + (st.ds && st.ds.length ? "Người này chưa có công việc được phân công ở nơi làm việc này." : "Chưa có người lao động được phân công ở nơi làm việc này.") + "</div>"; capNhatChan(); return; }
        var nhom = [], theo = {};
        ds.forEach(function (x) { var k = dong1(x.NhanSuId); if (!theo[k]) { theo[k] = { ten: x.NhanSuHienThi || x.HoTen, ds: [] }; nhom.push(theo[k]); } theo[k].ds.push(x); });
        than.innerHTML = nhom.map(function (g) {
            var tong = g.ds.reduce(function (a, x) { return a + (+x.TGian || 0); }, 0);
            return "<div class='ccs-ng'><div class='ten'>" + esc(g.ten) + (tong ? "<small>" + hienSo(tong) + " giờ</small>" : "") + "</div>" + g.ds.map(function (x) {
                var i = st.ds.indexOf(x);
                return "<div class='ccs-cv" + (x.SuaSauChi ? " saucchi" : "") + "' data-i='" + i + "'><div class='cv'><span title='" + esc(x.CongViec) + "'>" + esc(x.CongViec || "Công việc") + "</span>" +
                    (x.SuaSauChi ? "<em class='the' title='Đã có lần sửa sau khi chi — xem lịch sử'>sửa sau chi</em>" : "") +
                    (x.ThanhTien ? "<span class='tien'>" + (w.kendo ? kendo.toString(+x.ThanhTien, "n0") : Math.round(x.ThanhTien)) + " đ</span>" : "") + "</div>" +
                    "<div class='ccs-o'>" + TRUONG.map(function (t) {
                        var v = x._moi[t[0]];
                        return "<label>" + t[1] + "<input inputmode='decimal' autocomplete='off' data-t='" + t[0] + "' value='" + esc(hienSo(v)) + "'" + (bang(v, x[t[0]]) ? "" : " class='doi'") + " aria-label='" + t[1] + " — " + esc(x.CongViec) + "'></label>";
                    }).join("") + "<button type='button' data-ls title='Lịch sử sửa ô (phục hồi theo lần)' aria-label='Lịch sử'><i class='fas fa-history' aria-hidden='true'></i></button></div><div class='ccs-lsk'></div></div>";
            }).join("") + "</div>";
        }).join("");
        than.querySelectorAll(".ccs-o input").forEach(function (ip) {
            ip.addEventListener("input", function () {
                var r = st.ds[+ip.closest(".ccs-cv").dataset.i], t = ip.dataset.t; r._moi[t] = so(ip.value);
                ip.classList.toggle("doi", !bang(r._moi[t], r[t])); capNhatChan();
            });
            ip.addEventListener("focus", function () { ip.select(); });
            ip.addEventListener("keydown", function (e) {
                if (e.key !== "Enter" && e.key !== "ArrowDown" && e.key !== "ArrowUp") return;
                var tat = Array.prototype.slice.call(than.querySelectorAll(".ccs-o input[data-t='" + ip.dataset.t + "']")), j = tat.indexOf(ip) + (e.key === "ArrowUp" ? -1 : 1);
                if (tat[j]) { e.preventDefault(); tat[j].focus(); }
            });
        });
        than.querySelectorAll("[data-ls]").forEach(function (b) { b.onclick = function () { lichSu(b.closest(".ccs-cv")); }; });
        capNhatChan();
    }
    function lichSu(o) {
        var r = st.ds[+o.dataset.i], k = o.querySelector(".ccs-lsk");
        if (k.innerHTML) { k.innerHTML = ""; return; }
        k.innerHTML = "<div class='ccs-ls'><div>Đang tải lịch sử…</div></div>";
        $.ajax({ url: URL_LS, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify({ Ids: [r.Id] }) }).then(function (res) {
            var ds = (res && res.Data) || [];
            if (!ds.length) { k.innerHTML = "<div class='ccs-ls'><div>Chưa có lần sửa nào.</div></div>"; return; }
            k.innerHTML = "<div class='ccs-ls'>" + ds.slice(0, 30).map(function (l, i) {
                var coPh = TRUONG.some(function (t) { return t[0] === l.Truong; });
                return "<div" + (l.SauChi ? " class='sc'" : "") + "><span>" + esc(String(l.ThoiGian || "").slice(0, 16).replace("T", " ")) + " · " + esc(l.TenNguoi || l.Nguoi || "") + "</span><b>" + esc(TEN_TRUONG[l.Truong] || l.Truong) + "</b> " + esc(l.Cu == null ? "trống" : l.Cu) + " → " + esc(l.Moi == null ? "trống" : l.Moi) +
                    (l.SauChi ? " <em>· sửa sau chi</em>" : "") + (l.LyDo ? " <i>«" + esc(l.LyDo) + "»</i>" : "") +
                    (coPh ? " <button type='button' data-ph='" + i + "' title='Đặt lại giá trị trước lần sửa này (bấm Lưu để ghi)'>Phục hồi</button>" : "") + "</div>";
            }).join("") + "</div>";
            k.querySelectorAll("[data-ph]").forEach(function (b) {
                b.onclick = function () {
                    var l = ds[+b.dataset.ph], ip = o.querySelector("input[data-t='" + l.Truong + "']"); if (!ip) return;
                    ip.value = hienSo(so(l.Cu)); ip.dispatchEvent(new Event("input")); ip.focus();
                };
            });
        }, function () { k.innerHTML = "<div class='ccs-ls'><div>Không tải được lịch sử.</div></div>"; });
    }
    function luu() {
        if (!st || st.dangLuu) return;
        var doi = st.ds.filter(function (r) { return TRUONG.some(function (t) { return !bang(r._moi[t[0]], r[t[0]]); }); });
        if (!doi.length) return;
        var r0 = doi[0];
        function chay(ld) {
            st.dangLuu = true; capNhatChan();
            var loi = [], i = 0, ok = 0;
            (function tiep() {
                if (!st) return;
                if (i >= doi.length) {
                    st.dangLuu = false;
                    if (ok) { st.daLuu = true; tb("Đã lưu " + ok + " dòng chấm công" + (ld ? " (đã ghi lịch sử sửa sau chi)" : "") + "."); }
                    if (loi.length) tb(loi.join("\n"), true);
                    // lưu hết → tải lại (thành tiền / cờ «sửa sau chi» mới) + báo màn gọi; còn lỗi → giữ các ô chưa lưu để sửa tiếp
                    if (ok && !loi.length) { var x = st.opt.xong; st.ds = null; tai(); if (typeof x === "function") try { x(); } catch (e) { } st.daLuu = false; }
                    else ve();
                    return;
                }
                var r = doi[i++], gui = $.extend({}, r); TRUONG.forEach(function (t) { gui[t[0]] = r._moi[t[0]]; }); delete gui._moi;
                luuDong(gui, { lyDo: ld }).then(function (kq) {
                    if (kq.ok) { ok++; r._daLuu = true; TRUONG.forEach(function (t) { r[t[0]] = r._moi[t[0]]; }); }
                    else if (!kq.huy || !loi.length) loi.push((r.HoTen || "") + " · " + (r.CongViec || "") + ": " + kq.msg);
                    tiep();
                });
            })();
        }
        if (r0.DaChi) lyDo({ khoa: khoaThang(r0.DuAnId, r0.NoiLamViecId, r0.NgayChamCong), lyDoChot: r0.LyDoChot }, function (v) { if (v && st) chay(v); });
        else chay(null);
    }

    /* ---------- 07/12: BỔ SUNG CCCD / SĐT NGƯỜI LAO ĐỘNG TẠI CHỖ (nhập sản lượng, phân công, duyệt danh sách dự án) ----------
       SBCcSua.lienHe({duAnId, nhanSuId | dangKyId, hoTen, cccd?, sdt?, xong(kq)}) — hộp nhỏ, ✕ / Esc / bấm nền đóng.
       SBCcSua.lienHeDs(duAnId, nhanSuIds, dangKyIds) → Deferred(map id thường → {ThieuCCCD, ThieuSDT, SaiCCCD, SaiSDT, CCCD, SDT, CoQuyen}).
       SBCcSua.chipThieu(duAnId, r, loai) → nút «⚠ Thiếu CCCD · SĐT» (rỗng khi đủ); bấm nút có data-lh-da tự mở hộp (bắt sự kiện chung).
       Lưu qua /ChamCongNhanVien/ChamNhanhApi/lh-luu → dbo.sp_CL_NS_LienHe (quyền chấm hộ / Phân công dự án / Thông tin nhân sự; nhật ký + phục hồi
       ở Nhân sự › Quản lý nhanh). Lưu xong phát sự kiện document «sb:lienhe» {detail: {loai, id, CCCD, SDT}}. */
    var LH_API = "/ChamCongNhanVien/ChamNhanhApi/";
    function lhApi(lenh, d) {
        return $.ajax({ url: LH_API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && (x.status === 200 || x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Không kết nối được máy chủ."); });
    }
    function chuanSo(s, loai) {
        var x = String(s == null ? "" : s).replace(/[\s.\-()\/ ]/g, "");
        if (loai === "SDT") { if (x.charAt(0) === "+") x = x.slice(1); if (/^84\d{9}$/.test(x)) x = "0" + x.slice(2); }
        return x;
    }
    function kiemSo(x, loai) {
        if (!x) return "";
        if (loai === "CCCD") return /^(\d{12}|\d{9})$/.test(x) ? "" : "CCCD phải đủ 12 chữ số (hoặc CMND cũ 9 chữ số).";
        return /^0\d{9}$/.test(x) ? "" : "Số điện thoại phải đủ 10 chữ số, bắt đầu bằng 0.";
    }
    function tinhThieu(c, s) {
        c = chuanSo(c, "CCCD"); s = chuanSo(s, "SDT");
        return { ThieuCCCD: !c, ThieuSDT: !s, SaiCCCD: !!c && !!kiemSo(c, "CCCD"), SaiSDT: !!s && !!kiemSo(s, "SDT") };
    }
    function nhanThieu(r) {
        var a = [];
        if (r.ThieuCCCD) a.push("CCCD"); else if (r.SaiCCCD) a.push("CCCD sai");
        if (r.ThieuSDT) a.push("SĐT"); else if (r.SaiSDT) a.push("SĐT sai");
        return a;
    }
    // «Thiếu CCCD · SĐT» / «Thiếu SĐT» / «CCCD sai» / «Thiếu SĐT · CCCD sai»
    function chuThieu(r) {
        var thieu = [], sai = [];
        if (r.ThieuCCCD) thieu.push("CCCD"); else if (r.SaiCCCD) sai.push("CCCD sai");
        if (r.ThieuSDT) thieu.push("SĐT"); else if (r.SaiSDT) sai.push("SĐT sai");
        return (thieu.length ? ["Thiếu " + thieu.join(" · ")] : []).concat(sai).join(" · ");
    }
    function chipThieu(duAnId, r, loai) {
        if (!r) return "";
        var a = nhanThieu(r); if (!a.length) return "";
        var id = r.Id || r.NhanSuId || r.DangKyId, dk = (loai || r.Loai) === "DK";
        return "<button type='button' class='ccs-thieu' data-lh-da='" + esc(duAnId) + "' data-lh-" + (dk ? "dk" : "ns") + "='" + esc(id) + "' data-lh-ten='" + esc(r.HoTen || "") +
            "' title='Bấm để bổ sung ngay " + esc(a.join(", ")) + "'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> " + chuThieu(r) + "</button>";
    }
    function lienHeDs(duAnId, nhanSuIds, dangKyIds) {
        var ns = (nhanSuIds || []).filter(Boolean), dk = (dangKyIds || []).filter(Boolean), map = {};
        if (!ns.length && !dk.length) return $.Deferred().resolve(map).promise();
        return lhApi("lh-ds", { DuAnId: duAnId || null, NhanSuIds: ns, DangKyIds: dk }).then(function (ds) {
            (ds || []).forEach(function (r) { map[dong1(r.Id)] = r; }); return map;
        }, function () { return map; });
    }
    function lienHe(opt) {
        opt = opt || {}; napCss();
        var laDk = !opt.nhanSuId && !!opt.dangKyId, id = opt.nhanSuId || opt.dangKyId;
        if (!id) return;
        var nen = document.createElement("div"); nen.className = "ccs-hoi-nen ccs-lh-nen";
        nen.innerHTML = "<div class='ccs-hoi ccs-lh' role='dialog' aria-modal='true' aria-label='Bổ sung CCCD và số điện thoại'>" +
            "<div class='d'><i class='fas fa-id-card' style='color:var(--primary-color,#4B69BD)' aria-hidden='true'></i><b>Bổ sung CCCD · SĐT<small>" + esc(opt.hoTen || "") + (laDk ? " · phiếu đăng ký" : "") + "</small></b>" +
            "<button type='button' class='ccs-x' data-x aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
            "<div class='n'><div class='lh-o'><label>Số CCCD / CMND<input type='text' inputmode='numeric' autocomplete='off' maxlength='20' data-lh='CCCD' placeholder='12 chữ số'><span class='lh-loi' data-loi='CCCD'></span></label>" +
            "<label>Số điện thoại<input type='tel' inputmode='tel' autocomplete='off' maxlength='20' data-lh='SDT' placeholder='0xxxxxxxxx'><span class='lh-loi' data-loi='SDT'></span></label></div>" +
            "<div class='lh-tt' data-tt>Đang tải…</div>" +
            "<button type='button' class='lh-lsnut' data-ls><i class='fas fa-history' aria-hidden='true'></i> Lịch sử sửa</button><div class='lh-ls' data-lsds hidden></div></div>" +
            "<div class='c'><button type='button' data-x>Đóng</button><button type='button' class='chinh' data-ok disabled><i class='fas fa-save' aria-hidden='true'></i> Lưu</button></div></div>";
        document.body.appendChild(nen);
        var oC = nen.querySelector("[data-lh=CCCD]"), oS = nen.querySelector("[data-lh=SDT]"), nut = nen.querySelector("[data-ok]"), tt = nen.querySelector("[data-tt]"), goc = { c: "", s: "" }, coQuyen = false, dangLuu = false;
        function dong() { document.removeEventListener("keydown", phim, true); nen.remove(); }
        function phim(e) { if (e.key === "Escape") { e.stopPropagation(); e.preventDefault(); dong(); } else if (e.key === "Enter" && e.target.tagName === "INPUT") { e.preventDefault(); luu(); } }
        document.addEventListener("keydown", phim, true);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        nen.querySelectorAll("[data-x]").forEach(function (b) { b.onclick = dong; });
        function kiem() {
            var c = chuanSo(oC.value, "CCCD"), s = chuanSo(oS.value, "SDT"), lc = kiemSo(c, "CCCD"), ls = kiemSo(s, "SDT");
            nen.querySelector("[data-loi=CCCD]").textContent = lc; nen.querySelector("[data-loi=SDT]").textContent = ls;
            oC.classList.toggle("sai", !!lc); oS.classList.toggle("sai", !!ls);
            oC.classList.toggle("doi", !lc && c !== goc.c); oS.classList.toggle("doi", !ls && s !== goc.s);
            var doi = (c && c !== goc.c) || (s && s !== goc.s);
            nut.disabled = !coQuyen || dangLuu || !!lc || !!ls || !doi;
            return { c: c, s: s, ok: !lc && !ls && doi };
        }
        oC.addEventListener("input", kiem); oS.addEventListener("input", kiem);
        oC.addEventListener("blur", function () { var c = chuanSo(oC.value, "CCCD"); if (!kiemSo(c, "CCCD")) oC.value = c; kiem(); });
        oS.addEventListener("blur", function () { var s = chuanSo(oS.value, "SDT"); if (!kiemSo(s, "SDT")) oS.value = s; kiem(); });
        function hienTt(r) {
            goc.c = chuanSo(r.CCCD, "CCCD"); goc.s = chuanSo(r.SDT, "SDT"); coQuyen = !!r.CoQuyen;
            oC.value = r.CCCD || ""; oS.value = r.SDT || "";
            var a = nhanThieu($.extend(tinhThieu(r.CCCD, r.SDT), {}));
            tt.className = "lh-tt" + (a.length ? " thieu" : "");
            tt.innerHTML = !coQuyen ? "<i class='fas fa-lock' aria-hidden='true'></i> Bạn chỉ xem được — cần quyền chấm hộ / cập nhật chấm công dự án hoặc Phân công dự án để bổ sung."
                : a.length ? "<i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Còn thiếu / sai: <b>" + esc(a.join(", ")) + "</b>. Nhập rồi bấm Lưu (Enter)."
                    : "<i class='fas fa-check-circle' aria-hidden='true'></i> Đã đủ CCCD và số điện thoại — có thể sửa nếu sai.";
            oC.readOnly = oS.readOnly = !coQuyen;
            kiem(); if (coQuyen) setTimeout(function () { (a.indexOf("CCCD") >= 0 || !goc.c ? oC : oS).focus(); }, 30);
        }
        var ds = laDk ? { DangKyIds: [id] } : { NhanSuIds: [id] };
        lhApi("lh-ds", $.extend({ DuAnId: opt.duAnId || null }, ds)).then(function (kq) {
            var r = (kq || [])[0]; if (!r) { tt.textContent = "Không tìm thấy hồ sơ người lao động."; return; }
            if (!opt.hoTen && r.HoTen) nen.querySelector(".d small").textContent = r.HoTen + (laDk ? " · phiếu đăng ký" : "");
            hienTt(r);
        }, function (m) { tt.className = "lh-tt thieu"; tt.textContent = m; });
        nen.querySelector("[data-ls]").onclick = function () {
            var box = nen.querySelector("[data-lsds]"); if (!box.hidden) { box.hidden = true; return; }
            box.hidden = false; box.innerHTML = "Đang tải…";
            lhApi("lh-ls", laDk ? { DangKyId: id } : { NhanSuId: id }).then(function (ls) {
                box.innerHTML = (ls || []).length ? (ls || []).map(function (l) {
                    var ten = l.Cot === "SoDienThoai" ? "SĐT" : l.Cot === "LIENHE" ? "" : l.Cot;
                    return "<div><span class='tg'>" + esc(ngayVN(l.ThoiGian) + " " + String(l.ThoiGian || "").slice(11, 16)) + " · " + esc(l.Nguoi || "") + "</span> " +
                        (ten ? "<b>" + esc(ten) + "</b> " + esc(l.Cu || "trống") + " → " + esc(l.Moi || "trống") : esc(l.GhiChu || "")) + (l.DaPhucHoi ? " <i>(đã phục hồi)</i>" : "") + "</div>";
                }).join("") : "<div>Chưa có lần sửa nào.</div>";
            }, function (m) { box.textContent = m; });
        };
        function luu() {
            var k = kiem(); if (!k.ok || nut.disabled) return;
            dangLuu = true; nut.disabled = true;
            var gui = { DuAnId: opt.duAnId || null }; if (laDk) gui.DangKyId = id; else gui.NhanSuId = id;
            if (k.c && k.c !== goc.c) gui.CCCD = k.c; if (k.s && k.s !== goc.s) gui.SDT = k.s;
            lhApi("lh-luu", gui).then(function (kq) {
                kq = kq || {}; tb("Đã bổ sung " + (opt.hoTen || "người lao động") + ".");
                var ct = { loai: laDk ? "DK" : "NS", id: id, CCCD: kq.CCCD != null ? kq.CCCD : (gui.CCCD || goc.c), SDT: kq.SDT != null ? kq.SDT : (gui.SDT || goc.s) };
                // cập nhật mọi chip của người này trên trang
                document.querySelectorAll(".ccs-thieu[data-lh-" + (laDk ? "dk" : "ns") + "]").forEach(function (b) {
                    if (dong1(b.getAttribute("data-lh-" + (laDk ? "dk" : "ns"))) !== dong1(id)) return;
                    var moi = chipThieu(b.getAttribute("data-lh-da"), $.extend({ Id: id, HoTen: b.getAttribute("data-lh-ten") }, tinhThieu(ct.CCCD, ct.SDT)), ct.loai);
                    if (moi) b.outerHTML = moi; else b.remove();
                });
                try { document.dispatchEvent(new CustomEvent("sb:lienhe", { detail: ct })); } catch (e) { }
                dong(); if (typeof opt.xong === "function") try { opt.xong(ct); } catch (e) { }
            }, function (m) { dangLuu = false; tb(m, true); kiem(); });
        }
        nut.onclick = luu;
    }
    // bắt chung: mọi nút có data-lh-da (chip thiếu) mở hộp bổ sung — màn chỉ việc chèn chipThieu(...)
    $(document).on("click", "[data-lh-da]", function (e) {
        e.preventDefault(); e.stopPropagation();
        lienHe({ duAnId: this.getAttribute("data-lh-da"), nhanSuId: this.getAttribute("data-lh-ns"), dangKyId: this.getAttribute("data-lh-dk"), hoTen: this.getAttribute("data-lh-ten") });
    });

    if (document.readyState !== "loading") napCss(); else document.addEventListener("DOMContentLoaded", napCss);   // lớp tô đỏ dòng «sửa sau chi» dùng ở lưới
    w.SBCcSua = { mo: mo, dong: dong, soDoi: soDoi, lyDo: lyDo, khoaThang: khoaThang, luuDong: luuDong, lienHe: lienHe, lienHeDs: lienHeDs, chipThieu: chipThieu, chuanSo: chuanSo };
    w.sbCcSuaNhanh = mo;
})(window, window.jQuery);
