/* =====================================================================================================
   PHÂN BỔ NHANH người lao động ↔ công việc được trả công (05/12/2026 — quy trình chi phí mục II)
   «Cấu hình nhân sự Dự Án»: cột trái = người lao động đã duyệt tham gia dự án, hàng trên = công việc (giá trị sản lượng quy đổi tiền công).
   - Đơn giá ở Danh mục công việc CHỈ là định mức tham khảo: quản lý đặt đơn giá dự án theo cột và «⟳ Áp đơn giá» cho người đang làm
     từ ngày áp dụng (theo diễn biến thị trường từng thời điểm; ngày trước giữ đơn giá cũ).
   - Bấm ô = giao / bỏ giao việc; mức công lấy theo «mức chung» của cột (hay dùng nhất trong dự án → mức danh mục), sửa được từng ô.
   - Cả cột: giao cho các dòng đang chọn (không chọn = mọi dòng đang hiện). Chép phân bổ của một người sang các dòng đang chọn.
   - Ô thay đổi tô vàng, mức khác mức chung chữ đỏ (chỉ đánh dấu, không chặn). Lưu MỘT lần; đổi mức → dòng mới «áp dụng từ ngày …»
     (ngày trước giữ số cũ). Lịch sử theo lần lưu + Phục hồi theo lần.
   API: POST /NhanSuDuAn/PhanBoApi/{duan|ds|ls|luu|phuchoi} → sp_DUAN_PHANBO_CONGVIEC (quyền màn Cấu hình nhân sự).
   Dùng:  SBPhanBo.gan(host, { duAnId })  — vẽ trong tab «Phân bổ nhanh» (Cấu hình nhân sự Dự Án)
          SBPhanBo.mo({ duAnId })          — cửa sổ (✕ / Esc / bấm nền); link sâu /NhanSuDuAn/Index#phan-bo=<DuAnId>
   ===================================================================================================== */
