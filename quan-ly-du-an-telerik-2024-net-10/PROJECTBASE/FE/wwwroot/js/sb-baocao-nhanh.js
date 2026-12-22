/* 11/12/2026 khuya — «Báo cáo nhanh» = mẫu «Tạo báo cáo dự án» (hình chủ dự án: «theo form này», «Mẫu báo cáo nhanh gắn kết với Kế hoạch chi phí»,
   «Nếu không có kế hoạch chi phí thì không cần hiện hạng mục công việc»).
   - Một nguồn dữ liệu với báo cáo dự án sẵn có (DUAN_BAOCAO_TIENDO qua sp_DUAN_BaoCaoTienDo LUU) — lệnh bcn-bc / bcn-bc-luu của sp_QCV_KHOILUONG
     (route /QuanLyCongViec/KhoiLuong sẵn có; thẩm quyền theo dự án: người được phân công báo cáo · quản lý chấm công · chủ trì · quyền QLDA khi không ai).
   - Hạng mục = Kế hoạch chi phí (dự trù công việc, bản đã duyệt mới nhất) — cùng cách tính với «Chốt việc định kỳ»: kế hoạch kỳ, thực hiện kỳ (chấm công /
     báo cáo khối lượng), luỹ kế. Không có kế hoạch chi phí → không hiện bảng hạng mục, chỉ ô kết quả.
   - Dùng chung: trang /XuLyCongViec/BaoCaoNhanh (menu «Báo cáo nhanh», lời nhắc thứ Sáu) + tab «Báo cáo › Tạo báo cáo» màn Báo cáo & Thống kê.
   SBBaoCaoNhanh.ve(host, { duAnId, loai, ngay }) */
