/* =====================================================================================
 * 06/12/2026 — SAI SÓT CHẤM CÔNG ↔ CHI PHÍ: cảnh báo · khắc phục · giải trình
 * Mở từ nút «Sai sót» ở màn Nhập nhanh sản lượng (sb-sanluong-nhanh.js, nạp khi bấm) hoặc link chuông ?slnhanh=1&saisot=1.
 * Tự phát hiện: job BE (ChamNhanhHauKiemService → dbo.sp_CL_SAISOT_Quet) + sau «Cập nhật theo file» + nút «Kiểm tra ngay».
 * Loại (07/12 + THIEU_TTNS người lao động thiếu thông tin): TRUNG_CHITRA (chi phí tính 2 lần) · LECH_GHINHAN (ghi nhận ≠ chấm công) · THIEU_TIEN (ô có số, thành tiền 0) · LECH_CHITRA (chi trả ≠ chấm công).
 * Mỗi sai sót: «Khắc phục» (khi sửa tự động được, theo quyền) hoặc «Giải trình» (lý do, giữ đến khi số liệu đổi) · «Bỏ giải trình».
 * API: /ChamCongNhanVien/SanLuongNhanhApi/ss-{tong|ds|kiem|khacphuc|giaitrinh|molai} → dbo.sp_CL_SAISOT (DOCUMENTS/ChamCong/ChamNhanh/saisot_chamcong_chiphi_06-12.sql).
 * Giao diện prefix sss-, lớp sln-hopnen để Esc chỉ đóng hộp này; ✕ / Esc / bấm nền.
 * ===================================================================================== */