(function () {
    "use strict";
    var API = "/NhanSuDuAn/PhanBoApi/";
    var KHOI = { THOIVU: "Thời vụ", CTV: "CTV", CHINHTHUC: "Chính thức" };

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function chuan(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); }
    function so(v) { if (v == null || v === "") return ""; var n = Number(v); if (!isFinite(n)) return ""; return n.toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function docSo(s) { s = String(s == null ? "" : s).trim(); if (!s) return null; s = s.replace(/\s/g, "").replace(/\./g, "").replace(",", "."); var n = Number(s); return isFinite(n) ? n : NaN; }
    function homNay() { var d = new Date(); return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0"); }
    function ngay(s) { return s ? s.slice(8, 10) + "/" + s.slice(5, 7) + "/" + s.slice(0, 4) : ""; }
    // 10/12/2026 — hỏi bằng hộp xác nhận chung (xoFunc.confirmDialogYesNo, theo theme) thay confirm() gốc trình duyệt.
    // Hộp Kendo mặc định nằm DƯỚI .pb-nen (z 10060) → nâng cửa sổ + lớp phủ lên trên; Esc của .pb-nen bỏ qua khi đang hỏi.
    var _dangHoi = 0;
    function hoi(msg, coFn, tieuDe) {
        var xo = window.xoFunc;
        if (!xo || typeof xo.confirmDialogYesNo !== "function" || !window.jQuery) { if (confirm(msg)) coFn(); return; }
        xo.confirmDialogYesNo(esc(msg).replace(/\n/g, "<br>"), tieuDe || "Xác nhận", coFn);
        var ws = document.querySelectorAll(".k-window"), win = ws[ws.length - 1]; if (!win) return;
        win.style.zIndex = 10072; win.classList.add("sbpb-hoi");
        var ov = document.querySelectorAll(".k-overlay"); if (ov.length) ov[ov.length - 1].style.zIndex = 10071;
        var kw = window.jQuery(win).children(".k-window-content").data("kendoWindow");
        if (kw) { _dangHoi++; kw.one("close", function () { _dangHoi = Math.max(0, _dangHoi - 1); }); kw.one("deactivate", function () { try { kw.destroy(); } catch (e) { } }); }
    }
    function bao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else if (loi && typeof showErrorNotify === "function") showErrorNotify(m); else if (!loi && typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); }
    function goi(lenh, d) {
        return fetch(API + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(d || {}), credentials: "same-origin" })
            .then(function (r) { if (r.status === 401 || r.status === 403) throw new Error("Phiên đăng nhập đã hết hoặc không có quyền màn Cấu hình nhân sự."); return r.json(); },
                  function () { throw new Error("Không kết nối được máy chủ."); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
    }

    /* ---------- CSS: biến theme, nút trắng chữ màu, ≥41px; bảng ghim cột trái + hàng tiêu đề ---------- */
    function css() {
        if (document.getElementById("sbPhanBoCss")) return;
        var s = document.createElement("style"); s.id = "sbPhanBoCss";
        s.textContent = [
            ".spb{--pb-c:var(--primary-color,#4f46e5);--pb-vien:color-mix(in srgb,var(--pb-c) 14%,#e5e7eb);--pb-mo:#6b7280;--pb-tot:#15803d;--pb-loi:#b91c1c;--pb-doi:#fef3c7;--pb-giao:color-mix(in srgb,var(--pb-c) 9%,#fff);font-size:14px;display:flex;flex-direction:column;gap:10px;min-height:0}",
            ".spb *{box-sizing:border-box}",
            /* 08/12/2026: cột trái DANH SÁCH DỰ ÁN (thay combobox) | cột phải bảng phân bổ */
            ".spb.spb-2cot{flex-direction:row;align-items:stretch;gap:12px}",
            ".spb-trai{flex:0 0 262px;max-width:40%;min-width:180px;display:flex;flex-direction:column;gap:8px;min-height:0}",
            ".spb-phai{flex:1 1 0;min-width:0;display:flex;flex-direction:column;gap:10px;min-height:0}",
            ".spb-trai-hd{display:flex;align-items:center;gap:7px;font-size:12px;font-weight:700;text-transform:uppercase;letter-spacing:.2px;color:var(--pb-mo);padding:2px 2px 0}",
            ".spb-trai-hd .spb-trai-dem{margin-left:auto;color:var(--pb-c);font-weight:700}",
            ".spb-trai-tim input{width:100%}",
            ".spb-duan-ds{flex:1 1 auto;overflow:auto;border:1px solid var(--pb-vien);border-radius:var(--sb-bo-khung,10px);padding:8px;background:var(--bg-card, #fff);min-height:413px;max-height:calc(100vh - 230px)}",
            ".spb-the-wrap{position:relative;margin:0 0 8px}",
            ".spb-the{display:block;width:100%;text-align:left;border:1px solid var(--pb-vien);border-radius:10px;background:var(--bg-card, #fff);padding:9px 48px 9px 11px;margin:0;cursor:pointer;font:inherit}",
            ".spb-the-qr{position:absolute;top:8px;right:8px;line-height:0}",
            ".spb-the:hover{border-color:var(--pb-c)}",
            ".spb-the.on{border-color:var(--pb-c);box-shadow:inset 0 0 0 1px var(--pb-c);background:var(--primary-color-soft,var(--pb-giao))}",
            ".spb-the .spb-the-ma{font-weight:700;color:var(--pb-c)}",
            ".spb-the .spb-the-ten{display:block;font-size:13px;color:var(--text-main, #374151);margin-top:2px;overflow:hidden;text-overflow:ellipsis}",
            ".spb-the .spb-the-phu{display:block;font-size:12px;color:var(--pb-mo);margin-top:3px}",
            ".spb .pb-hang{display:flex;flex-wrap:wrap;gap:8px;align-items:center;flex:0 0 auto}",   /* 10/12/2026 demo PROD: hàng chip overflow-x:auto trong cột flex dọc bị co chiều cao → chữ bị cắt; không cho co */
            ".spb .pb-o{min-height:41px;border:1px solid var(--pb-vien);border-radius:var(--sb-bo-o,8px);padding:6px 10px;background:var(--bg-card, #fff);color:inherit}",
            ".spb select.pb-o{flex:1 1 300px;min-width:0;max-width:100%}.spb .pb-tim{flex:1 1 200px;min-width:0}",
            ".spb label.pb-nhan{display:inline-flex;align-items:center;gap:6px;white-space:nowrap;margin:0;color:var(--pb-mo)}",
            ".spb .pb-nut{min-height:41px;padding:6px 14px;border:1px solid var(--pb-vien);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--pb-c);cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;min-width:max-content}",
            ".spb .pb-nut:hover{border-color:var(--pb-c)}.spb .pb-nut.chinh{background:var(--pb-c);color:#fff;border-color:var(--pb-c)}.spb .pb-nut.do{color:var(--pb-loi)}",
            ".spb .pb-nut[disabled]{opacity:.5;cursor:not-allowed}",
            ".spb .pb-chip{min-height:41px;padding:6px 12px;border:1px solid var(--pb-vien);border-radius:999px;background:var(--bg-card, #fff);cursor:pointer;display:inline-flex;align-items:center;gap:6px;white-space:nowrap}",
            ".spb .pb-chip.on{border-color:var(--pb-c);color:var(--pb-c);background:var(--primary-color-soft,var(--pb-giao))}.spb .pb-chip b{font-weight:700}",
            ".spb .pb-tom{color:var(--pb-mo);font-size:13px;line-height:1.5}.spb .pb-tom b{color:inherit}",
            ".spb .pb-khung{overflow:auto;border:1px solid var(--pb-vien);border-radius:var(--sb-bo-khung,10px);min-height:413px;max-height:calc(100vh - 230px);background:var(--bg-card, #fff);position:relative}",
            ".spb table{border-collapse:separate;border-spacing:0;min-width:100%}",   /* ít cột: các cột việc giãn lấp đủ bề ngang (cột tên giữ cố định) */
            ".spb th,.spb td{border-right:1px solid var(--border-color, #eef0f3);border-bottom:1px solid var(--border-color, #eef0f3);padding:0;vertical-align:middle;background:var(--bg-card, #fff);line-height:1.3}",   /* 06/12: theme đặt line-height 34px cho td → dòng cao 115px */
            ".spb thead th{position:sticky;top:0;z-index:2;background:var(--bg-body, #f8fafc);font-weight:600;text-align:center}",
            ".spb .pb-ng{position:sticky;left:0;z-index:1;width:260px;min-width:260px;max-width:260px;text-align:left;padding:6px 10px;background:var(--bg-card, #fff)}",
            ".spb thead .pb-ng{z-index:3;background:var(--bg-body, #f8fafc)}",
            ".spb .pb-ng .pb-ten{font-weight:600;display:flex;gap:8px;align-items:center}.spb .pb-ng .pb-ten span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}",
            ".spb .pb-ng .pb-phu{color:var(--pb-mo);font-size:12px;margin-left:28px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
            ".spb .pb-ng input[type=checkbox]{width:20px;height:20px;flex:0 0 20px}",
            ".spb tr.chon .pb-ng{background:var(--primary-color-soft,var(--pb-giao))}",
            ".spb .pb-cot{min-width:128px;padding:6px}.spb .pb-cot>*{max-width:220px;margin-left:auto;margin-right:auto}",
            ".spb .pb-cot .pb-dau1{display:flex;gap:4px;align-items:baseline;justify-content:center;white-space:nowrap;overflow:hidden}",
            ".spb .pb-cot .pb-ma{font-weight:700;color:var(--pb-c);flex:0 0 auto}.spb .pb-cot .pb-tg{font-size:12px;font-weight:500;line-height:1.3;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--text-main, #374151)}",
            ".spb .pb-cot input{width:100%;min-height:34px;margin-top:4px;text-align:right;border:1px solid var(--pb-vien);border-radius:6px;padding:2px 6px;font-weight:600}",
            ".spb .pb-cot .pb-cn{display:flex;gap:4px;margin-top:4px}.spb .pb-cot .pb-cn button{flex:1 1 0;min-height:32px;min-width:max-content;border:1px solid var(--pb-vien);border-radius:6px;background:var(--bg-card, #fff);color:var(--pb-c);cursor:pointer;font-size:13px;white-space:nowrap;padding:0 6px}.spb .pb-cot .pb-cn button:first-child{flex-grow:1.6}",
            ".spb .pb-cot .pb-cn button.bo{color:var(--pb-loi)}.spb .pb-cot .pb-cn button:hover{border-color:var(--pb-c)}",
            ".spb .pb-cot .pb-dem{font-size:11px;color:var(--pb-mo);margin-top:2px}",
            ".spb td.pb-x{min-width:132px;height:46px;cursor:pointer;text-align:center;position:relative}",
            ".spb td.pb-x:hover{outline:2px solid var(--pb-vien);outline-offset:-2px}",
            ".spb td.pb-x.giao{background:var(--pb-giao)}",
            ".spb td.pb-x.doi{background:var(--pb-doi)!important}",
            ".spb td.pb-x .pb-tick{display:inline-flex;width:22px;height:22px;border:2px solid var(--border-color, #cbd5e1);border-radius:6px;align-items:center;justify-content:center;vertical-align:middle;color:#fff;font-size:13px}",
            ".spb td.pb-x.giao .pb-tick{background:var(--pb-tot);border-color:var(--pb-tot)}",
            ".spb td.pb-x input{width:calc(100% - 34px);min-width:9ch;max-width:120px;min-height:32px;margin-left:4px;text-align:right;border:1px solid transparent;border-radius:6px;padding:2px 4px;background:transparent;font-weight:600;vertical-align:middle}",
            ".spb td.pb-x input:focus,.spb td.pb-x input:hover{border-color:var(--pb-vien);background:var(--bg-card, #fff)}",
            ".spb td.pb-x.lech input{color:var(--pb-loi)}",
            ".spb td.pb-x.bo .pb-tick{border-color:var(--pb-loi)}",
            ".spb td.pb-x .pb-nhieu{position:absolute;top:3px;right:4px;width:7px;height:7px;border-radius:50%;background:var(--pb-c)}",
            ".spb .pb-rong{padding:60px 10px;text-align:center;color:var(--pb-mo)}",
            /* 08/12: cảnh báo thiếu nơi làm việc (dưới tên dự án) — không chặn lưu, gán trực tiếp */
            ".spb .pb-nlvcb{display:flex;flex-wrap:wrap;gap:8px 10px;align-items:center;border:1px solid color-mix(in srgb, var(--color-warning, #d97706) 35%, transparent);background:var(--color-warning-bg, #fffbeb);color:var(--color-warning-text, #92400e);border-radius:var(--sb-bo-o,8px);padding:8px 12px;font-size:13px}",
            ".spb .pb-nlvcb i.c{color:var(--color-warning-text, #d97706)}.spb .pb-nlvcb b{color:var(--color-warning-text, #92400e)}.spb .pb-nlvcb .pb-nlvcb-t{flex:1 1 220px;min-width:0}",
            ".spb .pb-nlvcb .pb-nut{min-height:36px;padding:5px 12px;background:var(--bg-card, #fff);border-color:var(--warning-color, #f59e0b);color:var(--color-warning-text, #b45309)}.spb .pb-nlvcb .pb-nut:hover{border-color:var(--warning-color, #b45309)}",
            ".pb-gnlv{display:flex;flex-direction:column;gap:12px}.pb-gnlv .pb-gnlv-chon{display:flex;flex-wrap:wrap;gap:8px;align-items:flex-end}",
            ".pb-gnlv .pb-gnlv-chon label{display:flex;flex-direction:column;gap:4px;flex:1 1 300px;min-width:0;font-size:13px;color:var(--pb-mo)}",
            ".pb-gnlv .pb-gnlv-ds{border:1px solid var(--pb-vien);border-radius:10px;max-height:46vh;overflow:auto}",
            ".pb-gnlv .pb-gnlv-ds .pb-gnlv-h{display:flex;gap:8px;align-items:center;padding:7px 12px;border-bottom:1px solid var(--border-color, #f1f5f9);position:sticky;top:0;background:var(--bg-body, #f8fafc);font-size:12px;font-weight:700;color:var(--pb-mo)}",
            ".pb-gnlv .pb-gnlv-ds .pb-gnlv-r{display:flex;gap:8px;align-items:center;padding:7px 12px;border-bottom:1px solid var(--border-color, #f1f5f9)}.pb-gnlv .pb-gnlv-ds .pb-gnlv-r:last-child{border-bottom:0}",
            ".pb-gnlv .pb-gnlv-r input[type=checkbox]{width:20px;height:20px;flex:0 0 20px}.pb-gnlv .pb-gnlv-r .pb-gnlv-n{flex:1 1 auto;min-width:0}.pb-gnlv .pb-gnlv-r .pb-gnlv-m{color:var(--pb-mo);font-size:12px}",
            ".pb-gnlv .pb-gnlv-chan{display:flex;gap:8px;justify-content:flex-end;align-items:center}.pb-gnlv .pb-gnlv-chan .pb-tom{flex:1 1 auto;color:var(--pb-mo);font-size:13px}",
            ".spb .pb-chu{display:flex;flex-wrap:wrap;gap:4px 12px;font-size:12px;color:var(--pb-mo);flex:1 1 300px;align-items:center;flex-direction:row!important;justify-content:flex-start!important}.spb .pb-chu span{white-space:nowrap}.spb .pb-chu i{display:inline-block;width:14px;height:14px;border-radius:4px;vertical-align:-2px;margin-right:4px;border:1px solid var(--border-color, #e5e7eb)}",
            ".spb .pb-chan{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end;align-items:center}",
            ".spb .pb-chan .pb-trai{flex:1 1 300px;min-width:0;display:flex;flex-direction:column;gap:2px}.spb .pb-chan .pb-nhom{display:flex;gap:8px;flex-wrap:wrap;justify-content:flex-end}.spb .pb-trai .pb-chu{flex:0 0 auto}",
            ".pb-ls{display:flex;flex-direction:column;gap:8px}.pb-ls .pb-lan{border:1px solid var(--border-color, #e5e7eb);border-radius:10px;padding:10px 12px}",
            ".pb-ls .pb-lan.ph{opacity:.6}.pb-ls .pb-lan-dau{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.pb-ls .pb-lan-dau b{flex:1 1 auto}",
            ".pb-ls ul{margin:6px 0 0;padding-left:18px;font-size:13px;color:var(--text-main, #374151)}",
            /* cửa sổ */
            ".pb-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}",
            ".pb-hop{background:var(--background-color-1,#fff);border-radius:var(--sb-bo-khung,10px);width:min(1400px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}",
            ".pb-hop.nho{width:min(680px,100%)}",
            ".pb-dau{display:flex;align-items:center;gap:10px;padding:10px 14px;border-bottom:1px solid var(--border-color, #e5e7eb)}",
            ".pb-dau h5{margin:0;font-weight:700;flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}",
            ".pb-xx{width:41px;height:41px;border:0;background:transparent;font-size:22px;line-height:1;cursor:pointer;color:var(--text-muted, #6b7280);border-radius:8px}.pb-xx:hover{background:var(--bg-body, #f3f4f6)}",
            ".pb-than{padding:12px 14px;overflow:auto;flex:1 1 auto}",
            ".pb-hop .spb .pb-khung{max-height:calc(100vh - 290px)}",
            "@media (max-width:767.98px){",
            " .spb.spb-2cot{flex-direction:column}.spb-trai{flex:0 0 auto;max-width:none;width:auto}.spb-duan-ds{min-height:0;max-height:38vh}",
            " .pb-nen{padding:0}.pb-hop,.pb-hop.nho{width:100%;height:100%;max-height:none;border-radius:0}",
            " .spb select.pb-o,.spb .pb-tim{flex:1 1 100%}",
            " .spb .pb-hang .pb-nut,.spb .pb-chan .pb-nut{flex:1 1 calc(50% - 8px)}.spb .pb-chan .pb-tom{flex:1 1 100%}.spb .pb-chan .pb-nhom{flex:1 1 100%}",
            " .spb [data-k=chip]{flex-wrap:nowrap;overflow-x:auto;padding-bottom:2px}.spb [data-k=chip]>*{flex:0 0 auto}",
            " .spb .pb-cot,.spb td.pb-x{min-width:132px}",
            " .spb .pb-ng{width:150px;min-width:150px;max-width:150px;padding:6px}.spb .pb-ng .pb-phu{margin-left:0}",
            " .spb .pb-khung{max-height:calc(100vh - 200px)}.pb-hop .spb .pb-khung{max-height:calc(100vh - 250px)}",
            "}"
        ].join("\n");
        document.head.appendChild(s);
    }

    /* ---------- cửa sổ nổi (✕ / Esc / bấm nền) ---------- */
    function hop(tieuDe, nho) {
        css();
        var nen = document.createElement("div"); nen.className = "pb-nen";
        nen.innerHTML = "<div class='pb-hop" + (nho ? " nho" : "") + "' role='dialog' aria-modal='true'><div class='pb-dau'><h5></h5><button type='button' class='pb-xx' aria-label='Đóng' title='Đóng (Esc)'>×</button></div><div class='pb-than'></div></div>";
        nen.querySelector("h5").textContent = tieuDe;
        document.body.appendChild(nen);
        var o = { nen: nen, than: nen.querySelector(".pb-than"), truocDong: null };
        var esc1 = function (e) { if (e.key === "Escape" && !_dangHoi && nen.parentNode && nen === Array.prototype.slice.call(document.querySelectorAll(".pb-nen")).pop()) { e.stopPropagation(); o.dong(); } };
        o.dong = function (ep) { if (!ep && o.truocDong && o.truocDong() === false) return; document.removeEventListener("keydown", esc1, true); if (nen.parentNode) nen.remove(); };
        nen.querySelector(".pb-xx").onclick = function () { o.dong(); };
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) o.dong(); });
        document.addEventListener("keydown", esc1, true);
        return o;
    }

    /* ---------- bảng phân bổ ---------- */
    function gan(host, opt) {
        css(); opt = opt || {};
        var el = host && host.jquery ? host[0] : host;
        var duAnId = opt.duAnId || "", dsDuAn = [], d = null, goc = {}, sua = {}, chon = {}, tim = opt.tim || "", loc = "tat", cotDung = true, mucCot = {}, dangLuu = false, cheDo = "gia", cotMoi = {};   // cheDo: gia = sửa đơn giá · dm = sửa định mức từng người · tim = lọc sẵn (08/12: mở giao việc cho 1 người)
        var lh = {};   // 08/12: bản đồ thiếu/sai CCCD·SĐT theo NhanSuId (SBCcSua.lienHeDs) → chip «⚠ Thiếu» cạnh tên để bổ sung tại chỗ
        var nlv = null;   // 08/12: {SoThieu, DsThieu:[{NhanSuId,HoTen,MaNhanSu}], NoiLamViec:[{Id,Ten,Ma}]} — người lao động chưa gán nơi làm việc (ẩn khỏi Chấm công sản lượng / Bảng tiền công)
        el.innerHTML = "<div class='spb spb-2cot'>" +
            "<div class='spb-trai'>" +
              "<div class='spb-trai-hd'><i class='fas fa-folder-open'></i>Dự án<span class='spb-trai-dem' data-k='duandem'></span></div>" +
              "<div class='spb-trai-tim'><input type='search' class='pb-o' data-k='timduan' placeholder='Tìm mã / tên dự án…' aria-label='Tìm dự án'></div>" +
              "<div class='spb-duan-ds' data-k='duands'><div class='pb-rong' style='padding:24px 10px'>Đang tải dự án…</div></div>" +
            "</div>" +
            "<div class='spb-phai'>" +
            "<div class='pb-hang'>" +
            "<input type='search' class='pb-o pb-tim' data-k='tim' placeholder='Tìm người / mã NV / tổ / công việc' aria-label='Tìm'>" +
            "<label class='pb-nhan'>Áp dụng từ <input type='date' class='pb-o' data-k='ngay' value='" + homNay() + "'></label></div>" +
            "<div class='pb-hang' data-k='chip'></div>" +
            "<div class='pb-nlvcb' data-k='nlvcb' style='display:none'></div>" +
            "<div data-k='bang' class='pb-khung'><div class='pb-rong'>Chọn dự án để phân bổ.</div></div>" +
            "<div class='pb-chan'><div class='pb-trai'><div class='pb-chu' title='DM = đơn giá danh mục, chỉ để tham khảo. Chế độ «Định mức / người»: số đỏ = khác định mức danh mục.'><span><i style='background:var(--pb-giao)'></i>Được giao</span><span><i style='background:var(--pb-doi)'></i>Chưa lưu</span><span><b style='color:var(--pb-loi)'>Số đỏ</b> khác đơn giá cột</span><span><i style='background:var(--pb-c);border-radius:50%'></i>Nhiều mức theo ngày</span></div><span class='pb-tom' data-k='tom'></span></div><div class='pb-nhom'>" +
            "<button type='button' class='pb-nut' data-g='chep' title='Chép việc + mức công của một người sang các dòng đang chọn'><i class='fas fa-clone'></i>Chép phân bổ</button>" +
            "<button type='button' class='pb-nut' data-g='ls'><i class='fas fa-history'></i>Lịch sử</button>" +
            "<button type='button' class='pb-nut do' data-g='huy'><i class='fas fa-undo'></i>Bỏ thay đổi</button>" +
            "<button type='button' class='pb-nut chinh' data-g='luu'><i class='fas fa-save'></i>Lưu</button></div></div></div></div>";
        var $ = function (k) { return el.querySelector("[data-k='" + k + "']"); };
        if (tim) { var _oTim = $("tim"); if (_oTim) _oTim.value = tim; }   // 08/12: lọc sẵn theo tên người lao động khi mở «Giao việc» từ bảng NLĐ

        function khoa(n, c) { return n + "|" + c; }
        function trangThai(k) { return sua.hasOwnProperty(k) ? sua[k] : goc[k] || null; }   // {Gan, MucCong, DonVi}
        function soDoi() { return Object.keys(sua).filter(laDoi).length; }
        function laDoi(k) { var a = goc[k], b = sua[k]; if (!b) return false; if (!a) return !!b.Gan; if (!b.Gan) return true; return Number(a.MucCong) !== Number(b.MucCong) || (b.DonVi != null && Number(a.DonVi) !== Number(b.DonVi)); }
        function laKhoan(cv) { return cv && Number(cv.DonVi) === 1 && /^gói/i.test(cv.DinhMuc || ""); }   // Khoán trọn gói (Danh mục công việc, 05/12)
        function mucChung(cv) { if (mucCot.hasOwnProperty(cv.Id)) return mucCot[cv.Id]; return cv.MucDuAn != null ? cv.MucDuAn : cv.MucCongMin != null ? cv.MucCongMin : null; }

        // 08/12/2026: DANH SÁCH DỰ ÁN (thẻ) thay combobox — cột trái, bấm thẻ = chọn dự án
        var _timDuAn = "";
        function theDuAn(x) {
            var on = duAnId && x.Id.toLowerCase() === String(duAnId).toLowerCase();
            var qr = (window.SBChamNhanh && SBChamNhanh.qrNho) ? SBChamNhanh.qrNho(x.Id) : "";   // QR dự án luôn hiện (nguyên tắc chung) — ngoài button nên không chặn chọn
            return "<div class='spb-the-wrap'>" +
                "<button type='button' class='spb-the" + (on ? " on" : "") + "' data-duan='" + esc(x.Id) + "' title='" + esc((x.MaDuAn || "") + " — " + (x.TenDuAn || "")) + "'>" +
                "<span class='spb-the-ma'>" + (window.SBDuAnAnh ? SBDuAnAnh.html(x.Id, x.MaDuAn, { kieu: "phu", ten: x.TenDuAn }) : "") + esc(x.MaDuAn || "(chưa có mã)") + "</span>" +
                "<span class='spb-the-ten'>" + esc(x.TenDuAn || "") + "</span>" +
                "<span class='spb-the-phu'>" + (x.SoNguoi || 0) + " người · đã phân bổ " + (x.DaPhanBo || 0) + "</span>" +
                "</button>" +
                (qr ? "<span class='spb-the-qr'>" + qr + "</span>" : "") +
                "</div>";
        }
        function veDuAn() {
            var dem = $("duandem"); if (dem) dem.textContent = dsDuAn.length ? dsDuAn.length : "";
            var box = $("duands"); if (!box) return;
            if (!dsDuAn.length) { box.innerHTML = "<div class='pb-rong' style='padding:24px 10px'>Không có dự án có người lao động.</div>"; return; }
            var q = chuan(_timDuAn);
            var list = q ? dsDuAn.filter(function (x) { return chuan((x.MaDuAn || "") + " " + (x.TenDuAn || "")).indexOf(q) >= 0; }) : dsDuAn;
            box.innerHTML = list.length ? list.map(theDuAn).join("") : "<div class='pb-rong' style='padding:24px 10px'>Không tìm thấy dự án.</div>";
        }
        function taiDuAn() {
            return goi("duan").then(function (l) {
                dsDuAn = l || [];
                // 07/12: mở từ «Dự án của tôi» (window.sbDactId) → chỉ dự án được phân công đang mở
                if (window.sbDactId) dsDuAn = dsDuAn.filter(function (x) { return x.Id.toLowerCase() === String(window.sbDactId).toLowerCase(); });
                if (duAnId && !dsDuAn.some(function (x) { return x.Id.toLowerCase() === String(duAnId).toLowerCase(); })) dsDuAn.unshift({ Id: duAnId, MaDuAn: "", TenDuAn: "(dự án đang mở — chưa có người lao động)", SoNguoi: 0, DaPhanBo: 0 });
                veDuAn();
                if (duAnId) taiBang();
            }).catch(function (e) { var box = $("duands"); if (box) box.innerHTML = "<div class='pb-rong' style='padding:24px 10px'>" + esc(e.message) + "</div>"; });
        }

        function taiBang() {
            if (!duAnId) { d = null; $("bang").innerHTML = "<div class='pb-rong'>Chọn dự án để phân bổ.</div>"; veTom(); return Promise.resolve(); }
            $("bang").innerHTML = "<div class='pb-rong'>Đang tải bảng phân bổ…</div>";
            return goi("ds", { DuAnId: duAnId }).then(function (r) {
                d = r || { Nguoi: [], CongViec: [], Gan: [] }; goc = {}; sua = {}; chon = {}; mucCot = {};
                (d.Gan || []).forEach(function (g) { goc[khoa(g.NhanSuId, g.CongViecId)] = { Gan: 1, MucCong: g.MucCong, DonVi: g.DonVi, NgayApDung: g.NgayApDung, SoMuc: g.SoMuc, MucSau: g.MucSau }; });
                ve(); taiLh(); taiNlv();
                if (opt.hienCv && typeof opt.hienCv === "object") { var cm = opt.hienCv; opt.hienCv = null; themCot(cm); }   // công việc vừa tạo nhanh (sb-pcld.js)
            }).catch(function (e) { $("bang").innerHTML = "<div class='pb-rong'>" + esc(e.message) + "</div>"; });
        }

        /* 08/12: NGƯỜI LAO ĐỘNG CHƯA GÁN NƠI LÀM VIỆC → cảnh báo dưới tên dự án + gán trực tiếp.
           Thiếu nơi → bị ẩn khỏi lưới Chấm công sản lượng & Bảng tiền công (các lưới khoá theo NoiLamViecId). Không chặn lưu phân bổ — bổ sung sau. */
        function taiNlv() {
            nlv = null; veNlv();
            if (!duAnId) return;
            goi("nlv-thieu", { DuAnId: duAnId }).then(function (r) { nlv = r || null; if (el.isConnected) veNlv(); })
                .catch(function () { nlv = null; });
        }
        function veNlv() {
            var box = $("nlvcb"); if (!box) return;
            var n = nlv && Number(nlv.SoThieu) || 0;
            if (!n) { box.style.display = "none"; box.innerHTML = ""; return; }
            box.style.display = "";
            box.innerHTML = "<i class='fas fa-exclamation-triangle c'></i>" +
                "<span class='pb-nlvcb-t'><b>" + n + " người</b> chưa có nơi làm việc — sẽ không hiện ở <b>Chấm công sản lượng</b> và <b>Bảng tiền công</b>. Có thể bổ sung sau.</span>" +
                "<button type='button' class='pb-nut' data-k='nlvgan'><i class='fas fa-map-marker-alt'></i>Gán nơi làm việc</button>";
            var b = box.querySelector("[data-k='nlvgan']"); if (b) b.onclick = moGanNlv;
        }
        function moGanNlv() {
            if (!nlv || !nlv.SoThieu) return;
            var dsNoi = nlv.NoiLamViec || [], dsNg = nlv.DsThieu || [];
            if (!dsNoi.length) { bao("Chưa có nơi làm việc trong danh mục. Vui lòng thêm ở danh mục Nơi làm việc.", true); return; }
            var o = hop("Gán nơi làm việc (" + nlv.SoThieu + " người chưa có)", true);
            var chonNg = {}; dsNg.forEach(function (p) { chonNg[p.NhanSuId] = true; });
            o.than.innerHTML = "<div class='spb pb-gnlv'>" +
                "<div class='pb-gnlv-chon'><label>Nơi làm việc<select class='pb-o' data-k='noi'>" +
                dsNoi.map(function (x) { return "<option value='" + esc(x.Id) + "'>" + esc((x.Ma ? x.Ma + " — " : "") + (x.Ten || "")) + "</option>"; }).join("") +
                "</select></label></div>" +
                "<div class='pb-gnlv-ds'>" +
                "<div class='pb-gnlv-h'><input type='checkbox' data-k='tat' checked aria-label='Chọn tất cả'><span>Chọn người để gán</span></div>" +
                dsNg.map(function (p) {
                    return "<label class='pb-gnlv-r'><input type='checkbox' data-ns='" + esc(p.NhanSuId) + "' checked>" +
                        "<span class='pb-gnlv-n'>" + esc(p.HoTen || "(chưa rõ tên)") + " <span class='pb-gnlv-m'>" + esc(p.MaNhanSu || "") + "</span></span></label>";
                }).join("") +
                "</div>" +
                "<div class='pb-gnlv-chan'><span class='pb-tom' data-k='gtom'></span>" +
                "<button type='button' class='pb-nut chinh' data-k='glam'><i class='fas fa-check'></i>Gán cho người đã chọn</button></div>" +
                "</div>";
            var than = o.than;
            function dsChon() { return Array.prototype.slice.call(than.querySelectorAll("input[data-ns]:checked")).map(function (c) { return c.getAttribute("data-ns"); }); }
            function veTomG() { var g = than.querySelector("[data-k='gtom']"); if (g) g.textContent = "Đã chọn " + dsChon().length + "/" + dsNg.length + " người"; }
            than.querySelector("[data-k='tat']").onchange = function () { var v = this.checked; than.querySelectorAll("input[data-ns]").forEach(function (c) { c.checked = v; }); veTomG(); };
            than.querySelectorAll("input[data-ns]").forEach(function (c) { c.onchange = veTomG; });
            veTomG();
            than.querySelector("[data-k='glam']").onclick = function () {
                var ids = dsChon(); if (!ids.length) { bao("Chọn ít nhất một người để gán.", true); return; }
                var noiId = than.querySelector("[data-k='noi']").value; if (!noiId) { bao("Chọn nơi làm việc.", true); return; }
                var nut = this; nut.disabled = true;
                goi("nlv-gan", { DuAnId: duAnId, NoiLamViecId: noiId, NhanSuIds: ids }).then(function (r) {
                    bao("Đã gán nơi làm việc cho " + ((r && r.SoGan) || 0) + " người.");
                    o.dong(true); taiBang();   // tải lại: người được gán nơi sẽ hiện ở các lưới chấm công / tiền công
                }).catch(function (e) { nut.disabled = false; bao(e.message, true); });
            };
        }

        /* 08/12: thiếu / sai CCCD · SĐT → chip «⚠ Thiếu …» cạnh tên người, bấm bổ sung tại chỗ (SBCcSua.lienHe). Chỉ người đã thuộc dự án (dòng ma trận) mới gắn. */
        function taiLh() {
            lh = {}; if (!window.SBCcSua || !SBCcSua.lienHeDs || !d || !duAnId) return;
            var ns = (d.Nguoi || []).map(function (n) { return n.NhanSuId; }).filter(Boolean);
            if (!ns.length) return;
            SBCcSua.lienHeDs(duAnId, ns, []).then(function (m) { lh = m || {}; if (el.isConnected) ve(); });
        }
        function chipLh(n) {
            var r = lh && lh[String(n.NhanSuId || "").toLowerCase()];
            return r && r.CoQuyen && window.SBCcSua ? " " + SBCcSua.chipThieu(duAnId, r, "NS") : "";
        }

        function nguoiHien() {
            if (!d) return [];
            var t = chuan(tim);
            return (d.Nguoi || []).filter(function (n) {
                var co = (d.CongViec || []).some(function (c) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; });
                if (loc === "chua" && co) return false;
                if (loc === "co" && !co) return false;
                if (loc === "chon" && !chon[n.NhanSuId]) return false;
                if (loc === "doi" && !(d.CongViec || []).some(function (c) { return laDoi(khoa(n.NhanSuId, c.Id)); })) return false;
                if (!t) return true;
                return chuan([n.HoTen, n.MaNV, n.ToTen].join(" ")).indexOf(t) >= 0 || (d.CongViec || []).some(function (c) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan && chuan(c.Ma + " " + c.TenGoi).indexOf(t) >= 0; });
            });
        }
        function cotHien() {
            if (!d) return [];
            var cv = d.CongViec || [];
            if (!cotDung) return cv;
            var dung = cv.filter(function (c) { return (d.Nguoi || []).some(function (n) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; }) || mucCot.hasOwnProperty(c.Id) || cotMoi[String(c.Id).toLowerCase()]; });
            return dung.length ? dung : cv;
        }

        function veChip() {
            if (!d) { $("chip").innerHTML = ""; return; }
            var ng = d.Nguoi || [], dem = { tat: ng.length, chua: 0, co: 0, chon: Object.keys(chon).length, doi: 0 };
            ng.forEach(function (n) {
                var co = (d.CongViec || []).some(function (c) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; });
                dem[co ? "co" : "chua"]++;
                if ((d.CongViec || []).some(function (c) { return laDoi(khoa(n.NhanSuId, c.Id)); })) dem.doi++;
            });
            var ch = [["tat", "Tất cả"], ["chua", "Chưa giao việc"], ["co", "Đã giao"], ["chon", "Đang chọn"], ["doi", "Có thay đổi"]];
            $("chip").innerHTML = ch.map(function (x) { return "<button type='button' class='pb-chip" + (loc === x[0] ? " on" : "") + "' data-loc='" + x[0] + "'>" + x[1] + " <b>" + dem[x[0]] + "</b></button>"; }).join("") +
                "<button type='button' class='pb-chip on' data-g='chedo' title='Đổi giữa sửa đơn giá và sửa định mức (sản lượng/ngày) riêng từng người'>Đang sửa: <b>" + (cheDo === "dm" ? "Định mức / người" : "Đơn giá") + "</b></button>" +
                "<button type='button' class='pb-chip" + (cotDung ? " on" : "") + "' data-g='cot' title='Chỉ hiện công việc đang dùng trong dự án / hiện mọi công việc trong danh mục'>" + (cotDung ? "Việc đang dùng" : "Mọi công việc") + " <b>" + cotHien().length + "/" + (d.CongViec || []).length + "</b></button>" +
                "<button type='button' class='pb-chip' data-g='tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button>" +
                (window.SBCvTaoNhanh ? "<button type='button' class='pb-chip' data-g='cvmoi' title='Tạo nhanh công việc mới trong danh mục Công việc rồi thêm cột để giao ngay'><i class='fas fa-plus'></i> Công việc mới</button>" : "");
        }

        function ve() {
            veChip(); veTom();
            if (!d) return;
            var ng = nguoiHien(), cv = cotHien();
            if (!(d.Nguoi || []).length) { $("bang").innerHTML = "<div class='pb-rong'>Dự án chưa có người lao động đã duyệt.<br>Bổ sung ở Phân công dự án › Người lao động hoặc duyệt đăng ký chấm công.</div>"; return; }
            var tatChon = ng.length && ng.every(function (n) { return chon[n.NhanSuId]; });
            var h = ["<table><thead><tr><th class='pb-ng'><div class='pb-ten'><input type='checkbox' data-chontat " + (tatChon ? "checked" : "") + " aria-label='Chọn mọi dòng đang hiện'><span>" + ng.length + " người · " + cv.length + " việc</span></div></th>"];
            cv.forEach(function (c) {
                var m = mucChung(c), demGiao = (d.Nguoi || []).filter(function (n) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; }).length;
                h.push("<th class='pb-cot' title='" + esc((c.Ma || "") + " · " + (c.TenGoi || "") + (c.DinhMuc ? "\nĐịnh mức: " + c.DinhMuc : "") + (c.MucCongMin != null ? "\nMức danh mục: " + so(c.MucCongMin) : "")) + "'>" +
                    "<div class='pb-dau1'><span class='pb-ma'>" + esc(c.Ma || "") + "</span><span class='pb-tg'>" + esc(c.TenGoi || "") + "</span></div>" +
                    (laKhoan(c) ? "<div class='pb-dem' style='color:var(--pb-c);font-weight:600' title='Khoán trọn gói: thành tiền = tiền khoán × số gói (SL)'>khoán / gói</div>" : "") +
                    "<input inputmode='decimal' data-muccot='" + c.Id + "' value='" + esc(so(m)) + "' placeholder='mức' title='Đơn giá dự án của cột (danh mục chỉ là định mức tham khảo) — dùng khi giao việc mới; «⟳ Áp đơn giá» để đổi cho người đang làm từ ngày áp dụng'>" +
                    "<div class='pb-cn'><button type='button' data-giaocot='" + c.Id + "' title='Giao cho dòng đang chọn (không chọn = mọi dòng đang hiện)' aria-label='Giao cả cột'>✓ Giao</button><button type='button' class='bo' data-bocot='" + c.Id + "' title='Bỏ giao ở dòng đang chọn (không chọn = mọi dòng đang hiện)' aria-label='Bỏ giao cả cột'>✕</button>" +
                    "<button type='button' data-apcot='" + c.Id + "' title='Áp đơn giá: đổi đơn giá cho người ĐANG được giao việc này (dòng đang chọn, không chọn = mọi dòng đang hiện) từ ngày áp dụng — ngày trước giữ đơn giá cũ' aria-label='Áp đơn giá'><i class='fas fa-sync-alt'></i></button></div>" +
                    "<div class='pb-dem'>" + demGiao + " người" + (c.MucCongMin != null ? " · DM " + so(c.MucCongMin) : "") + "</div></th>");
            });
            h.push("</tr></thead><tbody>");
            if (!ng.length) h.push("<tr><td class='pb-ng' colspan='" + (cv.length + 1) + "'><div class='pb-rong'>Không có người phù hợp bộ lọc.</div></td></tr>");
            ng.forEach(function (n) {
                var soViec = cv.filter(function (c) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; }).length;
                h.push("<tr data-ns='" + n.NhanSuId + "'" + (chon[n.NhanSuId] ? " class='chon'" : "") + "><td class='pb-ng'><label class='pb-ten' style='margin:0;cursor:pointer'><input type='checkbox' data-chon='" + n.NhanSuId + "' " + (chon[n.NhanSuId] ? "checked" : "") + "><span title='" + esc(n.HoTen) + "'>" + esc(n.HoTen) + "</span></label>" + chipLh(n) +
                    "<div class='pb-phu'>" + esc([n.MaNV, KHOI[n.Khoi] || "", n.ToTen].filter(Boolean).join(" · ")) + (n.NclId ? "" : " · <span style='color:var(--pb-c)' title='Chưa có trong cấu hình nhân sự — lưu sẽ tự thêm'>mới</span>") + " · " + soViec + " việc</div></td>");
                cv.forEach(function (c) { h.push(o(n, c)); });
                h.push("</tr>");
            });
            h.push("</tbody></table>");
            var cuon = $("bang"), x = cuon.scrollLeft, y = cuon.scrollTop;
            cuon.innerHTML = h.join("");
            cuon.scrollLeft = x; cuon.scrollTop = y;
            vuaMan();
        }
        // 06/12/2026: bảng lấp đầy màn — cách chân trang 26px, tối thiểu 413px (trong cửa sổ nổi giữ max-height theo hộp)
        function vuaMan() {
            var k = $("bang"); if (!k || !k.isConnected || el.closest(".pb-hop") || !k.offsetParent) return;
            var ft = document.querySelector(".main-footer"), fcs = ft && getComputedStyle(ft),
                hFt = ft && fcs.display !== "none" && fcs.position === "fixed" ? ft.offsetHeight : 0,
                chan = el.querySelector(".pb-chan"), duoi = chan ? chan.offsetHeight + 10 : 0,
                h = window.innerHeight - k.getBoundingClientRect().top - duoi - hFt - 26;
            k.style.maxHeight = "none"; k.style.height = Math.max(413, Math.floor(h)) + "px";
        }
        window.addEventListener("resize", function () { if (el.isConnected) vuaMan(); });
        document.addEventListener("sb:lienhe", function nghe(e) {   // 08/12: ai đó vừa bổ sung CCCD·SĐT → làm mới cờ thiếu + vẽ lại
            if (!el.isConnected) { document.removeEventListener("sb:lienhe", nghe); return; }
            var id = String((e.detail || {}).id || "").toLowerCase();
            if (d && (d.Nguoi || []).some(function (n) { return String(n.NhanSuId || "").toLowerCase() === id; })) taiLh();
        });
        if (window.ResizeObserver) { var roW = 0; new ResizeObserver(function () { var w = el.offsetWidth; if (w && w !== roW) { roW = w; vuaMan(); } }).observe(el); }   // tab vừa hiện
        function o(n, c) {
            var k = khoa(n.NhanSuId, c.Id), s = trangThai(k), g = goc[k], cls = ["pb-x"], m = mucChung(c);
            if (s && s.Gan) cls.push("giao");
            if (laDoi(k)) cls.push("doi");
            if (g && sua[k] && !sua[k].Gan) cls.push("bo");
            var dvO = s && s.Gan ? (s.DonVi != null ? s.DonVi : c.DonVi) : null;
            if (cheDo === "gia" && s && s.Gan && m != null && s.MucCong != null && Number(s.MucCong) !== Number(m)) cls.push("lech");
            if (cheDo === "dm" && s && s.Gan && c.DonVi != null && dvO != null && Number(dvO) !== Number(c.DonVi)) cls.push("lech");
            var tt = (n.HoTen || "") + " · " + (c.Ma || "");
            if (s && s.Gan) tt += "\nĐịnh mức: " + (dvO != null ? so(dvO) : "—") + " " + (c.DinhMuc || "") + "/ngày" + (c.DonVi != null ? " (danh mục " + so(c.DonVi) + ")" : "");
            if (g) tt += "\nĐang áp dụng từ " + (ngay(g.NgayApDung) || "đầu") + ": " + so(g.MucCong) + (g.SoMuc > 1 ? "\nCó " + g.SoMuc + " mức theo ngày" : "") + (g.MucSau ? "\nMức hẹn sau: " + g.MucSau : "");
            if (g && sua[k] && !sua[k].Gan) tt += "\n→ Bỏ giao khi lưu";
            return "<td class='" + cls.join(" ") + "' data-o='" + k + "' title='" + esc(tt) + "'><span class='pb-tick'>" + (s && s.Gan ? "✓" : "") + "</span>" +
                (s && s.Gan ? (cheDo === "dm" ? "<input inputmode='decimal' data-dm='" + k + "' value='" + esc(so(dvO)) + "' placeholder='định mức' aria-label='Định mức / ngày'>"
                                       : "<input inputmode='decimal' data-muc='" + k + "' value='" + esc(so(s.MucCong)) + "' aria-label='Mức công'>") : "") +
                (g && (g.SoMuc > 1 || g.MucSau) ? "<span class='pb-nhieu'></span>" : "") + "</td>";
        }
        function veTom() {
            var n = soDoi(), m = d ? (d.SoLanLuu || 0) : 0;
            $("tom").innerHTML = !d ? "" : n ? "<b style='color:var(--pb-loi)'>" + n + " ô thay đổi chưa lưu</b> · áp dụng từ " + ngay($("ngay").value) + " (ngày trước giữ mức cũ)" : "Không có thay đổi · " + m + " lần lưu (xem Lịch sử để phục hồi)";
            var nut = el.querySelector("[data-g='luu']"); nut.disabled = !n || dangLuu; nut.innerHTML = "<i class='fas fa-save'></i>" + (n ? "Lưu " + n + " thay đổi" : "Lưu");
            el.querySelector("[data-g='huy']").disabled = !n;
        }

        function datO(k, gan, muc, dv) {
            var g = goc[k], cur = trangThai(k);
            if (dv === undefined) dv = cur && cur.DonVi != null ? cur.DonVi : (g ? g.DonVi : null);
            var moi = { Gan: gan ? 1 : 0, MucCong: gan ? muc : null, DonVi: gan ? dv : null };
            if (g && gan && Number(g.MucCong) === Number(muc) && (dv == null || Number(g.DonVi) === Number(dv))) { delete sua[k]; return; }
            if (!g && !gan) { delete sua[k]; return; }
            sua[k] = moi;
        }
        function capNhatO(k) {
            var td = el.querySelector("td[data-o='" + k + "']"); if (!td) return;
            var p = k.split("|"), n = (d.Nguoi || []).filter(function (x) { return x.NhanSuId === p[0]; })[0], c = (d.CongViec || []).filter(function (x) { return x.Id === p[1]; })[0];
            var tmp = document.createElement("tbody"); tmp.innerHTML = "<tr>" + o(n, c) + "</tr>"; td.replaceWith(tmp.firstChild.firstChild);
        }
        function dongMucTieu() { var l = nguoiHien().filter(function (n) { return chon[n.NhanSuId]; }); return l.length ? l : nguoiHien(); }

        /* ---------- sự kiện ---------- */
        el.addEventListener("change", function (e) {
            var t = e.target;
            if (t.matches("[data-k='ngay']")) { veTom(); return; }
            if (t.matches("[data-chontat]")) { nguoiHien().forEach(function (n) { if (t.checked) chon[n.NhanSuId] = 1; else delete chon[n.NhanSuId]; }); ve(); return; }
            if (t.matches("[data-chon]")) { var id = t.getAttribute("data-chon"); if (t.checked) chon[id] = 1; else delete chon[id]; t.closest("tr").classList.toggle("chon", t.checked); veChip(); return; }
            if (t.matches("[data-muccot]")) {
                var v = docSo(t.value); if (isNaN(v) || (v != null && v < 0)) { bao("Mức công không hợp lệ.", true); t.value = ""; return; }
                if (v == null) delete mucCot[t.getAttribute("data-muccot")]; else mucCot[t.getAttribute("data-muccot")] = v;
                ve(); return;
            }
            if (t.matches("[data-dm]")) {   // định mức riêng người này (cao / thấp hơn danh mục)
                var kd = t.getAttribute("data-dm"), dv = docSo(t.value), sd = trangThai(kd);
                if (dv == null || isNaN(dv) || dv <= 0) { bao("Nhập định mức > 0.", true); t.value = so(sd && sd.DonVi); return; }
                datO(kd, true, sd.MucCong, dv); capNhatO(kd); veTom(); veChip(); return;
            }
            if (t.matches("[data-muc]")) {
                var k = t.getAttribute("data-muc"), mv = docSo(t.value);
                if (mv == null || isNaN(mv) || mv < 0) { bao("Nhập mức công ≥ 0 (bỏ giao: bấm vào ô).", true); var s0 = trangThai(k); t.value = so(s0 && s0.MucCong); return; }
                datO(k, true, mv); capNhatO(k); veTom(); veChip();
            }
        });
        el.addEventListener("input", function (e) {
            if (e.target.matches("[data-k='tim']")) { clearTimeout(el._cho); var v = e.target.value; el._cho = setTimeout(function () { tim = v; ve(); }, 250); return; }
            if (e.target.matches("[data-k='timduan']")) { clearTimeout(el._choDa); var vv = e.target.value; el._choDa = setTimeout(function () { _timDuAn = vv; veDuAn(); }, 200); }
        });
        el.addEventListener("keydown", function (e) { if (e.key === "Enter" && e.target.matches("[data-muc],[data-muccot],[data-dm]")) { e.preventDefault(); e.target.blur(); } });
        el.addEventListener("click", function (e) {
            // 08/12/2026: bấm THẺ DỰ ÁN cột trái = chọn dự án (thay combobox)
            var td = e.target.closest("[data-duan]");
            if (td && el.contains(td)) {
                var id = td.getAttribute("data-duan");
                if (id === duAnId) return;
                var doiDa = function () {
                    duAnId = id; loc = "tat";
                    Array.prototype.forEach.call(el.querySelectorAll(".spb-the"), function (b) { b.classList.toggle("on", b.getAttribute("data-duan") === id); });
                    taiBang();
                };
                if (soDoi()) hoi("Có " + soDoi() + " thay đổi chưa lưu. Đổi dự án sẽ bỏ các thay đổi này?", doiDa, "Đổi dự án"); else doiDa();
                return;
            }
            var t = e.target.closest("[data-loc],[data-g],[data-giaocot],[data-bocot],[data-apcot],td[data-o]"); if (!t || !el.contains(t)) return;
            if (t.hasAttribute("data-loc")) { loc = t.getAttribute("data-loc"); ve(); return; }
            if (t.hasAttribute("data-apcot")) {   // đơn giá danh mục chỉ tham khảo — quản lý chỉnh đơn giá dự án theo thời điểm
                var ca = t.getAttribute("data-apcot"), cc = (d.CongViec || []).filter(function (x) { return x.Id === ca; })[0], ma = mucChung(cc);
                if (ma == null) { bao("Nhập đơn giá chung của cột «" + (cc.Ma || cc.TenGoi) + "» trước.", true); var ipa = el.querySelector("[data-muccot='" + ca + "']"); if (ipa) ipa.focus(); return; }
                var na = 0;
                dongMucTieu().forEach(function (n) { var k = khoa(n.NhanSuId, ca), s = trangThai(k); if (s && s.Gan && Number(s.MucCong) !== Number(ma)) { datO(k, true, ma); na++; } });
                bao(na ? "Áp đơn giá " + so(ma) + " cho " + na + " người làm «" + (cc.Ma || cc.TenGoi) + "» từ " + ngay($("ngay").value) + " (chưa lưu)." : "Mọi người đang giao việc này đã đúng đơn giá " + so(ma) + ".", !na);
                ve(); return;
            }
            if (t.hasAttribute("data-giaocot") || t.hasAttribute("data-bocot")) {
                var giao = t.hasAttribute("data-giaocot"), cid = t.getAttribute(giao ? "data-giaocot" : "data-bocot"), c = (d.CongViec || []).filter(function (x) { return x.Id === cid; })[0], m = mucChung(c);
                if (giao && m == null) { bao("Nhập mức chung của cột «" + (c.Ma || c.TenGoi) + "» trước khi giao.", true); var ip = el.querySelector("[data-muccot='" + cid + "']"); if (ip) ip.focus(); return; }
                var dl = dongMucTieu(), n0 = 0;
                dl.forEach(function (n) { var k = khoa(n.NhanSuId, cid), s = trangThai(k); if (giao) { if (!(s && s.Gan)) { datO(k, true, m); n0++; } } else if (s && s.Gan) { datO(k, false); n0++; } });
                bao((giao ? "Giao «" : "Bỏ giao «") + (c.Ma || c.TenGoi) + "» cho " + n0 + " người" + (Object.keys(chon).length ? " đang chọn" : "") + " (chưa lưu).");
                ve(); return;
            }
            if (t.matches("td[data-o]")) {
                if (e.target.matches("input")) return;
                var k2 = t.getAttribute("data-o"), s2 = trangThai(k2);
                if (s2 && s2.Gan) datO(k2, false);
                else {
                    var cv2 = (d.CongViec || []).filter(function (x) { return x.Id === k2.split("|")[1]; })[0], g2 = goc[k2], m2 = g2 ? g2.MucCong : mucChung(cv2);
                    if (m2 == null) { bao("Nhập mức chung của cột «" + (cv2.Ma || cv2.TenGoi) + "» trước.", true); var ip2 = el.querySelector("[data-muccot='" + cv2.Id + "']"); if (ip2) ip2.focus(); return; }
                    datO(k2, true, m2);
                }
                ve();   // cập nhật cả số người / cột, số việc / dòng (giữ vị trí cuộn)
                return;
            }
            var g = t.getAttribute("data-g");
            if (g === "tai") { if (soDoi()) hoi("Bỏ " + soDoi() + " thay đổi chưa lưu và tải lại?", taiBang, "Tải lại"); else taiBang(); }
            else if (g === "cot") { cotDung = !cotDung; ve(); }
            else if (g === "chedo") { cheDo = cheDo === "gia" ? "dm" : "gia"; ve(); }
            else if (g === "huy") { hoi("Bỏ " + soDoi() + " thay đổi chưa lưu?", function () { sua = {}; ve(); }, "Bỏ thay đổi"); }
            else if (g === "luu") luu();
            else if (g === "ls") lichSu();
            else if (g === "chep") chep();
            else if (g === "cvmoi") SBCvTaoNhanh.mo({ duAnId: duAnId, nutGoc: t, khiXong: themCot });
        });

        // 06/12/2026 — «＋ Công việc mới» (sb-cv-taonhanh.js): công việc vừa tạo / chọn → hiện cột ngay (cả khi đang lọc «Việc đang dùng»), đặt sẵn mức danh mục để giao
        function themCot(cv) {
            if (!d || !cv || !cv.Id) return;
            var id = String(cv.Id).toLowerCase(), c = (d.CongViec || []).filter(function (x) { return String(x.Id).toLowerCase() === id; })[0];
            if (!c) { c = { Id: cv.Id, Ma: cv.Ma || "", TenGoi: cv.TenGoi || "", DinhMuc: cv.DinhMuc, DonVi: cv.DonVi, MucCongMin: cv.MucCongMin, LoaiChamCongId: cv.LoaiChamCongId }; (d.CongViec = d.CongViec || []).push(c); }
            cotMoi[id] = 1; ve();
            var ip = el.querySelector("[data-muccot='" + c.Id + "']");
            if (ip) setTimeout(function () {
                var th = ip.closest("th"), k = $("bang"); if (!th || !k) return;
                k.scrollLeft = Math.max(0, th.offsetLeft - (k.clientWidth - th.offsetWidth) / 2);
                if (!ip.value) try { ip.focus({ preventScroll: true }); } catch (e) { ip.focus(); }
            }, 60);
        }
        if (opt.hienCv) cotMoi[String(opt.hienCv.Id || opt.hienCv).toLowerCase()] = 1;

        function luu() {
            var keys = Object.keys(sua).filter(laDoi); if (!keys.length || dangLuu) return;
            var ngayAd = $("ngay").value || homNay();
            var thay = keys.map(function (k) { var p = k.split("|"), s = sua[k], g = goc[k]; return { NhanSuId: p[0], CongViecId: p[1], Gan: s.Gan ? 1 : 0, MucCong: s.Gan ? s.MucCong : null, DonVi: s.Gan && s.DonVi != null ? s.DonVi : null, NgayApDung: ngayAd, GioCong: 8, _g: g }; });
            var soBo = thay.filter(function (x) { return !x.Gan; }).length, soMoi = thay.filter(function (x) { return x.Gan && !x._g; }).length, soDoiMuc = thay.length - soBo - soMoi;
            hoi("• Giao mới: " + soMoi + " ô\n• Đổi mức công: " + soDoiMuc + " ô (áp dụng từ " + ngay(ngayAd) + ", ngày trước giữ mức cũ)\n• Bỏ giao: " + soBo + " ô\n\nCó thể phục hồi theo lần ở «Lịch sử».", function () {
            if (dangLuu) return;
            thay.forEach(function (x) { delete x._g; });
            dangLuu = true; veTom();
            goi("luu", { DuAnId: duAnId, NgayApDung: ngayAd, Thay: thay }).then(function (r) {
                dangLuu = false;
                bao("Đã lưu: giao " + (r.SoGiao || 0) + ", đổi mức " + (r.SoDoi || 0) + ", bỏ " + (r.SoBo || 0) + (r.SoNguoiMoi ? ", thêm " + r.SoNguoiMoi + " người vào cấu hình nhân sự" : "") + ".");
                if (opt.khiLuu) opt.khiLuu(r);
                taiBang();
            }).catch(function (e) { dangLuu = false; veTom(); bao(e.message, true); });
            }, "Lưu phân bổ");
        }

        function chep() {
            if (!d) return;
            var dich = Object.keys(chon);
            if (!dich.length) { bao("Tích chọn các dòng (người) muốn chép phân bổ sang trước.", true); return; }
            var nguon = (d.Nguoi || []).filter(function (n) { return (d.CongViec || []).some(function (c) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; }); });
            if (!nguon.length) { bao("Chưa có ai được giao việc để làm mẫu.", true); return; }
            var h = hop("Chép phân bổ sang " + dich.length + " người đang chọn", true);
            h.than.innerHTML = "<div class='spb'><p class='pb-tom' style='margin:0'>Chọn người làm mẫu: các dòng đang chọn sẽ được giao <b>đúng các việc + mức công</b> của người mẫu (việc người mẫu không làm sẽ <b>bỏ giao</b> nếu tích ô dưới). Chưa lưu cho đến khi bấm Lưu.</p>" +
                "<input type='search' class='pb-o' data-k='tim2' placeholder='Tìm người mẫu'>" +
                "<select class='pb-o' data-k='nguon' size='8' style='min-height:220px'>" + nguon.map(function (n) {
                    var vs = (d.CongViec || []).filter(function (c) { var s = trangThai(khoa(n.NhanSuId, c.Id)); return s && s.Gan; }).map(function (c) { return c.Ma; });
                    return "<option value='" + n.NhanSuId + "'>" + esc(n.HoTen + " (" + (n.MaNV || "") + ") — " + vs.length + " việc: " + vs.slice(0, 6).join(", ") + (vs.length > 6 ? "…" : "")) + "</option>";
                }).join("") + "</select>" +
                "<label class='pb-nhan'><input type='checkbox' data-k='thay' style='width:20px;height:20px'> Bỏ giao các việc người mẫu không làm</label>" +
                "<div class='pb-chan'><button type='button' class='pb-nut' data-g='dong'>Đóng</button><button type='button' class='pb-nut chinh' data-g='ok'><i class='fas fa-clone'></i>Chép</button></div></div>";
            var q = function (k) { return h.than.querySelector("[data-k='" + k + "']"); };
            q("tim2").addEventListener("input", function () { var t = chuan(this.value); Array.prototype.forEach.call(q("nguon").options, function (op) { op.hidden = t && chuan(op.text).indexOf(t) < 0; }); });
            h.than.querySelector("[data-g='dong']").onclick = function () { h.dong(); };
            h.than.querySelector("[data-g='ok']").onclick = function () {
                var src = q("nguon").value; if (!src) { bao("Chọn người mẫu.", true); return; }
                var thay = q("thay").checked, n0 = 0;
                dich.forEach(function (ns) {
                    if (ns === src) return; n0++;
                    (d.CongViec || []).forEach(function (c) {
                        var s = trangThai(khoa(src, c.Id)), k = khoa(ns, c.Id), cur = trangThai(k);
                        if (s && s.Gan) datO(k, true, s.MucCong, s.DonVi);
                        else if (thay && cur && cur.Gan) datO(k, false);
                    });
                });
                h.dong(); ve(); bao("Đã chép phân bổ sang " + n0 + " người (chưa lưu).");
            };
        }

        function lichSu() {
            if (!duAnId) return;
            var h = hop("Lịch sử phân bổ — phục hồi theo lần", true);
            h.than.innerHTML = "<div class='pb-rong'>Đang tải…</div>";
            var KIEU = { INS: "giao / mức mới", UPD: "sửa mức", DEL: "bỏ giao" };
            function veLs() {
                goi("ls", { DuAnId: duAnId }).then(function (l) {
                    if (!(l || []).length) { h.than.innerHTML = "<div class='pb-rong'>Chưa có lần lưu nào bằng Phân bổ nhanh.</div>"; return; }
                    h.than.innerHTML = "<div class='spb pb-ls'>" + l.map(function (x, i) {
                        return "<div class='pb-lan" + (x.DaPhucHoi ? " ph" : "") + "'><div class='pb-lan-dau'><b>" + esc(x.ThoiGian ? ngay(x.ThoiGian.slice(0, 10)) + " " + x.ThoiGian.slice(11, 16) : "") + " · " + esc(x.Nguoi || "") + "</b>" +
                            "<span class='pb-tom'>giao " + (x.SoGiao || 0) + " · đổi " + (x.SoDoi || 0) + " · bỏ " + (x.SoBo || 0) + (x.SoNguoiMoi ? " · thêm " + x.SoNguoiMoi + " người" : "") + "</span>" +
                            (x.DaPhucHoi ? "<span class='pb-tom'>đã phục hồi</span>" : "<button type='button' class='pb-nut do' data-ph='" + x.LanId + "'><i class='fas fa-undo'></i>Phục hồi lần này</button>") + "</div>" +
                            "<ul>" + (x.ChiTiet || []).map(function (c) {
                                return "<li>" + esc(c.HoTen || "") + " · <b>" + esc(c.Ma || "") + "</b> " + esc(c.Kieu !== "DEL" && c.MucCongCu != null && c.MucCongCu === c.MucCongMoi ? "đổi định mức / ngày áp dụng" : (KIEU[c.Kieu] || c.Kieu)) + ": " + (c.MucCongCu != null ? so(c.MucCongCu) + " → " : "") + (c.MucCongMoi != null ? so(c.MucCongMoi) : c.Kieu === "DEL" ? "bỏ" : "") + (c.NgayMoi ? " (từ " + ngay(c.NgayMoi) + ")" : "") + "</li>";
                            }).join("") + "</ul></div>";
                    }).join("") + "</div>";
                }).catch(function (e) { h.than.innerHTML = "<div class='pb-rong'>" + esc(e.message) + "</div>"; });
            }
            h.than.addEventListener("click", function (e) {
                var b = e.target.closest("[data-ph]"); if (!b) return;
                hoi("Phục hồi lần lưu này? Các ô của lần đó trở về như trước khi lưu (lần lưu sau đè lên cùng ô phải phục hồi trước).", function () {
                    b.disabled = true;
                    goi("phuchoi", { DuAnId: duAnId, LanId: b.getAttribute("data-ph") }).then(function () { bao("Đã phục hồi."); veLs(); taiBang(); }).catch(function (e2) { b.disabled = false; bao(e2.message, true); });
                }, "Phục hồi");
            });
            veLs();
        }

        taiDuAn();
        var api = { mo: function (id) { if (id && id !== duAnId) { var doi = function () { duAnId = id; taiDuAn(); }; if (soDoi()) hoi("Bỏ " + soDoi() + " thay đổi chưa lưu?", doi, "Đổi dự án"); else doi(); } }, hien: function () { }, soDoi: soDoi, el: el };
        return api;
    }

    function mo(opt) {
        opt = opt || {};
        var h = hop("Phân bổ nhanh người lao động ↔ công việc");
        var b = gan(h.than, opt);
        h.truocDong = function () { if (!b.soDoi()) return true; hoi("Có " + b.soDoi() + " thay đổi chưa lưu. Đóng và bỏ các thay đổi?", function () { h.dong(true); }, "Đóng"); return false; };
        return b;
    }

    window.SBPhanBo = { gan: gan, mo: mo };
})();