(function (w, $) {
    "use strict";
    if (!$ || w.SBBaoCaoNhanh) return;
    var LOAI = { NGAY: ["Ngày", "trong ngày"], TUAN: ["Tuần", "trong tuần"], THANG: ["Tháng", "trong tháng"] };
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = parseFloat(String(v == null ? "" : v).replace(/\./g, "").replace(",", ".")); return isFinite(n) ? n : null; }
    function soVN(n, le) { if (n == null || !isFinite(n)) return "—"; return Number(n).toLocaleString("vi-VN", { maximumFractionDigits: le == null ? 2 : le }); }
    function pt(n) { return n == null || !isFinite(n) ? "—" : soVN(n * 100, 1) + "%"; }
    function iso(d) { if (!d) return ""; if (typeof d === "string") return d.slice(0, 10); var m = d.getMonth() + 1, n = d.getDate(); return d.getFullYear() + "-" + (m < 10 ? "0" : "") + m + "-" + (n < 10 ? "0" : "") + n; }
    function ngayVN(s) { s = iso(s); return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    function goi(lenh, du) {
        return $.ajax({ url: "/QuanLyCongViec/KhoiLuong", type: "POST", dataType: "json", global: false, data: { lenh: lenh, congViecId: "", duLieu: JSON.stringify(du || {}) } })
            .then(function (r) { return r && (r.IsSuccess || r.Success) ? r : $.Deferred().reject((r && (r.Message || r.message)) || "Không thực hiện được.").promise(); },
                  function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
    }
    function bao(ok, m) { if (w.toastr) w.toastr[ok ? "success" : "error"](m); else if (w.kendo && w.notification) w.notification.show(m); else if (!ok) w.alert(m); }

    var CSS = ".bnm{--bnm-v:var(--border-color,#dfe3ea);--bnm-n:var(--bg-card,#fff);--bnm-c:var(--primary-color,#2f6fed);color:var(--text-color,#1f2937)}" +
        ".bnm-the{background:var(--bnm-n);border:1px solid var(--bnm-v);border-radius:var(--sb-bo-khung,10px);padding:14px 16px}" +
        ".bnm-dau{display:flex;gap:12px;align-items:flex-start;margin-bottom:12px}.bnm-dau__ic{width:44px;height:44px;flex:0 0 44px;border-radius:10px;display:grid;place-items:center;color:var(--bnm-c);background:color-mix(in srgb,var(--bnm-c) 10%,transparent);font-size:22px}" +
        ".bnm-dau h2{margin:0;font-size:19px;font-weight:700;color:var(--bnm-c)}.bnm-dau small{color:var(--text-muted,#6b7280)}" +
        ".bnm-loc{display:grid;grid-template-columns:minmax(220px,1.6fr) auto minmax(170px,1fr) auto;gap:12px 18px;align-items:end}" +
        ".bnm-loc label{margin:0;display:flex;flex-direction:column;gap:4px;font-size:13px;font-weight:600;min-width:0}.bnm-loc label i{color:var(--color-danger,#dc2626);font-style:normal}" +
        ".bnm-loc select,.bnm-loc input{min-height:41px;border:1px solid var(--bnm-v);border-radius:var(--sb-bo-o,8px);padding:0 10px;background:var(--bnm-n);color:inherit;width:100%}" +
        ".bnm-gat{display:inline-flex;border:1px solid var(--bnm-v);border-radius:var(--sb-bo-o,8px);overflow:hidden}.bnm-gat button{min-height:41px;min-width:72px;border:0;background:var(--bnm-n);color:inherit;font-weight:600;padding:0 14px}" +
        ".bnm-gat button+button{border-left:1px solid var(--bnm-v)}.bnm-gat button.on{background:var(--bnm-c);color:var(--primary-color-contrast,#fff)}" +
        ".bnm-tt{display:inline-flex;align-items:center;min-height:41px;padding:0 14px;border-radius:var(--sb-bo-o,8px);font-weight:600;background:color-mix(in srgb,var(--bnm-c) 9%,transparent);color:var(--bnm-c);white-space:nowrap}" +
        ".bnm-tt.gui{background:color-mix(in srgb,var(--color-success,#16a34a) 12%,transparent);color:var(--color-success,#16a34a)}" +
        ".bnm-than{display:grid;grid-template-columns:220px minmax(0,1fr);gap:12px;margin-top:12px;align-items:start}" +
        ".bnm-muc{position:sticky;top:8px}.bnm-muc h3{font-size:15px;font-weight:700;margin:2px 4px 10px}.bnm-muc button{display:flex;align-items:center;gap:10px;width:100%;min-height:44px;border:0;background:none;border-radius:8px;padding:0 10px;text-align:left;color:inherit}" +
        ".bnm-muc button b{width:26px;height:26px;flex:0 0 26px;border-radius:50%;display:grid;place-items:center;border:1px solid var(--bnm-v);font-size:13px}" +
        ".bnm-muc button.on{background:color-mix(in srgb,var(--bnm-c) 9%,transparent);font-weight:600}.bnm-muc button.on b{background:var(--bnm-c);border-color:var(--bnm-c);color:var(--primary-color-contrast,#fff)}" +
        ".bnm-phai{display:flex;flex-direction:column;gap:12px;min-width:0}.bnm-phai h3{font-size:16px;font-weight:700;margin:0 0 10px;display:flex;align-items:center;gap:8px}.bnm-phai h3 i{color:var(--bnm-c)}" +
        ".bnm-kpi{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:10px;margin-bottom:12px}.bnm-kpi>div{display:flex;gap:10px;align-items:center;border:1px solid var(--bnm-v);border-radius:10px;padding:10px 12px;min-width:0}" +
        ".bnm-kpi i{font-size:24px;color:var(--bnm-c);flex:0 0 auto}.bnm-kpi small{display:block;font-size:12px;color:var(--text-muted,#6b7280)}.bnm-kpi b{font-size:22px;color:var(--bnm-c);white-space:nowrap}" +
        ".bnm-kpi>.tot{background:color-mix(in srgb,var(--color-success,#16a34a) 8%,transparent)}.bnm-kpi>.tot b,.bnm-kpi>.tot i{color:var(--color-success,#16a34a)}.bnm-kpi>.xau b,.bnm-kpi>.xau i{color:var(--color-danger,#dc2626)}" +
        ".bnm-can{font-size:13px;color:var(--text-muted,#6b7280);margin:-4px 0 8px}.bnm-can.canh{color:var(--color-warning-text,#b45309)}" +
        ".bnm-bang{width:100%;border-collapse:collapse;font-size:14px}.bnm-bang th{background:color-mix(in srgb,var(--bnm-c) 6%,transparent);font-weight:600;padding:8px;text-align:right;white-space:nowrap}" +
        ".bnm-bang td{padding:6px 8px;border-top:1px solid var(--bnm-v);text-align:right}.bnm-bang th:nth-child(-n+3),.bnm-bang td:nth-child(-n+3){text-align:left}.bnm-bang td:nth-child(3),.bnm-bang th:nth-child(3){text-align:center}" +
        ".bnm-bang input[type=text]{min-height:36px;width:100%;min-width:90px;border:1px solid var(--bnm-v);border-radius:8px;padding:0 8px;text-align:right;background:var(--bnm-n);color:inherit}.bnm-bang input.ten{text-align:left}" +
        ".bnm-bang input[type=checkbox]{width:18px;height:18px}.bnm-bang tr.tat td{opacity:.5}.bnm-bang .hs-tot{color:var(--color-success,#16a34a);font-weight:600}.bnm-bang .hs-vua{color:var(--color-warning-text,#b45309);font-weight:600}.bnm-bang .hs-xau{color:var(--color-danger,#dc2626);font-weight:600}" +
        ".bnm-cuon{overflow-x:auto}.bnm-them{margin-top:10px;min-height:41px}" +
        ".bnm-hai{display:grid;grid-template-columns:1fr 1fr;gap:12px}.bnm-phai textarea{width:100%;min-height:76px;border:1px solid var(--bnm-v);border-radius:8px;padding:8px 10px;background:var(--bnm-n);color:inherit;resize:vertical}" +
        ".bnm-kh{display:grid;grid-template-columns:minmax(0,1fr) 220px;gap:12px;align-items:end}.bnm-kh label{margin:0;font-size:13px;font-weight:600;display:flex;flex-direction:column;gap:4px}.bnm-kh input{min-height:41px;border:1px solid var(--bnm-v);border-radius:8px;padding:0 10px;width:100%}" +
        ".bnm-chan{display:flex;flex-wrap:wrap;gap:10px;align-items:center;justify-content:flex-end}.bnm-chan .chidao{margin-right:auto;display:flex;align-items:center;gap:8px;font-weight:600;color:var(--color-danger,#dc2626);min-height:41px}" +
        ".bnm-chan .chidao input{width:18px;height:18px}.bnm-chan .btn{min-height:41px;min-width:max-content;display:inline-flex;align-items:center;gap:6px}" +
        ".bnm-ktra{border-left:4px solid var(--color-warning,#f59e0b);background:color-mix(in srgb,var(--color-warning,#f59e0b) 8%,transparent);border-radius:8px;padding:10px 14px;font-size:14px}.bnm-ktra.ok{border-color:var(--color-success,#16a34a);background:color-mix(in srgb,var(--color-success,#16a34a) 8%,transparent)}.bnm-ktra ul{margin:4px 0 0;padding-left:18px}" +
        ".bnm-gan{font-size:13px}.bnm-gan li{padding:3px 0}.bnm-trong{padding:18px;text-align:center;color:var(--text-muted,#6b7280)}" +
        ".bnm-xt-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
        ".bnm-xt{background:var(--bg-card,#fff);color:var(--text-color,#1f2937);border-radius:12px;width:min(820px,100%);max-height:92vh;display:flex;flex-direction:column}" +
        ".bnm-xt header{display:flex;align-items:center;justify-content:space-between;padding:12px 16px;border-bottom:1px solid var(--border-color,#dfe3ea)}.bnm-xt header h3{margin:0;font-size:17px}" +
        ".bnm-xt header .close{min-width:41px;min-height:41px}.bnm-xt .nd{padding:14px 18px;overflow:auto}.bnm-xt .nd h4{font-size:15px;margin:14px 0 6px}.bnm-xt .nd p{white-space:pre-wrap;margin:0}" +
        "@media (max-width:1199.98px){.bnm-kpi{grid-template-columns:repeat(3,minmax(0,1fr))}.bnm-loc{grid-template-columns:1fr 1fr}}" +
        "@media (max-width:767.98px){.bnm-than{grid-template-columns:1fr}.bnm-muc{display:none}.bnm-kpi{grid-template-columns:1fr 1fr}.bnm-hai,.bnm-kh,.bnm-loc{grid-template-columns:1fr}.bnm-chan .btn{flex:1 1 calc(50% - 10px)}.bnm-chan .chidao{flex:1 1 100%}}";

    /* ===== 13/12/2026 — «Tóm tắt cuối ngày» (kỳ Ngày): số người theo buổi + khối / công đoạn luỹ kế / tổng ~ % + khó khăn → văn bản kiểu
       báo cáo tay của người quản lý (sao chép dán Zalo / Telegram), lưu vào chính báo cáo ngày (KhoiLuong CongDoan = 1 + cột TomTatNgay),
       gửi → chuông người có thẩm quyền dự án. SQL DOCUMENTS/DuAn/baocao_cuoingay_13-12.sql (lệnh bcn-cn-doc / bcn-cn-ghi / bcn-cn-tom). */
    function cnPt(da, tong) { if (!(tong > 0) || da == null) return "—"; return soVN(da * 100 / tong, 2) + "%"; }
    function cnKhoa(k, c) { return "CD:" + String(k || "").trim() + "|" + String(c || "").trim(); }
    function cnDocJson(s) { if (!s) return null; if (typeof s === "object") return s; try { return JSON.parse(s); } catch (e) { return null; } }
    // phần tử KhoiLuong CongDoan = 1 → [{Ten, Tong, DonVi, cd:[{Ten, LuyKe, Tong, LK0}]}]
    function cnDocKhoi(kl, giuLK) {
        var a = cnDocJson(kl) || [], ds = [], m = {};
        (Array.isArray(a) ? a : []).forEach(function (x) {
            if (!x || !x.CongDoan) return;
            var kt = x.Khoi || "", k = m[kt];
            if (!k) { k = m[kt] = { Ten: kt, Tong: x.KhoiTong == null ? null : +x.KhoiTong, DonVi: x.DonVi || "", cd: [] }; ds.push(k); }
            var lk = x.LuyKe == null ? null : +x.LuyKe;
            k.cd.push({ Ten: x.TenCD != null ? x.TenCD : (x.Ten || ""), LuyKe: lk, Tong: x.TongRieng == null ? null : +x.TongRieng, LK0: giuLK ? lk : (lk == null ? 0 : lk - (+x.Ky || 0)) });
        });
        return ds;
    }
    function cnTong(k, c) { return c.Tong != null ? c.Tong : k.Tong; }
    // o = { Ten, Ngay, S, C, T, khoi, KhoKhan, DeXuat }
    function cnVanBan(o) {
        var l = ["Báo cáo " + (o.Ten || "") + " ngày " + ngayVN(o.Ngay)];
        [["S", "Sáng"], ["C", "Chiều"], ["T", "Tối"]].forEach(function (b) { if (o[b[0]] != null && o[b[0]] !== "") l.push(b[1] + ": " + soVN(+o[b[0]], 0)); });
        (o.khoi || []).forEach(function (k) {
            if (!k.Ten && !k.cd.length) return;
            l.push(k.Ten + (k.Tong != null ? " " + soVN(k.Tong, 3) + (k.DonVi ? " " + k.DonVi : "") : ""));
            k.cd.forEach(function (c) { if (!c.Ten) return; var t = cnTong(k, c); l.push("- " + c.Ten + ": " + soVN(c.LuyKe == null ? 0 : c.LuyKe, 3) + (t != null ? "/" + soVN(t, 3) + " ~ " + cnPt(c.LuyKe || 0, t) : "")); });
        });
        if (o.KhoKhan) l.push("Khó khăn: " + o.KhoKhan);
        if (o.DeXuat) l.push("Kiến nghị: " + o.DeXuat);
        return l.join("\n");
    }
    function cnChep(txt) {
        function cu() { var t = document.createElement("textarea"); t.value = txt; t.setAttribute("readonly", ""); t.style.position = "fixed"; t.style.opacity = "0"; document.body.appendChild(t); t.select(); var ok = false; try { ok = document.execCommand("copy"); } catch (e) { } t.remove(); bao(ok, ok ? "Đã sao chép — dán vào Zalo / Telegram." : "Không sao chép được, hãy chọn chữ rồi Ctrl+C."); }
        if (navigator.clipboard && w.isSecureContext) navigator.clipboard.writeText(txt).then(function () { bao(true, "Đã sao chép — dán vào Zalo / Telegram."); }, cu); else cu();
    }
    var CSS_CN = ".bnm-cn h3 small{font-weight:400;color:var(--text-muted,#6b7280);margin-left:6px}" +
        ".bnm-cn__luoi{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,440px),1fr));gap:14px}.bnm-cn__luoi>*{min-width:0}" +
        ".bnm-cn__buoi{display:grid;grid-template-columns:minmax(0,1.4fr) repeat(3,minmax(0,1fr));gap:8px 10px;margin-bottom:10px}@media (max-width:575.98px){.bnm-cn__buoi{grid-template-columns:repeat(3,minmax(0,1fr))}.bnm-cn__buoi>label:first-child{grid-column:1/-1}}" +
        ".bnm-cn label{margin:0;display:flex;flex-direction:column;gap:3px;font-size:12.5px;font-weight:600;min-width:0}.bnm-cn label small{font-weight:400;color:var(--text-muted,#6b7280)}" +
        ".bnm-cn input{min-height:41px;border:1px solid var(--bnm-v);border-radius:var(--sb-bo-o,8px);padding:0 8px;background:var(--bnm-n);color:inherit;width:100%;min-width:0}" +
        ".bnm-cn input[type=number]{text-align:right}.bnm-cn input:focus{border-color:var(--bnm-c);outline:0}" +
        ".bnm-cn__khoi{border:1px solid var(--bnm-v);border-radius:var(--sb-bo-o,8px);padding:8px;margin-bottom:8px}" +
        ".bnm-cn__kdau{display:grid;grid-template-columns:minmax(0,1fr) 96px 70px 41px;gap:6px;align-items:center;margin-bottom:6px}.bnm-cn__kdau input:first-child{font-weight:700}" +
        ".bnm-cn__cd{display:grid;grid-template-columns:minmax(110px,1fr) 84px 84px 64px 41px;gap:6px;align-items:center;margin-top:4px}" +
        ".bnm-cn__cd .pt{font-size:12.5px;text-align:right;white-space:nowrap}.bnm-cn__cd .pt small{display:block;color:var(--color-success,#15803d)}" +
        "@media (max-width:575.98px){.bnm-cn__cd{grid-template-columns:minmax(0,1fr) minmax(0,1fr) 64px 41px;margin-top:10px}.bnm-cn__cd>input:first-child{grid-column:1/-1}.bnm-cn__kdau{grid-template-columns:minmax(0,1fr) 80px 56px 41px}}" +
        ".bnm-cn__x{min-width:41px;min-height:41px;border:1px solid var(--bnm-v);border-radius:var(--sb-bo-o,8px);background:var(--bnm-n);color:var(--text-muted,#6b7280)}" +
        ".bnm-cn__nut{display:flex;flex-wrap:wrap;gap:8px;margin-top:6px}.bnm-cn__nut .btn{min-height:41px;min-width:max-content}" +
        ".bnm-cn__vb{white-space:pre-wrap;font:13.5px/1.55 var(--font-family,inherit);background:var(--bg-body,#f6f7f9);border:1px solid var(--bnm-v);border-radius:var(--sb-bo-o,8px);padding:10px 12px;margin:0;max-height:420px;overflow:auto}" +
        ".bnm-cn textarea.bnm-cn__vb{width:100%;font-weight:400;min-height:260px;resize:vertical;color:inherit;display:block}.bnm-cn textarea.bnm-cn__vb:focus{border-color:var(--bnm-c);outline:0}" +
        ".bnm-cn__suatay{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;font-size:12.5px;color:var(--text-muted,#6b7280);margin:6px 0 0}.bnm-cn__suatay .btn{min-height:41px;min-width:max-content}" +
        ".bnm-cn__so{font-size:12.5px;color:var(--text-muted,#6b7280);margin:6px 0 0}" +
        ".bnm-tip{margin:8px 0 2px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);padding:10px;background:var(--bg-card,#fff)}" +
        ".bnm-tip .bnm-cn__vb{max-height:300px}.bnm-tip .bnm-cn__nut .btn{min-height:41px}.bnm-tip__dau{display:flex;align-items:center;gap:8px;margin-bottom:6px;font-size:12.5px;color:var(--text-muted,#6b7280)}.bnm-tip__dau b{color:var(--text-color,#1f2937)}.bnm-tip__dau button{margin-left:auto}" +
        ".bnm-tip .bnm-trong{padding:8px;text-align:center;color:var(--text-muted,#6b7280)}" +
        ".bnm-tip__dau>span{flex:1 1 auto;min-width:0}.bnm-tip__dau>button{flex:0 0 auto;margin-left:0}" +
        ".bnm-tip__ic{flex:0 0 auto;display:inline-flex;align-items:center;justify-content:center;color:var(--xl-p,var(--primary-color));text-decoration:none}.bnm-tip__ic:hover{border-color:var(--primary-color);background:color-mix(in srgb,var(--primary-color) 8%,transparent);color:var(--xl-p,var(--primary-color))}" +
        ".bnm-tip{--bnm-v:var(--border-color,#dfe3ea);--bnm-n:var(--bg-card,#fff);--bnm-c:var(--primary-color)}.bnm-tip pre.bnm-cn__vb{color:inherit}" +
        ".bnm-tip--gon{border:0;padding:0 6px;background:transparent}.bnm-tip--gon>.bnm-tip__dau{margin-bottom:0}" +
        ".bnm-tip__nhanh{display:grid;gap:8px;margin-top:8px;border-top:1px dashed var(--border-color,#dfe3ea);padding-top:8px}.bnm-tip__nhanh label{margin:0;display:flex;flex-direction:column;gap:3px;font-size:12.5px;font-weight:600}.bnm-tip__nhanh label small{font-weight:400;color:var(--text-muted,#6b7280)}" +
        ".bnm-tip__nhanh textarea{min-height:200px;resize:vertical;font-weight:400;white-space:pre-wrap;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);padding:8px;background:var(--bg-card,#fff);color:inherit}.bnm-tip__nhanh input{min-height:41px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);padding:0 8px;background:var(--bg-card,#fff);color:inherit}";
    function cssCn() { if (!$("#bnmCssCn").length) $("<style id='bnmCssCn'>").text(CSS_CN).appendTo("head"); }
    /* Tip «Điểm danh hôm nay» (và nơi khác): SBBaoCaoNhanh.tip(el, { duAnId, ngay, dong }) — chỉ đọc, so với báo cáo ngày trước */
    function tip(el, o) {
        cssCn(); var $e = $(el).addClass("bnm-tip"); o = o || {};
        function dong() { $e.remove(); if (o.dong) o.dong(); }
        goi("bcn-cn-tom", { DuAnId: o.duAnId, Ngay: o.ngay }).done(function (r) {
            var ds = (r.Data && r.Data[0]) || [], a = ds[0], b = ds[1];
            var moBc = "/XuLyCongViec/BaoCaoNhanh?duan=" + encodeURIComponent(o.duAnId) + "&loai=NGAY&ngay=" + encodeURIComponent(o.ngay || "");
            /* 16/12 chủ dự án «các nút Gửi báo cáo nhanh, Lập báo cáo đầy đủ: hiển thị icon thôi» — hai nút biểu tượng cùng hàng với dòng chữ; chưa có báo cáo thì bỏ luôn khung viền */
            function nutIc(nhanhNua, ten) {
                return (nhanhNua ? "<button type='button' class='bnm-cn__x bnm-tip__ic' data-tip-nhanh title='Gửi báo cáo nhanh" + (o.ngay ? " ngày " + ngayVN(o.ngay) : "") + "' aria-label='Gửi báo cáo nhanh'><i class='fas fa-bolt' aria-hidden='true'></i></button>" : "") +
                    "<a class='bnm-cn__x bnm-tip__ic' href='" + moBc + "' title='" + ten + "' aria-label='" + ten + "'><i class='fas fa-pen' aria-hidden='true'></i></a>";
            }
            $e.toggleClass("bnm-tip--gon", !a);
            if (!a) { $e.html("<div class='bnm-tip__dau'><span>Dự án chưa có báo cáo cuối ngày" + (o.ngay ? " " + ngayVN(o.ngay) : "") + ".</span>" + nutIc(true, "Lập báo cáo đầy đủ") + "<button type='button' class='bnm-cn__x' data-tip-dong aria-label='Đóng'>&times;</button></div><div data-tip-form></div>"); return; }   // 14/12: gửi nhanh ngay tại đây
            var tt = cnDocJson(a.TomTatNgay) || {}, khoi = cnDocKhoi(a.KhoiLuong, true);
            var txt = tt.Text || (khoi.length || tt.S != null ? cnVanBan({ Ten: tt.Ten || a.MaDuAn, Ngay: a.TuNgay, S: tt.S, C: tt.C, T: tt.T, khoi: khoi, KhoKhan: a.KhoKhan }) : ("Báo cáo " + (a.MaDuAn || "") + " ngày " + ngayVN(a.TuNgay) + "\n" + (a.NoiDung || "") + (a.KhoKhan ? "\nKhó khăn: " + a.KhoKhan : "")));
            var so = [];
            if (b) {   // so với báo cáo ngày trước
                var tb = cnDocJson(b.TomTatNgay) || {}, lk = {};
                cnDocKhoi(b.KhoiLuong, true).forEach(function (k) { k.cd.forEach(function (c) { lk[cnKhoa(k.Ten, c.Ten)] = c.LuyKe || 0; }); });
                if (tt.S != null && tb.S != null) so.push("Người: sáng " + tb.S + "→" + tt.S + ", chiều " + tb.C + "→" + tt.C + ", tối " + tb.T + "→" + tt.T);
                khoi.forEach(function (k) { k.cd.forEach(function (c) { var t = lk[cnKhoa(k.Ten, c.Ten)]; if (t != null && (c.LuyKe || 0) !== t) so.push(k.Ten + " · " + c.Ten + ": " + ((c.LuyKe || 0) - t > 0 ? "+" : "") + soVN((c.LuyKe || 0) - t, 3)); }); });
            }
            var homNayKhac = o.ngay && String(a.TuNgay).slice(0, 10) !== String(o.ngay).slice(0, 10);
            $e.html("<div class='bnm-tip__dau'><span>" + (homNayKhac ? "<b>Chưa có báo cáo ngày " + ngayVN(o.ngay) + "</b> — bản gần nhất " + ngayVN(a.TuNgay) : "<b>Báo cáo cuối ngày " + ngayVN(a.TuNgay) + "</b>") + (a.NguoiBaoCao ? " · " + E(a.NguoiBaoCao) : "") + "</span>" + nutIc(homNayKhac, "Lập / sửa báo cáo") + "<button type='button' class='bnm-cn__x' data-tip-dong aria-label='Đóng'>&times;</button></div>" +
                "<pre class='bnm-cn__vb'>" + E(txt) + "</pre>" + (so.length ? "<p class='bnm-cn__so'><b>So với " + ngayVN(b.TuNgay) + ":</b> " + E(so.join(" · ")) + "</p>" : "") +
                "<div class='bnm-cn__nut'><button type='button' class='btn btn-light border' data-tip-chep><i class='far fa-copy mr-1' aria-hidden='true'></i>Sao chép</button>" +
                "<a class='btn btn-light border' href='/QuanLyDuAn/Index#sbxem=" + encodeURIComponent(String(o.duAnId).toLowerCase()) + "&tab=baocao'><i class='fas fa-folder-open mr-1' aria-hidden='true'></i>Xem dự án</a>" +
                "</div><div data-tip-form></div>");
            $e.find("[data-tip-chep]").on("click", function () { cnChep(txt); });
        }).fail(function (m) { $e.html("<div class='bnm-tip__dau'><span>" + E(m) + "</span><button type='button' class='bnm-cn__x' data-tip-dong aria-label='Đóng'>&times;</button></div>"); })
          .always(function () { $e.off("click.tip").on("click.tip", "[data-tip-dong]", dong).on("click.tip", "[data-tip-nhanh]", function () { nhanh($e, o); }); });
    }
    /* 14/12 chủ dự án «có nút gửi báo cáo nhanh: thao tác thì lưu thành kết quả báo cáo mà không cần phải vào trang tạo báo cáo»:
       ngay trong khung tóm tắt — số người theo buổi tự đếm + khối · công đoạn chép luỹ kế báo cáo trước (bcn-cn-doc) → văn bản sửa được + ô khó khăn
       → «Gửi» lưu báo cáo dự án kỳ Ngày (bcn-bc-luu, cùng đường trang Tạo báo cáo) + tóm tắt cuối ngày (bcn-cn-ghi, chuông người có thẩm quyền). */
    function cnItemsTu(khoi) {
        var a = [];
        (khoi || []).forEach(function (k) {
            k.cd.forEach(function (x) {
                if (!x.Ten) return; var t = cnTong(k, x), lk = x.LuyKe == null ? null : x.LuyKe;
                a.push({ Id: cnKhoa(k.Ten, x.Ten), CongDoan: 1, Khoi: k.Ten, KhoiTong: k.Tong, TongRieng: x.Tong, Ten: k.Ten + " · " + x.Ten, TenCD: x.Ten, DonVi: k.DonVi, KH: t, KhoiLuongKH: t,
                         LuyKe: lk, Ky: lk == null ? null : Math.round((lk - (x.LK0 || 0)) * 1000) / 1000, Chon: true, Them: false, Nguon: "TAY" });
            });
        });
        return a;
    }
    function nhanh($e, o) {
        var $f = $e.find("[data-tip-form]"); if ($f.children().length) { $f.empty(); return; }
        $f.html("<div class='bnm-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang đếm người theo buổi…</div>");
        goi("bcn-cn-doc", { DuAnId: o.duAnId, Ngay: o.ngay }).done(function (r) {
            var d = r.Data || [], tu = (d[0] || [])[0] || { S: 0, C: 0, T: 0 }, tr = (d[1] || [])[0], trTom = tr ? cnDocJson(tr.TomTatNgay) || {} : {};
            var khoi = tr ? cnDocKhoi(tr.KhoiLuong, true) : [], ten = trTom.Ten || o.ma || "";
            var goc = cnVanBan({ Ten: ten, Ngay: o.ngay, S: tu.S, C: tu.C, T: tu.T, khoi: khoi });
            $f.html("<div class='bnm-tip__nhanh'><label><span>Văn bản báo cáo — sửa trực tiếp trước khi gửi" + (tr ? " <small>(luỹ kế chép từ báo cáo " + ngayVN(tr.TuNgay) + ", sửa số hôm nay)</small>" : "") + "</span>" +
                "<textarea class='bnm-cn__vb' data-tn='vb' aria-label='Văn bản báo cáo nhanh'>" + E(goc) + "</textarea></label>" +
                "<label><span>Khó khăn <small>(nếu có)</small></span><input type='text' data-tn='kk' maxlength='1000' placeholder='Nhân sự, thiết bị, tài liệu…'></label>" +
                "<div class='bnm-cn__nut'><button type='button' class='btn btn-primary' data-tn='gui'><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi báo cáo</button>" +
                "<button type='button' class='btn btn-light border' data-tn='huy'>Huỷ</button></div>" +
                "<small class='text-muted'>Gửi là báo ngay (chuông + Telegram) tới chủ trì, người quản lý chấm công, người phụ trách báo cáo của dự án.</small></div>");
            $f.find("[data-tn='vb']").trigger("focus");
            $f.on("click", "[data-tn='huy']", function () { $f.off().empty(); });
            $f.on("click", "[data-tn='gui']", function () {
                var $b = $(this), vb = $.trim($f.find("[data-tn='vb']").val() || ""), kk = $.trim($f.find("[data-tn='kk']").val() || "");
                if (!vb) { bao(false, "Nhập nội dung báo cáo."); return; }
                var sua = vb !== goc, dong = vb.split("\n").slice(1).filter(function (z) { return $.trim(z) && !/^(Khó khăn|Kiến nghị): /.test(z); });
                var kl = cnItemsTu(khoi), conLai = kl.filter(function (z) { return z.KH > 0 && (z.LuyKe || 0) < z.KH; }).map(function (z) { return z.Ten; });
                var x = { DuAnId: o.duAnId, Loai: "NGAY", Ngay: o.ngay, Id: null, TrangThai: 1, NoiDung: dong.map(function (z) { return "• " + z.replace(/^- /, "   "); }).join("\n") || vb,
                          KhoKhan: kk, DeXuat: "", KeHoachTiep: conLai.length ? "Tiếp tục: " + conLai.join("; ") : "Tiếp tục công việc theo kế hoạch", CanChiDao: false, KhoiLuong: kl };
                var tom = { S: +tu.S || 0, C: +tu.C || 0, T: +tu.T || 0, Ten: ten, Tu: { S: tu.S, C: tu.C, T: tu.T }, Text: vb + (kk ? "\nKhó khăn: " + kk : ""), Sua: sua ? 1 : 0 };
                $b.prop("disabled", true);
                goi("bcn-bc-luu", x).then(function (r2) {
                    var k = ((r2.Data || [])[0] || [])[0] || {};
                    if (!k.Id) return $.Deferred().reject("Chưa lưu được báo cáo.").promise();
                    return goi("bcn-cn-ghi", { Id: k.Id, TomTat: tom, Gui: true });
                }).done(function (g) {
                    var n = +((((g.Data || [])[0] || [])[0] || {}).SoChuong) || 0;
                    bao(true, "Đã gửi báo cáo cuối ngày" + (n ? " — báo " + n + " người liên quan dự án (chuông + Telegram)." : "."));
                    $e.off("click.tip").html("<div class='bnm-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</div>"); tip($e[0], o);
                }).fail(function (m) { bao(false, m); $b.prop("disabled", false); });
            });
        }).fail(function (m) { $f.html("<div class='bnm-trong'>" + E(m) + "</div>"); });
    }
    function css() { if (!$("#bnmCss").length) $("<style id='bnmCss'>").text(CSS).appendTo("head"); }

    function ve(host, opt) {
        css(); cssCn(); opt = opt || {};
        var $h = $(host); if (!$h.length) return;
        var st = { loai: (opt.loai || "NGAY").toUpperCase(), ngay: opt.ngay || iso(new Date()), da: String(opt.duAnId || "").toLowerCase(), dsDa: [], kq: null, hm: [], them: [], sua: false };
        if (!LOAI[st.loai]) st.loai = "NGAY";
        $h.addClass("bnm").html(
            "<div class='bnm-the'><div class='bnm-dau'><span class='bnm-dau__ic' aria-hidden='true'><i class='fas fa-file-medical-alt'></i></span><div><h2>Tạo báo cáo dự án</h2><small>Cập nhật kết quả thực hiện, khó khăn và kế hoạch tiếp theo — bám theo Kế hoạch chi phí của dự án.</small></div></div>" +
            "<div class='bnm-loc'><label><span>Dự án <i>*</i></span><select data-bn='da'><option value=''>Đang tải…</option></select></label>" +
            "<label><span>Kỳ báo cáo <i>*</i></span><span class='bnm-gat' role='group' aria-label='Kỳ báo cáo'>" + Object.keys(LOAI).map(function (k) { return "<button type='button' data-bn-loai='" + k + "'>" + LOAI[k][0] + "</button>"; }).join("") + "</span></label>" +
            "<label><span>Ngày báo cáo <i>*</i></span><input type='date' data-bn='ngay' value='" + E(st.ngay) + "'></label>" +
            "<label><span>Trạng thái</span><span class='bnm-tt' data-bn='tt'>Chưa lập</span></label></div></div>" +
            "<div class='bnm-than'><nav class='bnm-the bnm-muc' aria-label='Nội dung báo cáo'><h3>Nội dung báo cáo</h3>" +
            [["kq", "Kết quả thực hiện"], ["kk", "Khó khăn, vướng mắc"], ["dx", "Đề xuất, kiến nghị"], ["kh", "Kế hoạch tiếp theo"]].map(function (m, i) { return "<button type='button' data-bn-muc='" + m[0] + "'" + (i ? "" : " class='on'") + "><b>" + (i + 1) + "</b>" + m[1] + "</button>"; }).join("") +
            "<div class='bnm-gan' data-bn='gan'></div></nav>" +
            "<div class='bnm-phai'><section class='bnm-the bnm-cn' data-bn='cn' hidden aria-label='Tóm tắt cuối ngày'></section><section class='bnm-the' id='bnm-kq'><h3><i class='fas fa-clipboard-check' aria-hidden='true'></i>1. Kết quả thực hiện&nbsp;<span data-bn='kyten'></span></h3><div data-bn='kpi'></div><div data-bn='bang'><div class='bnm-trong'>Đang tải…</div></div>" +
            "<label style='display:block;margin:10px 0 0;font-size:13px;font-weight:600'><span data-bn='ndnhan'>Ghi chú kết quả (nếu có)</span><textarea data-bn-f='NoiDung' maxlength='4000' placeholder='Đã hoàn thành…, chất lượng…'></textarea></label></section>" +
            "<div class='bnm-hai'><section class='bnm-the' id='bnm-kk'><h3><i class='fas fa-exclamation-triangle' aria-hidden='true'></i>2. Khó khăn, vướng mắc</h3><textarea data-bn-f='KhoKhan' maxlength='4000' placeholder='Nhân sự, thiết bị, tài liệu, phối hợp…'></textarea></section>" +
            "<section class='bnm-the' id='bnm-dx'><h3><i class='far fa-lightbulb' aria-hidden='true'></i>3. Đề xuất, kiến nghị</h3><textarea data-bn-f='DeXuat' maxlength='4000' placeholder='Bổ sung nhân sự, thiết bị, kinh phí…'></textarea></section></div>" +
            "<section class='bnm-the' id='bnm-kh'><h3><i class='far fa-calendar-alt' aria-hidden='true'></i>4. Kế hoạch tiếp theo</h3><div class='bnm-kh'><textarea data-bn-f='KeHoachTiep' maxlength='4000' placeholder='Khối lượng dự kiến, việc ưu tiên kỳ tới…'></textarea>" +
            "<label>Thời hạn mong muốn<input type='date' data-bn-f='ThoiHanMongMuon'></label></div></section>" +
            "<div data-bn='ktra'></div>" +
            "<div class='bnm-the bnm-chan'><label class='chidao'><input type='checkbox' data-bn-f='CanChiDao'>Cần Ban Giám đốc chỉ đạo</label>" +
            "<button type='button' class='btn btn-light border' data-bn-nut='nhap'><i class='far fa-save' aria-hidden='true'></i>Lưu nháp</button>" +
            "<button type='button' class='btn btn-light border' data-bn-nut='ktra'><i class='fas fa-check' aria-hidden='true'></i>Kiểm tra dữ liệu</button>" +
            "<button type='button' class='btn btn-light border' data-bn-nut='xem'><i class='far fa-eye' aria-hidden='true'></i>Xem trước</button>" +
            "<button type='button' class='btn btn-primary' data-bn-nut='gui'><i class='fas fa-paper-plane' aria-hidden='true'></i>Gửi báo cáo</button></div></div></div>");

        function veLoai() { $h.find("[data-bn-loai]").each(function () { var on = this.getAttribute("data-bn-loai") === st.loai; $(this).toggleClass("on", on).attr("aria-pressed", on); }); $h.find("[data-bn='kyten']").text(LOAI[st.loai][1]); }
        veLoai();
        if (w.SBNgayVi) try { w.SBNgayVi.quet($h[0]); } catch (e) { }

        // ---- dự án theo thẩm quyền ----
        goi("bcn-da", {}).done(function (r) {
            st.dsDa = (r.Data && r.Data[0]) || [];
            var $s = $h.find("[data-bn='da']");
            if (!st.dsDa.length) { $s.html("<option value=''>Bạn chưa được phân công báo cáo dự án nào</option>"); $h.find("[data-bn='bang']").html("<div class='bnm-trong'>Không có dự án để báo cáo.</div>"); return; }
            if (!st.dsDa.some(function (d) { return String(d.Id).toLowerCase() === st.da; })) st.da = String(st.dsDa[0].Id).toLowerCase();
            $s.html(st.dsDa.map(function (d) { var id = String(d.Id).toLowerCase(); return "<option value='" + E(id) + "'" + (id === st.da ? " selected" : "") + ">" + (d.DaBaoCaoTuan ? "✓ " : "● ") + E((d.MaDuAn ? d.MaDuAn + " · " : "") + (d.TenDuAn || "")) + "</option>"; }).join(""));
            nap();
        }).fail(function (m) { $h.find("[data-bn='da']").html("<option value=''>" + E(m) + "</option>"); });

        function nap(id) {
            if (!st.da) return;
            $h.find("[data-bn='bang']").html("<div class='bnm-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang tải…</div>"); $h.find("[data-bn='kpi']").empty(); $h.find("[data-bn='ktra']").empty();
            var du = { DuAnId: st.da, Loai: st.loai, Ngay: st.ngay }; if (id) du.Id = id;
            goi("bcn-bc", du).done(nhan).fail(function (m) { $h.find("[data-bn='bang']").html("<div class='bnm-trong'>" + E(m) + "</div>"); });
        }
        function nhan(r) {
            var d = r.Data || [], k = (d[0] && d[0][0]) || {}; st.kq = k; st.sua = false;
            st.coKH = !!k.KeHoachId;
            var cu = []; try { cu = k.KhoiLuong ? JSON.parse(k.KhoiLuong) : []; } catch (e) { cu = []; }
            var cuMap = {}; (cu || []).forEach(function (x) { if (x && x.Id) cuMap[String(x.Id).toLowerCase()] = x; });
            st.hm = st.coKH ? (d[1] || []).map(function (x) {
                var c = cuMap[String(x.Id).toLowerCase()];
                return { Id: x.Id, Ten: x.Ten, DonVi: x.DonVi || "", KH: +x.KhoiLuongKH || 0, KeHoach: x.ChiTieuKy == null ? null : +x.ChiTieuKy, TuDong: +x.ThucHienKy || 0,
                         LuyKe0: (+x.LuyKe || 0) - (+x.ThucHienKy || 0), ChiTieuLuyKe: x.ChiTieuLuyKe == null ? null : +x.ChiTieuLuyKe,
                         Ky: c && c.Ky != null ? +c.Ky : (+x.ThucHienKy || 0), Chon: c ? c.Chon !== false : true };
            }) : [];
            st.them = (cu || []).filter(function (x) { return x && x.Them; }).map(function (x) { return { Id: x.Id, Ten: x.Ten || "", DonVi: x.DonVi || "", KeHoach: x.KeHoach == null ? null : +x.KeHoach, Ky: x.Ky == null ? null : +x.Ky, Chon: x.Chon !== false, Them: true }; });
            ["NoiDung", "KhoKhan", "DeXuat", "KeHoachTiep"].forEach(function (f) { $h.find("[data-bn-f='" + f + "']").val(f === "NoiDung" ? ghiChuTu(k.NoiDung) : (k[f] || "")); });
            $h.find("[data-bn-f='ThoiHanMongMuon']").val(iso(k.ThoiHanMongMuon)).trigger("change");
            $h.find("[data-bn-f='CanChiDao']").prop("checked", !!k.CanChiDao);
            var $tt = $h.find("[data-bn='tt']");
            $tt.toggleClass("gui", k.TrangThai === 1).text(k.Id ? (k.TrangThai === 1 ? "Đã gửi " + ngayVN(k.NgaySua || k.NgayTao) : "Bản nháp") : "Chưa lập");
            $h.find("[data-bn-nut='gui']").html("<i class='fas fa-paper-plane' aria-hidden='true'></i>" + (k.TrangThai === 1 ? "Gửi lại báo cáo" : "Gửi báo cáo"));
            $h.find("[data-bn='ndnhan']").text(st.coKH ? "Ghi chú kết quả (nếu có)" : "Kết quả thực hiện *");
            veBang(); veGan(d[2] || []);
            if (st.loai === "NGAY") napCn(cu); else { st.cn = null; $h.find("[data-bn='cn']").prop("hidden", true).empty(); }
        }
        // ---- 13/12/2026: Tóm tắt cuối ngày ----
        function napCn(cu) {
            var $c = $h.find("[data-bn='cn']").prop("hidden", false).html("<div class='bnm-trong'><i class='fas fa-circle-notch fa-spin' aria-hidden='true'></i> Đang đếm người theo buổi…</div>");
            var daChon = st.da, ngayChon = st.ngay;
            goi("bcn-cn-doc", { DuAnId: st.da, Ngay: st.ngay }).done(function (r) {
                if (daChon !== st.da || ngayChon !== st.ngay) return;
                var d = r.Data || [], tu = (d[0] || [])[0] || { S: 0, C: 0, T: 0, SoDiemDanh: 0, SoChamCong: 0 }, tr = (d[1] || [])[0], ghi = st.cnGiu || cnDocJson(((d[2] || [])[0] || {}).TomTatNgay) || cnDocJson((st.kq || {}).TomTatNgay); st.cnGiu = null;
                var trTom = tr ? cnDocJson(tr.TomTatNgay) || {} : {}, khoi = cnDocKhoi(cu, false), lkTr = {};
                if (tr) cnDocKhoi(tr.KhoiLuong, true).forEach(function (k) { k.cd.forEach(function (c) { lkTr[cnKhoa(k.Ten, c.Ten)] = c.LuyKe || 0; }); });
                if (!khoi.length && tr) { khoi = cnDocKhoi(tr.KhoiLuong, true); }   // chép khối / công đoạn + luỹ kế hôm trước
                var da = st.dsDa.filter(function (o) { return String(o.Id).toLowerCase() === st.da; })[0] || {};
                st.cn = { tu: tu, S: ghi && ghi.S != null ? ghi.S : tu.S, C: ghi && ghi.C != null ? ghi.C : tu.C, T: ghi && ghi.T != null ? ghi.T : tu.T,
                          Ten: (ghi && ghi.Ten) || trTom.Ten || da.MaDuAn || "", khoi: khoi, sua: ghi && ghi.Sua && ghi.Text ? ghi.Text : null, tr: tr ? { Ngay: tr.TuNgay, S: trTom.S, C: trTom.C, T: trTom.T, lk: lkTr } : null };
                veCn();
            }).fail(function (m) { $c.html("<div class='bnm-trong'>" + E(m) + "</div>"); });
        }
        function cnObj() { var c = st.cn; return { Ten: c.Ten, Ngay: st.ngay, S: c.S, C: c.C, T: c.T, khoi: c.khoi, KhoKhan: $.trim($h.find("[data-bn-f='KhoKhan']").val() || ""), DeXuat: $.trim($h.find("[data-bn-f='DeXuat']").val() || "") }; }
        // 13/12 chủ dự án «Mẫu báo cáo nhanh cho phép chỉnh lại để gửi báo cáo»: văn bản xem trước sửa được; đã sửa tay thì giữ nguyên
        // (số liệu đổi không ghi đè), «Tạo lại từ số liệu» bỏ phần sửa. Văn bản này dùng cho Sao chép, Gửi (chuông / 21h Telegram), tip và nội dung báo cáo dự án.
        function cnVb() { return st.cn && st.cn.sua != null ? st.cn.sua : cnVanBan(cnObj()); }
        function veVb() {
            if (!st.cn) return;
            var $t = $h.find("[data-cn='vb']");
            if (st.cn.sua == null && $t.length && $t.val() !== cnVanBan(cnObj())) $t.val(cnVanBan(cnObj()));
            if (st.cn.sua != null && $t.length && !$t.is(":focus") && $t.val() !== st.cn.sua) $t.val(st.cn.sua);
            $h.find("[data-cn='suatay']").prop("hidden", st.cn.sua == null);
        }
        function veCn() {
            var c = st.cn, tu = c.tu, tr = c.tr;
            function oSo(f, nhan) { return "<label>" + nhan + (tu[f] !== c[f] ? " <small>tự đếm " + tu[f] + " <button type='button' class='btn btn-link p-0' data-cn-tu='" + f + "' title='Lấy lại số tự đếm'>↺</button></small>" : " <small>tự đếm</small>") + (tr && tr[f] != null ? " <small>· hôm trước " + tr[f] + "</small>" : "") + "<input type='number' min='0' step='1' inputmode='numeric' data-cn-f='" + f + "' value='" + E(c[f]) + "'></label>"; }
            var khoi = c.khoi.map(function (k, i) {
                return "<div class='bnm-cn__khoi' data-k='" + i + "'><div class='bnm-cn__kdau'><input data-cnk='Ten' value='" + E(k.Ten) + "' placeholder='Khối (VD: KL VV còn lại)' aria-label='Tên khối'>" +
                    "<input type='number' min='0' step='any' data-cnk='Tong' value='" + E(k.Tong == null ? "" : k.Tong) + "' placeholder='Tổng' aria-label='Tổng khối lượng'><input data-cnk='DonVi' value='" + E(k.DonVi) + "' placeholder='ĐVT' aria-label='Đơn vị tính'>" +
                    "<button type='button' class='bnm-cn__x' data-cn-xoak title='Bỏ khối' aria-label='Bỏ khối'>&times;</button></div>" +
                    k.cd.map(function (x, j) {
                        var t = cnTong(k, x), lt = tr ? tr.lk[cnKhoa(k.Ten, x.Ten)] : null, tang = lt != null && x.LuyKe != null ? x.LuyKe - lt : null;
                        return "<div class='bnm-cn__cd' data-c='" + j + "'><input data-cnc='Ten' value='" + E(x.Ten) + "' placeholder='Công đoạn' aria-label='Công đoạn'>" +
                            "<input type='number' min='0' step='any' data-cnc='LuyKe' value='" + E(x.LuyKe == null ? "" : x.LuyKe) + "' placeholder='Đã làm' aria-label='Đã làm (luỹ kế)'>" +
                            "<input type='number' min='0' step='any' data-cnc='Tong' value='" + E(x.Tong == null ? "" : x.Tong) + "' placeholder='" + E(k.Tong == null ? "Tổng" : soVN(k.Tong, 3)) + "' aria-label='Tổng (để trống = tổng khối)'>" +
                            "<span class='pt'>" + cnPt(x.LuyKe, t) + (tang ? "<small>" + (tang > 0 ? "+" : "") + soVN(tang, 3) + " hôm nay</small>" : "") + "</span>" +
                            "<button type='button' class='bnm-cn__x' data-cn-xoac title='Bỏ công đoạn' aria-label='Bỏ công đoạn'>&times;</button></div>";
                    }).join("") +
                    "<div class='bnm-cn__nut'><button type='button' class='btn btn-light border btn-sm' data-cn-themc><i class='fas fa-plus mr-1' aria-hidden='true'></i>Công đoạn</button></div></div>";
            }).join("");
            $h.find("[data-bn='cn']").html("<h3><i class='fas fa-clipboard-list' aria-hidden='true'></i>Tóm tắt cuối ngày<small>" + (tu.SoDiemDanh ? tu.SoDiemDanh + " người điểm danh" : tu.SoChamCong ? tu.SoChamCong + " người chấm công" : "chưa có điểm danh") + (tr ? " · chép khối lượng từ báo cáo " + ngayVN(tr.Ngay) : "") + "</small></h3>" +
                "<div class='bnm-cn__luoi'><div><div class='bnm-cn__buoi'><label>Tên gọi trong báo cáo<input data-cn-f='Ten' value='" + E(c.Ten) + "' maxlength='60' placeholder='VD: ĐH ĐN'></label>" + oSo("S", "Sáng") + oSo("C", "Chiều") + oSo("T", "Tối") + "</div>" +
                (khoi || "<p class='bnm-cn__so'>Chưa có khối lượng theo công đoạn — thêm khối (VD «KL VV còn lại 143 hộp») rồi các công đoạn; ngày sau tự chép, chỉ sửa số đã làm.</p>") +
                "<div class='bnm-cn__nut'><button type='button' class='btn btn-light border' data-cn-themk><i class='fas fa-layer-group mr-1' aria-hidden='true'></i>Thêm khối</button></div>" +
                "<p class='bnm-cn__so'>«Đã làm» là luỹ kế đến hết hôm nay; khó khăn / kiến nghị lấy từ mục 2 – 3 bên dưới.</p></div>" +
                "<div><label style='display:block;margin:0'><span style='display:block;font-size:12.5px;font-weight:600;margin-bottom:3px'>Văn bản báo cáo <small style='font-weight:400;color:var(--text-muted,#6b7280)'>— sửa trực tiếp trước khi gửi / sao chép</small></span>" +
                "<textarea class='bnm-cn__vb' data-cn='vb' spellcheck='false' aria-label='Văn bản báo cáo cuối ngày, sửa được'></textarea></label>" +
                "<div class='bnm-cn__suatay' data-cn='suatay' hidden><span><i class='fas fa-pen mr-1' aria-hidden='true'></i>Đã sửa tay — đổi số liệu bên trái không tự cập nhật văn bản.</span>" +
                "<button type='button' class='btn btn-light border' data-cn-taolai><i class='fas fa-redo mr-1' aria-hidden='true'></i>Tạo lại từ số liệu</button></div><div class='bnm-cn__nut'><button type='button' class='btn btn-light border' data-cn-chep><i class='far fa-copy mr-1' aria-hidden='true'></i>Sao chép</button>" +
                "<button type='button' class='btn btn-primary' data-bn-nut='gui'><i class='fas fa-paper-plane mr-1' aria-hidden='true'></i>Gửi báo cáo</button></div></div></div>");
            veVb();
        }
        function cnItems() {
            var a = [];
            (st.cn ? st.cn.khoi : []).forEach(function (k) {
                k.cd.forEach(function (x) {
                    if (!x.Ten) return; var t = cnTong(k, x), lk = x.LuyKe == null ? null : x.LuyKe;
                    a.push({ Id: cnKhoa(k.Ten, x.Ten), CongDoan: 1, Khoi: k.Ten, KhoiTong: k.Tong, TongRieng: x.Tong, Ten: k.Ten + " · " + x.Ten, DonVi: k.DonVi, KH: t, KhoiLuongKH: t,
                             LuyKe: lk, Ky: lk == null ? null : Math.round((lk - (x.LK0 || 0)) * 1000) / 1000, Chon: true, Them: false, Nguon: "TAY" });
                });
            });
            // Ten của phần tử = «Khối · Công đoạn» (tab Báo cáo Xem dự án), đọc lại tách bằng Khoi
            a.forEach(function (x) { x.TenCD = x.Ten.slice(x.Khoi.length + 3); });
            return a;
        }
        // NoiDung lưu = phần tóm tắt hạng mục (dòng «• …») + ghi chú; khi nạp lại chỉ lấy phần ghi chú
        function ghiChuTu(s) { return String(s || "").split("\n").filter(function (l) { return !/^• /.test(l); }).join("\n").replace(/^\s+/, ""); }

        function hsLop(h) { return h == null ? "" : h >= 1 ? "hs-tot" : h >= 0.8 ? "hs-vua" : "hs-xau"; }
        function tinh() {
            var c = st.hm.filter(function (x) { return x.Chon; });
            function tb(a) { a = a.filter(function (v) { return v != null && isFinite(v); }); return a.length ? a.reduce(function (s, v) { return s + v; }, 0) / a.length : null; }
            return {
                kh: tb(c.map(function (x) { return x.KH > 0 && x.ChiTieuLuyKe != null ? Math.min(1, x.ChiTieuLuyKe / x.KH) : null; })),
                tt: tb(c.map(function (x) { return x.KH > 0 ? Math.min(1, (x.LuyKe0 + (x.Ky || 0)) / x.KH) : null; })),
                hs: tb(c.map(function (x) { return x.KeHoach > 0 && x.Ky != null ? x.Ky / x.KeHoach : null; }))
            };
        }
        function veKpi() {
            var k = st.kq || {}, t = tinh(), h = "";
            function o(ic, nhan, gt, lop) { return "<div class='" + (lop || "") + "'><i class='" + ic + "' aria-hidden='true'></i><span><small>" + nhan + "</small><b>" + gt + "</b></span></div>"; }
            if (st.coKH && st.hm.length) h += o("fas fa-bullseye", "Tiến độ kế hoạch", pt(t.kh)) + o("fas fa-chart-bar", "Tiến độ thực tế", pt(t.tt), t.tt != null && t.kh != null && t.tt + 0.0005 < t.kh ? "xau" : "");
            h += o("fas fa-users", "Nhân sự", soVN(k.NhanSuLam, 0) + "/" + soVN(k.NhanSuTong, 0)) + o("far fa-clock", "Giờ công", soVN(k.GioCong, 1) + "h");
            if (st.coKH && st.hm.length) h += o("fas fa-tachometer-alt", "Hiệu suất", pt(t.hs), t.hs == null ? "" : t.hs >= 1 ? "tot" : t.hs < 0.8 ? "xau" : "");
            $h.find("[data-bn='kpi']").html("<div class='bnm-kpi' style='grid-template-columns:repeat(" + (st.coKH && st.hm.length ? 5 : 2) + ",minmax(0,1fr))'>" + h + "</div>");
        }
        function veBang() {
            var k = st.kq || {}, $b = $h.find("[data-bn='bang']"), ky = LOAI[st.loai][1];
            veKpi();
            if (!st.coKH) { $b.html("<div class='bnm-can'><i class='fas fa-info-circle' aria-hidden='true'></i> Dự án chưa có Kế hoạch chi phí — báo cáo kết quả ở ô dưới.</div>"); return; }
            var can = "Căn cứ: Kế hoạch chi phí" + (k.PhienBanKH ? " phiên bản " + k.PhienBanKH : "") +
                (k.TrangThaiKH === 2 ? " · đã duyệt" + (k.NgayDuyetKH ? " " + ngayVN(k.NgayDuyetKH) : "") + (k.NguoiDuyetKH ? " (" + E(k.NguoiDuyetKH) + ")" : "") : " · CHƯA DUYỆT — số kế hoạch có thể còn thay đổi") +
                " · kỳ " + ngayVN(k.TuNgay) + (st.loai === "NGAY" ? "" : " – " + ngayVN(k.DenNgay));
            var dong = st.hm.map(function (x, i) {
                var lk = x.LuyKe0 + (x.Ky || 0), hs = x.KeHoach > 0 && x.Ky != null ? x.Ky / x.KeHoach : null;
                return "<tr data-i='" + i + "'" + (x.Chon ? "" : " class='tat'") + "><td><input type='checkbox' data-bn-chon" + (x.Chon ? " checked" : "") + " aria-label='Đưa vào báo cáo'></td><td>" + E(x.Ten) + "</td><td>" + E(x.DonVi) + "</td>" +
                    "<td>" + soVN(x.KeHoach) + "</td><td><input type='text' inputmode='decimal' data-bn-ky value='" + (x.Ky == null ? "" : soVN(x.Ky, 3)) + "' title='Tự tính từ chấm công / báo cáo khối lượng: " + soVN(x.TuDong, 3) + "'></td>" +
                    "<td>" + soVN(lk) + (x.KH ? " <small class='text-muted'>/ " + soVN(x.KH, 0) + "</small>" : "") + "</td><td class='" + hsLop(hs) + "'>" + pt(hs) + "</td></tr>";
            }).concat(st.them.map(function (x, i) {
                var hs = x.KeHoach > 0 && x.Ky != null ? x.Ky / x.KeHoach : null;
                return "<tr data-t='" + i + "'><td><button type='button' class='btn btn-link p-0' data-bn-xoa title='Bỏ hạng mục' aria-label='Bỏ hạng mục'><i class='far fa-trash-alt'></i></button></td>" +
                    "<td><input type='text' class='ten' data-bn-tf='Ten' value='" + E(x.Ten) + "' placeholder='Tên hạng mục'></td><td><input type='text' class='ten' data-bn-tf='DonVi' value='" + E(x.DonVi) + "' placeholder='ĐVT' style='min-width:60px'></td>" +
                    "<td><input type='text' inputmode='decimal' data-bn-tf='KeHoach' value='" + (x.KeHoach == null ? "" : soVN(x.KeHoach, 3)) + "'></td><td><input type='text' inputmode='decimal' data-bn-tf='Ky' value='" + (x.Ky == null ? "" : soVN(x.Ky, 3)) + "'></td><td>—</td><td class='" + hsLop(hs) + "'>" + pt(hs) + "</td></tr>";
            }));
            $b.html("<div class='bnm-can" + (k.TrangThaiKH === 2 ? "" : " canh") + "'>" + can + "</div>" +
                (dong.length ? "<div class='bnm-cuon'><table class='bnm-bang'><thead><tr><th></th><th>Hạng mục</th><th>ĐVT</th><th>Kế hoạch " + ky + "</th><th>Thực hiện " + ky + " <i style='color:var(--color-danger,#dc2626);font-style:normal'>*</i></th><th>Luỹ kế đạt</th><th>Hiệu suất</th></tr></thead><tbody>" + dong.join("") + "</tbody></table></div>"
                    : "<div class='bnm-trong'>Kế hoạch chi phí chưa có hạng mục công việc tính khối lượng.</div>") +
                "<button type='button' class='btn btn-light border bnm-them' data-bn-them><i class='fas fa-plus' aria-hidden='true'></i> Thêm hạng mục</button>");
        }
        function veGan(l) {
            $h.find("[data-bn='gan']").html(l.length ? "<h3 style='margin-top:14px'>Đã gửi gần đây</h3><ul class='list-unstyled m-0'>" + l.slice(0, 6).map(function (b) {
                return "<li><a href='#' data-bn-mo='" + E(b.Id) + "' data-l='" + E(b.Loai) + "' data-n='" + E(iso(b.TuNgay)) + "'>" + (LOAI[b.Loai] ? LOAI[b.Loai][0] : b.Loai) + " " + ngayVN(b.TuNgay) + "</a> · " + E(b.NguoiBaoCao || b.NguoiTao) + (b.CanChiDao ? " · <span style='color:var(--color-danger,#dc2626)'>cần chỉ đạo</span>" : "") + "</li>";
            }).join("") + "</ul>" : "");
        }

        function gom(tt) {
            var f = function (n) { return $.trim($h.find("[data-bn-f='" + n + "']").val() || ""); }, k = st.kq || {}, ky = LOAI[st.loai][1];
            var kl = st.hm.map(function (x) { return { Id: x.Id, Ten: x.Ten, DonVi: x.DonVi, KhoiLuongKH: x.KH, KeHoach: x.KeHoach, Ky: x.Ky, TuDong: x.TuDong, LuyKe: x.LuyKe0 + (x.Ky || 0), Chon: x.Chon, Nguon: x.Ky === x.TuDong ? "TUDONG" : "TAY" }; })
                .concat(st.them.filter(function (x) { return x.Ten; }).map(function (x, i) { return { Id: x.Id || ("THEM:" + i), Ten: x.Ten, DonVi: x.DonVi, KeHoach: x.KeHoach, Ky: x.Ky, Chon: true, Them: true, Nguon: "TAY" }; }));
            var tom = kl.filter(function (x) { return x.Chon && x.Ky != null; }).map(function (x) { return "• " + x.Ten + ": " + soVN(x.Ky, 3) + " " + (x.DonVi || "") + (x.KeHoach > 0 ? " / kế hoạch " + ky + " " + soVN(x.KeHoach, 3) + " (" + pt(x.Ky / x.KeHoach) + ")" : ""); });
            var t = tinh();
            if (st.loai === "NGAY" && st.cn) {   // 13/12: tóm tắt cuối ngày — ít thao tác: nội dung / kế hoạch tiếp tự điền khi để trống
                var cd = cnItems(); kl = kl.concat(cd);
                // 13/12 chủ dự án «Gửi báo cáo đồng bộ với báo cáo dự án»: nội dung báo cáo dự án luôn mang phần tóm tắt (người theo buổi + khối · công đoạn)
                // — dòng «• …» đứng trước các hạng mục kế hoạch; khó khăn / kiến nghị đã có ô riêng nên không lặp; nạp lại thì ghiChuTu bỏ các dòng này
                var cnL = cnVb().split("\n").slice(1).filter(function (z) { return !/^(Khó khăn|Kiến nghị): /.test(z); });
                if (cd.length || st.cn.S || st.cn.C || st.cn.T) tom = cnL.map(function (z) { return "• " + z.replace(/^- /, "   "); }).concat(tom);
                var conLai = cd.filter(function (z) { return z.KH > 0 && (z.LuyKe || 0) < z.KH; }).map(function (z) { return z.Ten; });
                var khTu = f("KeHoachTiep") || (conLai.length ? "Tiếp tục: " + conLai.join("; ") : (cd.length ? "Hoàn thiện, kiểm tra các công đoạn đã xong" : ""));
                if (!f("KeHoachTiep") && khTu) $h.find("[data-bn-f='KeHoachTiep']").val(khTu);
            }
            return { DuAnId: st.da, Loai: st.loai, Ngay: st.ngay, Id: k.Id || null, TrangThai: tt,
                NoiDung: tom.concat(f("NoiDung") ? [f("NoiDung")] : []).join("\n"), KhoKhan: f("KhoKhan"), DeXuat: f("DeXuat"), KeHoachTiep: f("KeHoachTiep"),
                ThoiHanMongMuon: f("ThoiHanMongMuon") || null, CanChiDao: $h.find("[data-bn-f='CanChiDao']").prop("checked"),
                TienDo: t.tt == null ? null : Math.round(t.tt * 1000) / 10, DanhGia: t.tt == null || t.kh == null ? "DUNG" : t.tt + 0.0005 >= t.kh ? "DUNG" : t.tt >= t.kh * 0.9 ? "CHAM" : "RUIRO",
                KeHoachId: k.KeHoachId || null, KhoiLuong: kl };
        }
        function kiemTra(x, gui) {
            var loi = [], canh = [];
            if (!x.DuAnId) loi.push("Chọn dự án.");
            if (!x.NoiDung) loi.push(st.coKH ? "Nhập «Thực hiện» ít nhất một hạng mục hoặc ghi chú kết quả." : "Nhập «Kết quả thực hiện».");
            if (!x.KeHoachTiep) (gui ? loi : canh).push("Chưa nhập «Kế hoạch tiếp theo».");
            if (x.CanChiDao && !x.DeXuat) loi.push("Đã chọn «Cần Ban Giám đốc chỉ đạo» — nhập «Đề xuất, kiến nghị».");
            if (x.ThoiHanMongMuon && st.kq && x.ThoiHanMongMuon < iso(st.kq.TuNgay)) loi.push("Thời hạn mong muốn trước kỳ báo cáo.");
            st.hm.forEach(function (h) {
                if (!h.Chon) return;
                if (h.Ky == null) canh.push("«" + h.Ten + "» chưa nhập thực hiện.");
                else if (h.Ky < 0) loi.push("«" + h.Ten + "»: thực hiện không được âm.");
                else if (h.KH > 0 && h.LuyKe0 + h.Ky > h.KH * 1.0005) canh.push("«" + h.Ten + "»: luỹ kế " + soVN(h.LuyKe0 + h.Ky) + " vượt kế hoạch tổng " + soVN(h.KH) + ".");
                if (h.Ky != null && h.Ky !== h.TuDong) canh.push("«" + h.Ten + "»: nhập " + soVN(h.Ky, 3) + ", số chấm công / báo cáo khối lượng là " + soVN(h.TuDong, 3) + ".");
                if (h.KeHoach > 0 && h.Ky != null && h.Ky / h.KeHoach < 0.8 && !x.KhoKhan) canh.push("«" + h.Ten + "» đạt " + pt(h.Ky / h.KeHoach) + " — nên ghi «Khó khăn, vướng mắc».");
            });
            return { loi: loi, canh: canh };
        }
        function hienKt(kt) {
            var $k = $h.find("[data-bn='ktra']");
            if (!kt.loi.length && !kt.canh.length) { $k.html("<div class='bnm-ktra ok'><i class='fas fa-check-circle' aria-hidden='true'></i> Dữ liệu hợp lệ, có thể gửi báo cáo.</div>"); return; }
            $k.html("<div class='bnm-ktra'>" + (kt.loi.length ? "<b>Cần sửa:</b><ul>" + kt.loi.map(function (s) { return "<li>" + E(s) + "</li>"; }).join("") + "</ul>" : "") +
                (kt.canh.length ? "<b>Lưu ý:</b><ul>" + kt.canh.map(function (s) { return "<li>" + E(s) + "</li>"; }).join("") + "</ul>" : "") + "</div>");
            $k[0].scrollIntoView({ block: "nearest", behavior: "smooth" });
        }
        function luu(tt) {
            var x = gom(tt), kt = kiemTra(x, tt === 1);
            if (kt.loi.length) { hienKt(kt); return; }
            var $n = $h.find("[data-bn-nut]").prop("disabled", true);
            goi("bcn-bc-luu", x).done(function (r) {
                bao(true, tt === 1 ? "Đã gửi báo cáo dự án." + (x.CanChiDao ? " Đã chuyển Ban Giám đốc chỉ đạo." : "") : "Đã lưu nháp.");
                var cnLuu = st.loai === "NGAY" && st.cn ? cnObj() : null, tom = null;
                if (cnLuu) { tom = { S: +cnLuu.S || 0, C: +cnLuu.C || 0, T: +cnLuu.T || 0, Ten: cnLuu.Ten, Tu: { S: st.cn.tu.S, C: st.cn.tu.C, T: st.cn.tu.T }, Text: cnVb(), Sua: st.cn.sua != null ? 1 : 0 }; st.cnGiu = tom; }
                nhan(r); $h.find("[data-bn='ktra']").empty();
                if (tom && st.kq && st.kq.Id) {
                    goi("bcn-cn-ghi", { Id: st.kq.Id, TomTat: tom, Gui: tt === 1 }).done(function (g) {
                        var n = +((((g.Data || [])[0] || [])[0] || {}).SoChuong) || 0;
                        if (tt === 1 && n) bao(true, "Đã báo " + n + " người liên quan dự án (chuông + Telegram).");
                        if (st.kq) st.kq.TomTatNgay = JSON.stringify(tom);
                    }).fail(function (m) { bao(false, "Chưa ghi được tóm tắt cuối ngày: " + m); });
                }
                if (tt === 1) { var d = st.dsDa.filter(function (o) { return String(o.Id).toLowerCase() === st.da; })[0]; if (d) { d.DaBaoCaoTuan = 1; $h.find("[data-bn='da'] option:selected").text("✓ " + (d.MaDuAn ? d.MaDuAn + " · " : "") + (d.TenDuAn || "")); } }
            }).fail(function (m) { bao(false, m); }).always(function () { $n.prop("disabled", false); });
        }
        function xemTruoc() {
            var x = gom(0), k = st.kq || {}, d = st.dsDa.filter(function (o) { return String(o.Id).toLowerCase() === st.da; })[0] || {}, t = tinh();
            var ky = LOAI[st.loai][0].toLowerCase() + " " + ngayVN(k.TuNgay) + (st.loai === "NGAY" ? "" : " – " + ngayVN(k.DenNgay));
            var bang = x.KhoiLuong.filter(function (h) { return h.Chon; });
            $("body").append("<div class='bnm-xt-nen' data-bn-xt><div class='bnm-xt' role='dialog' aria-modal='true' aria-label='Xem trước báo cáo'><header><h3>Xem trước — Báo cáo " + E(ky) + "</h3><button type='button' class='close' data-bn-xtd aria-label='Đóng'>&times;</button></header><div class='nd'>" +
                "<p><b>" + E((d.MaDuAn ? d.MaDuAn + " · " : "") + (d.TenDuAn || "")) + "</b></p>" +
                "<h4>1. Kết quả thực hiện</h4>" + (st.coKH ? "<p>Tiến độ kế hoạch " + pt(t.kh) + " · thực tế " + pt(t.tt) + " · hiệu suất " + pt(t.hs) + " · nhân sự " + soVN(k.NhanSuLam, 0) + "/" + soVN(k.NhanSuTong, 0) + " · giờ công " + soVN(k.GioCong, 1) + "h</p>" : "<p>Nhân sự " + soVN(k.NhanSuLam, 0) + "/" + soVN(k.NhanSuTong, 0) + " · giờ công " + soVN(k.GioCong, 1) + "h</p>") +
                (bang.length ? "<div class='bnm-cuon'><table class='bnm-bang'><thead><tr><th></th><th>Hạng mục</th><th>ĐVT</th><th>Kế hoạch</th><th>Thực hiện</th><th>Luỹ kế</th><th>Hiệu suất</th></tr></thead><tbody>" + bang.map(function (h, i) { var hs = h.KeHoach > 0 && h.Ky != null ? h.Ky / h.KeHoach : null; return "<tr><td>" + (i + 1) + "</td><td>" + E(h.Ten) + "</td><td>" + E(h.DonVi || "") + "</td><td>" + soVN(h.KeHoach) + "</td><td>" + soVN(h.Ky) + "</td><td>" + (h.Them ? "—" : soVN(h.LuyKe)) + "</td><td class='" + hsLop(hs) + "'>" + pt(hs) + "</td></tr>"; }).join("") + "</tbody></table></div>" : "") +
                (ghiChuTu(x.NoiDung) ? "<p>" + E(ghiChuTu(x.NoiDung)) + "</p>" : "") +
                "<h4>2. Khó khăn, vướng mắc</h4><p>" + E(x.KhoKhan || "—") + "</p><h4>3. Đề xuất, kiến nghị</h4><p>" + E(x.DeXuat || "—") + "</p>" +
                "<h4>4. Kế hoạch tiếp theo</h4><p>" + E(x.KeHoachTiep || "—") + (x.ThoiHanMongMuon ? "\nThời hạn mong muốn: " + ngayVN(x.ThoiHanMongMuon) : "") + "</p>" +
                (x.CanChiDao ? "<p style='color:var(--color-danger,#dc2626);font-weight:600;margin-top:10px'>Cần Ban Giám đốc chỉ đạo</p>" : "") + "</div></div></div>");
        }

        $h.on("change", "[data-bn='da']", function () { st.da = this.value; nap(); })
            .on("click", "[data-bn-loai]", function () { st.loai = this.getAttribute("data-bn-loai"); veLoai(); nap(); })
            .on("change", "[data-bn='ngay']", function () { if (this.value && this.value !== st.ngay) { st.ngay = this.value; nap(); } })
            .on("change", "[data-bn-chon]", function () { var x = st.hm[+$(this).closest("tr").attr("data-i")]; x.Chon = this.checked; $(this).closest("tr").toggleClass("tat", !x.Chon); veKpi(); })
            .on("change", "[data-bn-ky]", function () { var x = st.hm[+$(this).closest("tr").attr("data-i")]; x.Ky = this.value === "" ? null : so(this.value); veBang(); })
            .on("change", "[data-bn-tf]", function () { var x = st.them[+$(this).closest("tr").attr("data-t")], f = this.getAttribute("data-bn-tf"); x[f] = f === "Ten" || f === "DonVi" ? $.trim(this.value) : (this.value === "" ? null : so(this.value)); if (f === "Ky" || f === "KeHoach") veBang(); })
            .on("click", "[data-bn-them]", function () { st.them.push({ Ten: "", DonVi: "", KeHoach: null, Ky: null, Chon: true, Them: true }); veBang(); $h.find("tr[data-t]").last().find("[data-bn-tf='Ten']").trigger("focus"); })
            .on("click", "[data-bn-xoa]", function () { st.them.splice(+$(this).closest("tr").attr("data-t"), 1); veBang(); })
            .on("click", "[data-bn-muc]", function () { var m = this.getAttribute("data-bn-muc"); $h.find("[data-bn-muc]").removeClass("on"); $(this).addClass("on"); var el = document.getElementById("bnm-" + m); if (el) el.scrollIntoView({ behavior: "smooth", block: "start" }); })
            .on("click", "[data-bn-mo]", function (e) { e.preventDefault(); var l = this.getAttribute("data-l"); if (LOAI[l]) { st.loai = l; veLoai(); } st.ngay = this.getAttribute("data-n") || st.ngay; $h.find("[data-bn='ngay']").val(st.ngay).trigger("change"); nap(this.getAttribute("data-bn-mo")); })
            .on("input", "[data-cn-f]", function () { var f = this.getAttribute("data-cn-f"); st.cn[f] = f === "Ten" ? this.value : (this.value === "" ? null : Math.max(0, +this.value || 0)); veVb(); })
            .on("change", "[data-cn-f]", function () { if (this.getAttribute("data-cn-f") !== "Ten") veCn(); })
            .on("click", "[data-cn-tu]", function () { var f = this.getAttribute("data-cn-tu"); st.cn[f] = st.cn.tu[f]; veCn(); })
            .on("input", "[data-cnk]", function () { var k = st.cn.khoi[+$(this).closest("[data-k]").attr("data-k")], f = this.getAttribute("data-cnk"); k[f] = f === "Tong" ? (this.value === "" ? null : +this.value) : this.value; veVb(); })
            .on("input", "[data-cnc]", function () { var k = st.cn.khoi[+$(this).closest("[data-k]").attr("data-k")], x = k.cd[+$(this).closest("[data-c]").attr("data-c")], f = this.getAttribute("data-cnc"); x[f] = f === "Ten" ? this.value : (this.value === "" ? null : +this.value); veVb(); })
            .on("change", "[data-cnk='Tong'],[data-cnc='LuyKe'],[data-cnc='Tong']", function () { var y = $(this).closest("[data-k]").attr("data-k"), z = $(this).closest("[data-c]").attr("data-c"), f = this.getAttribute("data-cnk") || this.getAttribute("data-cnc"); veCn(); $h.find("[data-k='" + y + "']" + (z != null ? " [data-c='" + z + "']" : "") + " [data-cn" + (z != null ? "c" : "k") + "='" + f + "']").first().trigger("focus"); })
            .on("click", "[data-cn-themk]", function () { st.cn.khoi.push({ Ten: "", Tong: null, DonVi: "hộp", cd: [{ Ten: "", LuyKe: null, Tong: null, LK0: 0 }] }); veCn(); $h.find(".bnm-cn__khoi").last().find("[data-cnk='Ten']").trigger("focus"); })
            .on("click", "[data-cn-themc]", function () { var i = +$(this).closest("[data-k]").attr("data-k"); st.cn.khoi[i].cd.push({ Ten: "", LuyKe: null, Tong: null, LK0: 0 }); veCn(); $h.find("[data-k='" + i + "'] .bnm-cn__cd").last().find("[data-cnc='Ten']").trigger("focus"); })
            .on("click", "[data-cn-xoak]", function () { st.cn.khoi.splice(+$(this).closest("[data-k]").attr("data-k"), 1); veCn(); })
            .on("click", "[data-cn-xoac]", function () { var k = st.cn.khoi[+$(this).closest("[data-k]").attr("data-k")]; k.cd.splice(+$(this).closest("[data-c]").attr("data-c"), 1); veCn(); })
            .on("click", "[data-cn-chep]", function () { cnChep(cnVb()); })
            .on("input", "[data-cn='vb']", function () { if (!st.cn) return; st.cn.sua = this.value === cnVanBan(cnObj()) ? null : this.value; $h.find("[data-cn='suatay']").prop("hidden", st.cn.sua == null); })
            .on("click", "[data-cn-taolai]", function () { if (!st.cn) return; st.cn.sua = null; veVb(); $h.find("[data-cn='vb']").trigger("focus"); })
            .on("input", "[data-bn-f='KhoKhan'],[data-bn-f='DeXuat']", veVb)
            .on("click", "[data-bn-nut='nhap']", function () { luu(0); })
            .on("click", "[data-bn-nut='gui']", function () { luu(1); })
            .on("click", "[data-bn-nut='ktra']", function () { hienKt(kiemTra(gom(1), true)); })
            .on("click", "[data-bn-nut='xem']", xemTruoc);
    }
    $(document).on("click", "[data-bn-xtd]", function () { $("[data-bn-xt]").remove(); })
        .on("click", "[data-bn-xt]", function (e) { if (e.target === this) $(this).remove(); })
        .on("keydown", function (e) { if (e.key === "Escape" && $("[data-bn-xt]").length) { e.stopImmediatePropagation(); $("[data-bn-xt]").remove(); } });
    w.SBBaoCaoNhanh = { ve: ve, tip: tip, vanBan: cnVanBan };
})(window, window.jQuery);