(function (w, $) {
    "use strict";
    if (w.SBSlSaiSot || !$) return;
    var API = "/ChamCongNhanVien/SanLuongNhanhApi/";
    var LOAI = {
        TRUNG_CHITRA: { t: "Chi phí tính 2 lần", i: "fa-clone", m: "do" },
        LECH_GHINHAN: { t: "Ghi nhận lệch chấm công", i: "fa-not-equal", m: "cam" },
        THIEU_TIEN: { t: "Thiếu thành tiền", i: "fa-coins", m: "cam" },
        LECH_CHITRA: { t: "Chi trả lệch chấm công", i: "fa-balance-scale-right", m: "xam" },
        THIEU_TTNS: { t: "Người lao động thiếu thông tin", i: "fa-id-card", m: "cam" },   // 07/12: báo người quản lý dự án, quá 3 ngày báo thêm ceo
        KIEMTRA_NHAP: { t: "Cần quyết định khi nhập dữ liệu", i: "fa-flag", m: "cam" },
        NGAY_TUONGLAI: { t: "Ngày chấm công sau hôm nay", i: "fa-calendar-times", m: "cam" }   // 12/12: nhập nhầm năm / tháng — sửa ngày ở lưới, tự hết lần kiểm sau   // 11/12: chỗ bất thường lúc nhập tệp — người quản lý «Đã cập nhật» (sửa trên lưới) hoặc «Chấp nhận» (lý do)
    };
    var TT = { 0: { t: "Đang mở", m: "do" }, 1: { t: "Đã khắc phục", m: "xanh" }, 2: { t: "Đã giải trình", m: "lam" }, 3: { t: "Tự hết", m: "xanh" } };
    var S = null;

    function api(lenh, d) {
        return $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function tien(x) { return x == null ? "" : (Math.round(+x || 0)).toLocaleString("vi-VN") + " ₫"; }
    function thang(s) { return s ? s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    function luc(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + " " + s.slice(11, 16) : ""; }
    function lo(s) { return String(s || "").toLowerCase(); }
    function bao(ok, m) { if (ok && w.showSuccessNotify) w.showSuccessNotify(m); else if (!ok && w.showErrorNotify) w.showErrorNotify(m); else if (!ok) alert(m); }

    var CSS = "\
.sss-nen{position:fixed;inset:0;z-index:10070;background:rgba(15,23,42,.35);display:flex;align-items:center;justify-content:center;padding:16px}\
.sss{position:relative;background:var(--bg-card, #fff);border-radius:var(--sb-bo-khung,10px);width:min(1040px,100%);height:min(86vh,860px);display:flex;flex-direction:column;box-shadow:0 20px 60px rgba(0,0,0,.25);font-size:14px;color:var(--font-color-dark,#1f2937);overflow:hidden}\
.sss-dau{display:flex;align-items:center;gap:10px;padding:10px 14px}\
.sss-dau h5{margin:0;font-size:16px;font-weight:700;flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}\
.sss-dau h5 i{color:var(--color-warning-text,#d97706);margin-right:6px}\
.sss-tat{width:41px;height:41px;border:0;background:transparent;border-radius:8px;font-size:20px;line-height:1;cursor:pointer;color:var(--font-color,#6f7b90)}\
.sss-tat:hover{background:var(--primary-color-soft,#eef3fb)}\
.sss-loc{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:0 14px 10px;border-bottom:1px solid var(--border-color,#e2e7ee)}\
.sss-loc select{min-height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:0 10px;min-width:0;flex:1 1 260px;max-width:none;background:var(--bg-card, #fff)}\
.sss-gat{display:inline-flex;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);overflow:hidden}\
.sss-gat button{min-height:39px;padding:0 12px;border:0;background:var(--bg-card, #fff);color:var(--font-color,#6f7b90);cursor:pointer;white-space:nowrap;min-width:max-content}\
.sss-gat button.on{background:var(--primary-color);color:#fff}\
.sss .nut{min-height:41px;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--primary-color);white-space:nowrap;min-width:max-content;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;font-weight:500}\
.sss .nut:hover{background:var(--primary-color-soft,#eef3fb)}\
.sss .nut:disabled{opacity:.5;cursor:default}\
.sss .nut.chinh{background:var(--primary-color);color:#fff;border-color:var(--primary-color)}\
.sss .nut.do{color:var(--color-danger-text,#c0392b)}\
.sss-tom{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;padding:10px 14px}\
.sss-tom div{border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:8px 10px;min-width:0}\
.sss-tom b{display:block;font-size:18px}\
.sss-tom span{font-size:12px;color:var(--font-color,#6f7b90)}\
.sss-tom .do b{color:var(--color-danger-text,#c0392b)}\
.sss-tom .lam b{color:var(--primary-color)}\
.sss-than{flex:1 1 auto;overflow:auto;padding:0 14px 14px;min-height:0}\
.sss-trong{min-height:300px;display:flex;align-items:center;justify-content:center;flex-direction:column;gap:8px;color:var(--font-color,#6f7b90);text-align:center}\
.sss-trong i{font-size:28px;color:var(--color-success-text, #16a34a)}\
.sss-the{border:1px solid var(--border-color,#e2e7ee);border-left:4px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:10px 12px;margin-top:10px;display:grid;grid-template-columns:minmax(0,1fr) auto;gap:6px 12px;align-items:start}\
.sss-the.do{border-left-color:var(--danger-color,#c0392b)}\
.sss-the.cam{border-left-color:#d97706}\
.sss-the.xam{border-left-color:#94a3b8}\
.sss-the.xong{opacity:.75}\
.sss-the .tieu{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;font-weight:600}\
.sss-the .tieu i{color:var(--font-color,#6f7b90)}\
.sss-the .mota{grid-column:1/2;color:var(--font-color-dark,#1f2937)}\
.sss-the .phu{grid-column:1/2;font-size:12px;color:var(--font-color,#6f7b90)}\
.sss-the .gt{grid-column:1/-1;background:var(--primary-color-soft,#eef3fb);border-radius:var(--sb-bo-o,8px);padding:6px 10px;font-size:13px}\
.sss-the .tac{grid-column:2/3;grid-row:1/4;display:flex;flex-direction:column;gap:6px;align-items:stretch}\
.sss-ct{grid-column:1/-1;border-top:1px dashed var(--border-color,#e2e7ee);padding-top:6px;display:flex;flex-direction:column;gap:6px}\
.sss-ct .dong{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:4px 10px;align-items:center;font-size:13px}\
.sss-ct .ly{grid-column:1/2;font-size:12px;color:var(--color-warning-text, #b45309)}\
.sss-ct .nut{grid-row:1/3;grid-column:2/3;min-width:max-content}\
.sss-ct .nuts{grid-row:1/3;grid-column:2/3;display:flex;gap:8px;flex-wrap:wrap;justify-content:flex-end}\
.sss-ct .nuts .nut{grid-row:auto;grid-column:auto;text-decoration:none}\
.sss-ct .them{font-size:12px;color:var(--font-color,#6f7b90)}\
.sss-chip{display:inline-flex;align-items:center;min-height:24px;padding:0 8px;border-radius:12px;font-size:12px;font-weight:600;background:var(--bg-body, #f1f5f9);color:var(--text-muted, #475569);white-space:nowrap}\
.sss-chip.do{background:var(--color-danger-bg, #fdecea);color:var(--color-danger-text,#c0392b)}\
.sss-chip.xanh{background:var(--color-success-bg, #e8f6ee);color:var(--color-success-text, #15803d)}\
.sss-chip.lam{background:var(--primary-color-soft,#eef3fb);color:var(--primary-color)}\
.sss-hop{position:absolute;inset:0;z-index:5;background:rgba(15,23,42,.35);display:flex;align-items:center;justify-content:center;padding:16px}\
.sss-hop>div{background:var(--bg-card, #fff);border-radius:var(--sb-bo-khung,10px);width:min(520px,100%);padding:14px;box-shadow:0 12px 40px rgba(0,0,0,.25);display:flex;flex-direction:column;gap:10px}\
.sss-hop .hd{display:flex;align-items:center;gap:8px}\
.sss-hop .hd b{flex:1 1 auto}\
.sss-hop textarea{width:100%;min-height:110px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);padding:8px 10px;resize:vertical}\
.sss-hop .ft{display:flex;justify-content:flex-end;gap:8px}\
@media (max-width:767.98px){\
 .sss-nen{padding:0}\
 .sss{width:100%;height:100%;border-radius:0}\
 .sss-dau,.sss-loc,.sss-tom,.sss-than{padding-left:10px;padding-right:10px}\
 .sss-loc select{flex-basis:100%;max-width:none}\
 .sss-tom span{font-size:12px}\
 .sss-the{grid-template-columns:1fr}\
 .sss-the .tac{grid-column:1/-1;grid-row:auto;flex-direction:row;display:grid;grid-template-columns:1fr 1fr}\
 .sss-the .tac>:only-child{grid-column:1/-1}\
 .sss-hop{padding:0;align-items:flex-end}\
 .sss-hop>div{border-radius:var(--sb-bo-khung,10px) var(--sb-bo-khung,10px) 0 0}\
 .sss-hop .ft{display:grid;grid-template-columns:1fr 1fr}\
}";
    function napCss() { if (document.getElementById("sbSssCss")) return; var s = document.createElement("style"); s.id = "sbSssCss"; s.textContent = CSS; document.head.appendChild(s); }

    function khung(cha) {
        return $("<div class='sss-nen" + (cha ? " sln-hopnen" : "") + "' role='dialog' aria-modal='true' aria-label='Sai sót chấm công – chi phí'><div class='sss'>" +
            "<div class='sss-dau'><h5><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>Sai sót chấm công – chi phí</h5>" +
            "<button type='button' class='sss-tat' data-sss='tat' title='Đóng (Esc)' aria-label='Đóng'>✕</button></div>" +
            "<div class='sss-loc'><select id='sssDuAn' aria-label='Dự án'></select>" +
            "<div class='sss-gat' role='tablist'><button type='button' class='on' data-loc='mo'>Cần xử lý</button><button type='button' data-loc='xong'>Đã xử lý</button><button type='button' data-loc='tat'>Tất cả</button></div>" +
            "<button type='button' class='nut' data-sss='kiem' title='Quét lại dự án này ngay (tự động quét mỗi giờ và sau khi cập nhật theo file)'><i class='fas fa-search' aria-hidden='true'></i>Kiểm tra ngay</button></div>" +
            "<div class='sss-tom'><div class='do'><b data-so='mo'>–</b><span>Cần khắc phục / giải trình</span></div><div class='lam'><b data-so='gt'>–</b><span>Đã giải trình</span></div><div><b data-so='luc' style='font-size:14px'>–</b><span>Lần kiểm gần nhất</span></div></div>" +
            "<div class='sss-than'><div class='sss-trong'>Đang tải…</div></div></div></div>");
    }

    function hop(tieuDe, html, nut) {   // hộp con trong khung: ✕ / Esc / bấm nền
        var d = $.Deferred();
        var $h = $("<div class='sss-hop'><div role='dialog' aria-modal='true'><div class='hd'><b>" + esc(tieuDe) + "</b><button type='button' class='sss-tat' data-k='' aria-label='Đóng' title='Đóng (Esc)'>✕</button></div>" +
            html + "<div class='ft'>" + nut.map(function (n) { return "<button type='button' class='nut" + (n.chinh ? " chinh" : "") + "' data-k='" + n.k + "'>" + esc(n.t) + "</button>"; }).join("") + "</div></div></div>");
        function xong(k) { $h.remove(); $(document).off("keydown.ssshop"); d.resolve(k, $h); }
        $h.on("click", function (e) { if (e.target === $h[0]) xong(""); });
        $h.on("click", "[data-k]", function () { var k = this.getAttribute("data-k"); if (k && $h.find("textarea").length && !d.kiem($h)) return; xong(k); });
        d.kiem = function () { return true; };
        $(document).on("keydown.ssshop", function (e) { if (e.key === "Escape") { e.preventDefault(); e.stopImmediatePropagation(); xong(""); } });
        S.$.find(".sss").append($h);
        setTimeout(function () { var t = $h.find("textarea")[0] || $h.find(".nut.chinh")[0]; if (t) t.focus(); }, 30);
        d.$ = $h;
        return d;
    }

    function veDuAn() {
        var $s = S.$.find("#sssDuAn"), cur = S.duAn, co = false;
        var h = (S.tong || []).map(function (d) {
            if (lo(d.DuAnId) === lo(cur)) co = true;
            return "<option value='" + esc(d.DuAnId) + "'>" + esc((d.MaDuAn ? d.MaDuAn + " — " : "") + (d.TenDuAn || "")) + " · " + (d.SoMo ? d.SoMo + " cần xử lý" : (d.SoGiaiTrinh || 0) + " đã giải trình") + "</option>";
        }).join("");
        // 07/12: mở từ chuông (không chỉ định dự án) mà dự án đang chọn không có sai sót → chọn dự án đầu tiên đang có sai sót
        if (S.uuTien && !co && (S.tong || []).length) { cur = S.tong[0].DuAnId; co = true; }
        S.uuTien = false;
        if (cur && !co) h = "<option value='" + esc(cur) + "'>" + esc(S.tenDuAn || "Dự án đang chọn") + " · không có sai sót cần xử lý</option>" + h;
        if (!h) h = "<option value=''>Không có dự án nào đang có sai sót</option>";
        $s.html(h).val(cur || ($s.find("option").first().val() || ""));
        S.duAn = $s.val();
    }

    function taiTong() {
        return api("ss-tong", {}).then(function (r) { S.tong = (r && r.Ds) || []; }, function () { S.tong = []; }).always(function () { if (S) veDuAn(); });
    }

    function ve(r) {
        S.r = r;
        S.$.find("[data-so='mo']").text(r.SoMo || 0);
        S.$.find("[data-so='gt']").text(r.SoGiaiTrinh || 0);
        S.$.find("[data-so='luc']").text(r.LucKiem ? luc(String(r.LucKiem).replace("T", " ")) : "Chưa kiểm");
        var ds = r.Ds || [], $t = S.$.find(".sss-than");
        if (!ds.length) {
            $t.html("<div class='sss-trong'><i class='fas fa-check-circle' aria-hidden='true'></i><div>" + (S.loc === "mo" ? "Không có sai sót cần xử lý." : "Không có dữ liệu.") + "</div>" +
                "<div style='font-size:12px'>Hệ thống tự quét mỗi giờ; bấm «Kiểm tra ngay» để quét lại.</div></div>");
            return;
        }
        $t.html(ds.map(function (x) {
            var l = LOAI[x.Loai] || { t: x.Loai, i: "fa-exclamation", m: "xam" }, tt = TT[x.TrangThai] || TT[0], mo = x.TrangThai === 0, gtr = x.TrangThai === 2;
            var tac = "";
            if (mo || gtr) {
                if (x.CoKhacPhuc && mo) tac += "<button type='button' class='nut chinh' data-sss='kp' data-id='" + x.Id + "'><i class='fas " + (x.Loai === "KIEMTRA_NHAP" ? "fa-check" : "fa-wrench") + "' aria-hidden='true'></i>" + (x.Loai === "KIEMTRA_NHAP" ? "Đã cập nhật" : "Khắc phục") + "</button>";
                if (mo) tac += "<button type='button' class='nut' data-sss='gt' data-id='" + x.Id + "'><i class='fas fa-comment-dots' aria-hidden='true'></i>" + (x.Loai === "KIEMTRA_NHAP" ? "Chấp nhận" : "Giải trình") + "</button>";
                if (gtr) tac += "<button type='button' class='nut do' data-sss='bo' data-id='" + x.Id + "'><i class='fas fa-undo' aria-hidden='true'></i>Bỏ giải trình</button>";
            }
            return "<div class='sss-the " + (mo ? l.m : "xong") + "'>" +
                "<div class='tieu'><i class='fas " + l.i + "' aria-hidden='true'></i><span>" + esc(l.t) + (x.Loai === "THIEU_TTNS" || x.Loai === "NGAY_TUONGLAI" ? "" : " · tháng " + esc(thang(x.Thang))) + "</span><span class='sss-chip " + tt.m + "'>" + esc(tt.t) + "</span>" +
                (x.SoLanGap > 1 ? "<span class='sss-chip' title='Số lần sai sót xuất hiện lại'>lặp lại " + x.SoLanGap + " lần</span>" : "") + "</div>" +
                "<div class='mota'>" + esc(x.MoTa) + "</div>" +
                "<div class='phu'>Phát hiện " + esc(luc(x.LucPhatHien)) + (x.NguoiXuLy ? " · xử lý: " + esc(x.NguoiXuLy) + " " + esc(luc(x.LucXuLy)) : "") +
                (!x.CoKhacPhuc && mo ? " · " + (x.Loai === "LECH_CHITRA" ? "không tự sửa số đã chi — bổ sung chấm công ở lưới hoặc giải trình" : x.Loai === "THIEU_TTNS" ? "bổ sung thông tin từng người bên dưới — tự hết khi đủ" : x.Loai === "NGAY_TUONGLAI" ? "sửa ngày (hoặc xoá dòng nhập nhầm) ở lưới chấm công — tự hết ở lần kiểm sau" : "bạn chưa có quyền khắc phục — giải trình hoặc nhờ người có quyền duyệt cuối") : "") + "</div>" +
                (tac ? "<div class='tac'>" + tac + "</div>" : "") +
                (x.GiaiTrinh ? "<div class='gt'><b>Giải trình:</b> " + esc(x.GiaiTrinh) + "</div>" : "") +
                veChiTiet(x) +
                "</div>";
        }).join(""));
    }

    /* 07/12: THIẾU THÀNH TIỀN → từng ô + lý do, nút mở đúng ngày trên lưới (khi màn gọi có moNgay) */
    function veChiTiet(x) {
        var ct = x.ChiTiet;
        if (typeof ct === "string") try { ct = JSON.parse(ct); } catch (e) { ct = null; }
        if (!ct || !ct.length) return "";
        var so = function (v) { return (+v || 0).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); };
        var tTu = /^\d{4}-\d{2}/.test(x.Thang || "") ? String(x.Thang).slice(0, 7) + "-01" : "", tDen = "";
        if (tTu) { var dd = new Date(+tTu.slice(0, 4), +tTu.slice(5, 7), 0); tDen = tTu.slice(0, 8) + ("0" + dd.getDate()).slice(-2); }
        return "<div class='sss-ct'>" + ct.map(function (c) {
            if (x.Loai === "THIEU_TTNS") {   // 07/12: từng người thiếu thông tin → bổ sung CCCD / SĐT tại chỗ (SBCcSua.lienHe, bắt chung data-lh-*)
                var lh = /CCCD|SĐT/.test(c.Thieu || "") && w.SBCcSua;
                return "<div class='dong'><div><b>" + esc(c.HoTen || "") + "</b>" + (c.MaNhanSu ? " <span class='them'>" + esc(c.MaNhanSu) + "</span>" : "") + "</div>" +
                    "<div class='ly'><i class='fas fa-info-circle' aria-hidden='true'></i> " + esc(c.LyDo || "") +
                    (/ngày sinh|họ tên|phòng ban/.test(c.Thieu || "") ? " · ngày sinh / mục khác sửa ở hồ sơ nhân sự" : "") + "</div>" +
                    "<span class='nuts'>" + (lh ? "<button type='button' class='nut' data-lh-da='" + esc(S.duAn) + "' data-lh-ns='" + esc(c.NhanSuId) + "' data-lh-ten='" + esc(c.HoTen || "") + "'><i class='fas fa-pen' aria-hidden='true'></i>Bổ sung CCCD · SĐT</button>" : "") +
                    "<a class='nut' href='/ThongTinNhanSu/XemNhanh?id=" + encodeURIComponent(c.NhanSuId) + "' target='_blank' rel='noopener'><i class='fas fa-user' aria-hidden='true'></i>Hồ sơ</a></span></div>";
            }
            if (!c.Ngay) {   // 07/12: chi trả lệch chấm công → từng người
                var le = +c.Lech || 0;
                return "<div class='dong'><div><b>" + esc(c.HoTen || c.MaNhanSu || "") + "</b>" + (c.MaNhanSu ? " <span class='them'>" + esc(c.MaNhanSu) + "</span>" : "") +
                    " · chi trả " + esc(tien(c.ChiTra)) + " · chấm công " + esc(tien(c.ChamCong)) + (+c.SoO ? " (" + so(c.SoO) + " ô)" : "") +
                    " · <b style='white-space:nowrap;color:" + (le > 0 ? "var(--danger-color,#c0392b)" : "#b45309") + "'>lệch " + (le > 0 ? "+" : "") + esc(tien(le)) + "</b></div>" +
                    "<div class='ly'><i class='fas fa-info-circle' aria-hidden='true'></i> " + esc(c.LyDo || "") + (c.NoiDung ? " · chi: " + esc(c.NoiDung) : "") + "</div>" +
                    (S.moNgay && tTu ? "<button type='button' class='nut' data-sss='ngay' data-ngay='" + tTu + "' data-den='" + tDen + "' title='Đóng hộp và mở cả tháng trên lưới'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở tháng</button>" : "") + "</div>";
            }
            var sl = [];
            if (+c.TGian || +c.OT_TGian) sl.push(so((+c.TGian || 0) + (+c.OT_TGian || 0)) + " giờ");
            if (+c.KLuong || +c.OT_KLuong) sl.push("KL " + so((+c.KLuong || 0) + (+c.OT_KLuong || 0)));
            var ng = String(c.Ngay || "").split("-");
            return "<div class='dong'><div><b>" + esc(ng.length === 3 ? ng[2] + "/" + ng[1] : c.Ngay) + "</b> · " + esc(c.HoTen || c.MaNhanSu || "") + " · " + esc(c.CongViec || "") +
                (sl.length ? " · " + esc(sl.join(", ")) : "") + "</div><div class='ly'><i class='fas fa-info-circle' aria-hidden='true'></i> " + esc(c.LyDo || "") + "</div>" +
                (S.moNgay ? "<button type='button' class='nut' data-sss='ngay' data-ngay='" + esc(c.Ngay) + "' title='Đóng hộp và mở ngày này trên lưới để sửa'><i class='fas fa-external-link-alt' aria-hidden='true'></i>Mở ngày</button>" : "") + "</div>";
        }).join("") + (x.Loai === "THIEU_TTNS" ? (ct.length >= 100 ? "<div class='them'>Hiện 100 người đầu tiên.</div>" : "") : ct.length >= 50 ? "<div class='them'>Hiện 50 " + (ct[0].Ngay ? "ô" : "người lệch nhiều nhất") + " đầu tiên.</div>" : "") + "</div>";
    }

    function taiDs() {
        if (!S) return;
        if (!S.duAn) { ve({ Ds: [] }); return; }
        S.$.find(".sss-than").html("<div class='sss-trong'><i class='fas fa-spinner fa-spin' style='color:inherit' aria-hidden='true'></i>Đang tải…</div>");
        api("ss-ds", { DuAnId: S.duAn, Loc: S.loc }).then(function (r) { if (S) ve(r); }, function (m) { if (S) S.$.find(".sss-than").html("<div class='sss-trong'>" + esc(m) + "</div>"); });
    }

    function lam(lenh, d, nut) {
        var $b = nut ? $(nut).prop("disabled", true) : $();
        d.Loc = S.loc;
        return api(lenh, d).then(function (r) {
            if (!S) return;
            if (r.ThongBao) bao(r.ThongBao.indexOf("vẫn còn") < 0, r.ThongBao);
            ve(r); S.doi = true; taiTong();
        }, function (m) { bao(false, m); }).always(function () { $b.prop("disabled", false); });
    }

    function giaiTrinh(id) {
        var x = (S.r && S.r.Ds || []).filter(function (y) { return y.Id === id; })[0];
        var h = hop("Giải trình sai sót", "<div style='font-size:13px'>" + esc(x ? x.MoTa : "") + "</div>" +
            "<label for='sssLyDo' style='margin:0;font-weight:600'>Lý do (ai cũng xem được, lưu lịch sử)</label><textarea id='sssLyDo' maxlength='1000' placeholder='Vd: chi trả gồm tiền thưởng cuối đợt; chấm công tháng này chỉ số hoá một phần…'></textarea>" +
            "<div style='font-size:12px;color:var(--font-color,#6f7b90)'>Giải trình giữ đến khi số liệu đổi — đổi số thì sai sót tự mở lại.</div>",
            [{ t: "Huỷ", k: "" }, { t: "Lưu giải trình", k: "ok", chinh: 1 }]);
        h.kiem = function ($h) { var v = $.trim($h.find("textarea").val()); if (v.length < 5) { bao(false, "Nhập lý do (ít nhất 5 ký tự)."); return false; } h.lyDo = v; return true; };
        h.then(function (k) { if (k === "ok") lam("ss-giaitrinh", { Id: id, LyDo: h.lyDo }); });
    }

    function khacPhuc(id, nut) {
        var x = (S.r && S.r.Ds || []).filter(function (y) { return y.Id === id; })[0];
        if (!x) return;
        var cau = {
            TRUNG_CHITRA: "Xoá các khoản «Ghi nhận chi phí thực tế» tạm tính theo chấm công của tháng " + thang(x.Thang) + " (" + tien(x.GiaTri2) + ") vì tháng này đã chi trả thời vụ. Bản sao các khoản bị xoá lưu trong lịch sử sai sót.",
            LECH_GHINHAN: "Đồng bộ lại «Ghi nhận chi phí thực tế» tháng " + thang(x.Thang) + " theo thành tiền chấm công (" + tien(x.GiaTri2) + ").",
            THIEU_TIEN: "Tính lại thành tiền các ô chấm công tháng " + thang(x.Thang) + " theo mức công hiện hành (tháng đã chốt / đã có bảng lương dự án không tính lại; lịch sử thành tiền được lưu).",
            KIEMTRA_NHAP: "Xác nhận bạn đã cập nhật dữ liệu trên lưới theo nội dung kiểm tra này (mục sẽ chuyển «Đã khắc phục», lịch sử lưu người và thời điểm)."
        }[x.Loai] || "Khắc phục sai sót này?";
        hop("Khắc phục sai sót", "<div>" + esc(cau) + "</div>", [{ t: "Huỷ", k: "" }, { t: "Khắc phục", k: "ok", chinh: 1 }])
            .then(function (k) { if (k === "ok") lam("ss-khacphuc", { Id: id }, nut); });
    }

    function dong() {
        if (!S) return;
        var sau = S.sau, doi = S.doi;
        S.$.remove(); $(document).off("keydown.sss").off("sb:lienhe.sss"); S = null;
        if (sau) try { sau({ doi: doi }); } catch (e) { }
    }

    function mo(o) {
        o = o || {};
        if (S) dong();
        napCss();
        var cha = o.cha && document.body.contains(o.cha) ? o.cha : null;
        S = { $: khung(!!cha), duAn: o.duAnId || "", tenDuAn: o.tenDuAn || "", loc: "mo", sau: o.sau, moNgay: typeof o.moNgay === "function" ? o.moNgay : null, uuTien: !!o.uuTienCoSaiSot, tong: [] };
        $(cha || document.body).append(S.$);
        var $k = S.$;
        $k.on("click", function (e) { if (e.target === $k[0]) dong(); });
        $k.on("click", "[data-sss='tat']", dong);
        $k.on("change", "#sssDuAn", function () { S.duAn = this.value; taiDs(); });
        $k.on("click", "[data-loc]", function () {
            S.loc = this.getAttribute("data-loc");
            $k.find("[data-loc]").each(function () { $(this).toggleClass("on", this.getAttribute("data-loc") === S.loc); });
            taiDs();
        });
        $k.on("click", "[data-sss='kiem']", function () { if (S.duAn) lam("ss-kiem", { DuAnId: S.duAn }, this); });
        $k.on("click", "[data-sss='kp']", function () { khacPhuc(+this.getAttribute("data-id"), this); });
        $k.on("click", "[data-sss='ngay']", function () { var f = S.moNgay, ng = this.getAttribute("data-ngay"), den = this.getAttribute("data-den") || ng, da = S.duAn; dong(); if (f) try { f(ng, da, den); } catch (e) { } });
        $k.on("click", "[data-sss='gt']", function () { giaiTrinh(+this.getAttribute("data-id")); });
        $k.on("click", "[data-sss='bo']", function () { var id = +this.getAttribute("data-id"), b = this; hop("Bỏ giải trình", "<div>Mở lại sai sót này để khắc phục?</div>", [{ t: "Huỷ", k: "" }, { t: "Bỏ giải trình", k: "ok", chinh: 1 }]).then(function (k) { if (k === "ok") lam("ss-molai", { Id: id }, b); }); });
        $(document).on("sb:lienhe.sss", function () { if (S && S.duAn) lam("ss-kiem", { DuAnId: S.duAn }); });   // 07/12: bổ sung CCCD / SĐT xong → quét lại
        $(document).on("keydown.sss", function (e) { if (e.key === "Escape" && S && !S.$.find(".sss-hop").length) { e.preventDefault(); e.stopImmediatePropagation(); dong(); } });
        taiTong().then(function () { if (!S) return; if (o.kiem && S.duAn) lam("ss-kiem", { DuAnId: S.duAn }); else taiDs(); });
    }

    /* Đếm nhanh sai sót đang mở của một dự án (đọc bảng, không quét) — cho huy hiệu nút ở màn Nhập nhanh sản lượng */
    function dem(duAnId) {
        if (!duAnId) return $.Deferred().resolve(0).promise();
        return api("ss-ds", { DuAnId: duAnId, Loc: "mo" }).then(function (r) { return +(r && r.SoMo) || 0; }, function () { return 0; });
    }
    /* Quét lại một dự án (sau khi ghi số liệu hàng loạt, vd. cập nhật theo file) — trả số sai sót đang mở */
    function kiem(duAnId) {
        if (!duAnId) return $.Deferred().resolve(0).promise();
        return api("ss-kiem", { DuAnId: duAnId, Loc: "mo" }).then(function (r) { return +(r && r.SoMo) || 0; }, function () { return 0; });
    }

    w.SBSlSaiSot = { mo: mo, dong: dong, dem: dem, kiem: kiem };
})(window, window.jQuery);
