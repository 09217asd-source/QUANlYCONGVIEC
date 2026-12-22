/* =====================================================================================
   12/12/2026 (demo thật, theme tối): nền dùng biến chuẩn --bg-card / --bg-body (trước --bg-white / --bg-light không đổi ở theme tối → nền trắng chữ sáng).
   sb-nhanluc.js — «Nhân lực dự án» quy mô lớn (Đợt 1, 12/12/2026; chủ dự án duyệt «Duyệt, làm Đợt 1»)
   Thay lưới Kendo nạp toàn bộ nhân sự công ty (#gridDataNhanSu) ở /NhanSuDuAn bằng:
     · số tổng + ngoại lệ (bấm số = lọc) · cột Tổ trong dự án · danh sách PHÂN TRANG MÁY CHỦ (50/100/200), tìm không dấu ở SQL
     · chọn trang / chọn cả kết quả lọc → thanh hàng loạt MỘT LỆNH: chuyển tổ · giao / bỏ giao việc (Phân bổ nhanh «luu») · nơi làm việc · hệ số · bỏ khỏi dự án
     · thêm từ hồ sơ công ty (tìm máy chủ) · dán danh sách Excel (xem trước → thêm một lần) · lịch sử + phục hồi theo lần, «Hoàn tác» ngay sau thao tác
   Nguồn: POST /NhanSuDuAn/NhanLucApi/{lệnh} → dbo.sp_CL_NHANLUC; giao việc: /NhanSuDuAn/PhanBoApi/luu|phuchoi (sp_DUAN_PHANBO_CONGVIEC).
   Quyền: màn «Nhân lực dự án» (Xem / Thêm / Xoá) — BE kiểm thật; nút không có quyền thì ẩn.
   ===================================================================================== */
(function (w, $) {
    "use strict";
    if (!$ || w.SBNhanLuc) return;
    var CSS = "" +
        ".snl{display:flex;flex-direction:column;gap:8px;padding:10px;min-height:443px}" +
        ".snl-dau{display:flex;flex-wrap:wrap;gap:8px;align-items:center}" +
        ".snl-so{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:4px 12px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#333);cursor:pointer;font-size:13.5px;min-width:max-content}" +
        ".snl-so b{font-size:16px;color:var(--primary-color,#4B69BD)}.snl-so.canh b{color:var(--color-warning-text,#b45309)}.snl-so.on{border-color:var(--primary-color,#4B69BD);box-shadow:0 0 0 2px color-mix(in srgb,var(--primary-color,#4B69BD) 25%,transparent)}" +
        ".snl-so[hidden]{display:none}" +
        ".snl-than{display:flex;gap:10px;flex:1;min-height:0}" +
        ".snl-to{width:210px;flex:0 0 210px;display:flex;flex-direction:column;gap:4px;border-right:1px solid var(--border-color,#e3e6ef);padding-right:8px;overflow:auto;max-height:70vh}" +
        ".snl-to .tt{display:flex;align-items:center;justify-content:space-between;font-weight:600;font-size:13px;color:var(--text-muted,#6b7280);padding:2px 4px}" +
        ".snl-to-i{display:flex;align-items:center;gap:6px;min-height:41px;padding:4px 8px;border-radius:var(--sb-bo-o,8px);cursor:pointer;border:1px solid transparent;background:none;text-align:left;width:100%;color:var(--text-color,#333)}" +
        ".snl-to-i:hover{background:var(--card-hover-background,#f3f4f6)}.snl-to-i.on{border-color:var(--primary-color,#4B69BD);background:color-mix(in srgb,var(--primary-color,#4B69BD) 8%,transparent)}" +
        ".snl-to-i .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.snl-to-i .n{font-variant-numeric:tabular-nums;color:var(--text-muted,#6b7280);font-size:12.5px}" +
        ".snl-to-i .v{font-size:12px;color:var(--color-warning-text,#b45309)}.snl-to-i .sua{opacity:0;border:0;background:none;color:var(--text-muted,#6b7280);min-width:28px;min-height:28px;cursor:pointer}.snl-to-i:hover .sua,.snl-to-i.on .sua{opacity:1}" +
        ".snl-to-i small{display:block;font-size:12px;color:var(--text-muted,#6b7280)}" +
        ".snl-chinh{flex:1;min-width:0;display:flex;flex-direction:column;gap:8px}" +
        ".snl-cc{display:flex;flex-wrap:wrap;gap:8px;align-items:center}" +
        ".snl-cc input[type=search]{flex:1 1 240px;min-height:41px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);padding:6px 12px;background:var(--bg-card,#fff);color:var(--text-color,#333)}" +
        ".snl-cc select,.snl-hop select,.snl-hop input:not([type=checkbox]):not([type=radio]),.snl-hop textarea{min-height:41px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);padding:6px 10px;background:var(--bg-card,#fff);color:var(--text-color,#333)}" +
        ".snl-nut{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:41px;padding:6px 12px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#333);cursor:pointer;min-width:max-content;font-size:13.5px}" +
        ".snl-nut i{color:var(--primary-color,#4B69BD)}.snl-nut:hover{border-color:var(--primary-color,#4B69BD)}.snl-nut.chinh{background:var(--primary-color,#4B69BD);border-color:var(--primary-color,#4B69BD);color:var(--primary-color-contrast,#fff)}.snl-nut.chinh i{color:#fff}" +
        ".snl-nut.do{color:var(--color-danger-text,#b91c1c)}.snl-nut.do i{color:var(--color-danger-text,#b91c1c)}.snl-nut[disabled]{opacity:.55;cursor:not-allowed}" +
        ".snl-tatca{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:6px 10px;border-radius:var(--sb-bo-o,8px);background:color-mix(in srgb,var(--primary-color,#4B69BD) 8%,transparent);font-size:13.5px}" +
        ".snl-tatca button{border:0;background:none;color:var(--primary-color,#4B69BD);font-weight:600;cursor:pointer;min-height:32px}" +
        ".snl-bo{flex:1;min-height:413px;overflow:auto;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff)}" +
        ".snl-bang{width:100%;border-collapse:separate;border-spacing:0;font-size:13.5px}" +
        ".snl-bang th{position:sticky;top:0;z-index:1;background:var(--bg-body,#f8f9fb);color:var(--text-muted,#6b7280);font-weight:600;text-align:left;padding:8px;border-bottom:1px solid var(--border-color,#e3e6ef);white-space:nowrap}" +
        ".snl-bang td{padding:6px 8px;border-bottom:1px solid var(--border-color,#eef0f4);vertical-align:middle}" +
        ".snl-bang tr.chon td{background:color-mix(in srgb,var(--primary-color,#4B69BD) 7%,transparent)}.snl-bang tr.van td:first-child{box-shadow:inset 3px 0 0 var(--color-warning-text,#d97706)}" +
        ".snl-bang .ck{width:40px;text-align:center}.snl-bang input[type=checkbox]{width:18px;height:18px;cursor:pointer}" +
        ".snl-ten{display:flex;align-items:center;gap:8px;min-width:200px}.snl-ten b{font-weight:600}.snl-ten small{display:block;color:var(--text-muted,#6b7280);font-size:12px}" +
        ".snl-lh{display:flex;flex-direction:column;gap:2px;font-variant-numeric:tabular-nums;min-width:120px}.snl-lh .thieu{color:var(--color-warning-text,#b45309);border:0;background:none;padding:0;cursor:pointer;text-align:left;font-size:12.5px}" +
        ".snl-lh button.so{border:0;background:none;padding:0;cursor:pointer;color:inherit;text-align:left}" +
        ".snl-viec{max-width:260px;font-size:12.5px}.snl-trong{color:var(--text-muted,#9ca3af)}.snl-chip{display:inline-block;padding:1px 8px;border-radius:999px;background:var(--bg-body,#f3f4f6);font-size:12px;white-space:nowrap}" +
        ".snl-chip.canh{background:var(--color-warning-bg,#fff7ed);color:var(--color-warning-text,#b45309)}" +
        ".snl-rong{padding:60px 10px;text-align:center;color:var(--text-muted,#6b7280)}" +
        ".snl-trang{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:8px;font-size:13px;color:var(--text-muted,#6b7280)}" +
        ".snl-trang .p{display:flex;gap:6px;align-items:center}" +
        ".snl-hl{position:sticky;bottom:0;z-index:5;display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:8px 10px;border:1px solid var(--primary-color,#4B69BD);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card,#fff);box-shadow:0 6px 20px rgba(0,0,0,.12)}" +
        ".snl-hl[hidden]{display:none}.snl-hl .dem{font-weight:600;margin-right:auto}" +
        ".snl-nen{position:fixed;inset:0;z-index:10050;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:10px}" +
        ".snl-hop{background:var(--bg-card,#fff);color:var(--text-color,#333);border-radius:var(--sb-bo-khung,10px);width:min(560px,100%);max-height:92vh;display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
        ".snl-hop.rong{width:min(980px,100%)}" +
        ".snl-hop .d{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e3e6ef)}.snl-hop .d b{flex:1;font-size:15px}" +
        ".snl-hop .x{border:0;background:none;font-size:18px;min-width:41px;min-height:41px;cursor:pointer;color:var(--text-muted,#6b7280)}" +
        ".snl-hop .n{padding:12px 14px;overflow:auto;display:flex;flex-direction:column;gap:10px}.snl-hop .c{display:flex;justify-content:flex-end;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#e3e6ef)}" +
        ".snl-hop label.o{display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--text-muted,#6b7280)}.snl-hop .h2{display:grid;grid-template-columns:1fr 1fr;gap:8px}" +
        ".snl-hop .ds{max-height:46vh;overflow:auto;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px)}" +
        ".snl-hop .ds label{display:flex;align-items:center;gap:8px;min-height:41px;padding:4px 10px;border-bottom:1px solid var(--border-color,#f0f1f5);cursor:pointer}.snl-hop .ds small{color:var(--text-muted,#6b7280)}" +
        ".snl-hop textarea{min-height:160px;font-family:inherit}.snl-goiy{font-size:12.5px;color:var(--text-muted,#6b7280)}" +
        ".snl-kq{font-size:12px;padding:1px 8px;border-radius:999px;white-space:nowrap}.snl-kq.MOI{background:var(--color-success-bg,#ecfdf5);color:var(--color-success-text,#047857)}" +
        ".snl-kq.HOSO{background:color-mix(in srgb,var(--primary-color,#4B69BD) 10%,transparent);color:var(--primary-color,#4B69BD)}.snl-kq.DACO{background:var(--bg-body,#f3f4f6);color:var(--text-muted,#6b7280)}" +
        ".snl-kq.LOI{background:var(--color-danger-bg,#fef2f2);color:var(--color-danger-text,#b91c1c)}" +
        /* 16/12/2026 giao chấm thay bằng QR */
        ".snl-ct{display:inline-flex;align-items:center;justify-content:center;gap:5px;flex:0 0 auto;height:41px;padding:0 9px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--primary-color,#4B69BD);font-size:13px;font-weight:600;cursor:pointer;white-space:nowrap}" +
        ".snl-ten>div{flex:1 1 130px;min-width:130px}.snl-bang .snl-ten{min-width:330px}" +
        ".snl-ct i{font-size:15px}.snl-ct:hover,.snl-ct:focus-visible{border-color:var(--primary-color,#4B69BD)}.snl-ct.on{border-color:var(--primary-color,#4B69BD);background:color-mix(in srgb,var(--primary-color,#4B69BD) 12%,var(--bg-card,#fff))}" +
        ".snl-ct.ngung{border-color:var(--color-warning-text,#b45309);color:var(--color-warning-text,#b45309)}.snl-ct[disabled]{opacity:.55;cursor:wait}" +
        ".snl-cton{color:var(--primary-color,#4B69BD)!important;font-weight:600}.snl-cton.ngung{color:var(--color-warning-text,#b45309)!important}" +
        ".snl-ctds{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:10px}.snl-ctds>div{border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-khung,10px);padding:10px;display:flex;flex-direction:column;align-items:center;gap:8px;text-align:center}" +
        ".snl-ctqr{background:#fff;padding:10px;border-radius:8px;width:180px;height:180px}.snl-cthang{display:flex;flex-wrap:wrap;gap:8px;justify-content:center;align-items:center}" +
        ".snl-toast{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);z-index:10060;display:flex;align-items:center;gap:12px;padding:10px 14px;border-radius:var(--sb-bo-khung,10px);background:#1f2937;color:#fff;box-shadow:0 10px 30px rgba(0,0,0,.3);font-size:14px;max-width:calc(100% - 20px)}" +
        ".snl-toast button{border:0;background:none;color:#93c5fd;font-weight:600;cursor:pointer;min-height:36px}" +
        "@media (max-width:767.98px){.snl{padding:0}.snl-than{flex-direction:column}.snl-to{width:auto;flex:0 0 auto;flex-direction:row;border-right:0;border-bottom:1px solid var(--border-color,#e3e6ef);padding:0 0 6px;overflow-x:auto;max-height:none}" +
        ".snl-to .tt{display:none}.snl-to-i{width:auto;flex:0 0 auto}.snl-to-i small{display:none}.snl-bang .an-dt{display:none}.snl-hl .snl-nut span{display:none}.snl-hop .h2{grid-template-columns:1fr}}";

    function esc(v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(n) { return (+n || 0).toLocaleString("vi-VN"); }
    function ngay(d) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(d || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(m); else alert(m); } else if (w.showSuccessNotify) showSuccessNotify(m); }
    function api(lenh, ts, duong) {
        return $.ajax({ url: "/NhanSuDuAn/" + (duong || "NhanLucApi") + "/" + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(ts || {}), global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.").promise(); },
                  function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Lỗi kết nối máy chủ.").promise(); });
    }

    /* hộp thoại chung: ✕ / Esc / bấm nền đều đóng */
    function hop(tieuDe, noiDung, nutOk, rong) {
        var nen = document.createElement("div"); nen.className = "snl-nen";
        nen.innerHTML = "<div class='snl-hop" + (rong ? " rong" : "") + "' role='dialog' aria-modal='true' aria-label='" + esc(tieuDe) + "'><div class='d'><b>" + esc(tieuDe) + "</b>" +
            "<button type='button' class='x' data-x aria-label='Đóng' title='Đóng (Esc)'>✕</button></div><div class='n'>" + noiDung + "</div>" +
            "<div class='c'><button type='button' class='snl-nut' data-x>Đóng</button>" + (nutOk ? "<button type='button' class='snl-nut chinh' data-ok>" + nutOk + "</button>" : "") + "</div></div>";
        document.body.appendChild(nen);
        function dong() { document.removeEventListener("keydown", phim, true); nen.remove(); }
        function phim(e) { if (e.key === "Escape" && !document.querySelector(".ccs-lh") && Array.prototype.slice.call(document.querySelectorAll(".snl-nen")).pop() === nen) { e.stopPropagation(); e.preventDefault(); dong(); } }
        document.addEventListener("keydown", phim, true);
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) dong(); });
        nen.querySelectorAll("[data-x]").forEach(function (b) { b.onclick = dong; });
        return { el: nen, n: nen.querySelector(".n"), ok: nen.querySelector("[data-ok]"), dong: dong };
    }
    /* thông báo kèm «Hoàn tác» (phục hồi theo lần) */
    function toast(m, hoanTac) {
        var c = document.querySelector(".snl-toast"); if (c) c.remove();
        var t = document.createElement("div"); t.className = "snl-toast"; t.setAttribute("role", "status");
        t.innerHTML = "<span>" + esc(m) + "</span>" + (hoanTac ? "<button type='button' data-h>Hoàn tác</button>" : "") + "<button type='button' data-x aria-label='Đóng'>✕</button>";
        document.body.appendChild(t);
        var hen = setTimeout(function () { t.remove(); }, 12000);
        t.querySelector("[data-x]").onclick = function () { clearTimeout(hen); t.remove(); };
        if (hoanTac) t.querySelector("[data-h]").onclick = function () { clearTimeout(hen); t.remove(); hoanTac(); };
    }

    /* 16/12/2026 — GIAO NGƯỜI LAO ĐỘNG CHẤM THAY BẰNG MÃ QR CÁ NHÂN (dbo.sp_CL_CHAMTHAY): người được giao không cần tài khoản, quét mã của mình,
       xác nhận SĐT + 4 số cuối CCCD rồi điểm danh / nhập sản lượng cho tổ mình (chưa có tổ: cả dự án). Nút hiện theo chức năng «Giao chấm thay bằng QR» admin phân. */
    function apiCt(lenh, ts) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamThayApi/" + lenh, type: "POST", contentType: "application/json", data: JSON.stringify(ts || {}), global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.").promise(); },
                  function (x) { return $.Deferred().reject(x && x.status === 401 ? "Hết phiên đăng nhập." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function tenToCt(t) { t = t || ""; return /^tổ /i.test(t) ? t : "Tổ " + t; }   // tên tổ đã có chữ «Tổ» thì không ghi hai lần
    function urlCt(x) { return location.origin + "/ChamCongNhanVien/Qr?t=" + x.Token; }
    function qrCanvas(x, co) {   // vẽ mã ra canvas rời
        var o = document.createElement("div"); o.style.cssText = "position:absolute;left:-9999px"; document.body.appendChild(o);
        $(o).kendoQRCode({ value: urlCt(x), errorCorrection: "M", size: co, padding: 0, renderAs: "canvas", border: { width: 0 } });
        var c = o.querySelector("canvas"), v = document.createElement("canvas"); v.width = v.height = co; if (c) v.getContext("2d").drawImage(c, 0, 0, co, co);
        try { $(o).data("kendoQRCode").destroy(); } catch (e) { } o.remove(); return v;
    }
    function anhCt(x, da) {   // ảnh 600×800 để gửi / in
        var c = document.createElement("canvas"), g = c.getContext("2d"); c.width = 600; c.height = 800;
        g.fillStyle = "#fff"; g.fillRect(0, 0, 600, 800); g.textAlign = "center"; g.fillStyle = "#555"; g.font = "bold 24px Arial"; g.fillText("Mã chấm công · được chấm thay", 300, 50, 560);
        g.drawImage(qrCanvas(x, 440), 80, 80); g.fillStyle = "#222"; g.font = "bold 34px Arial"; g.fillText(x.HoTen, 300, 580, 560);
        g.fillStyle = "#444"; g.font = "22px Arial"; g.fillText(da.TenDuAn || "", 300, 620, 560); g.fillText(x.ToanDuAn ? "Chấm cho cả dự án" : "Chấm cho: " + tenToCt(x.TenTo), 300, 655, 560);
        g.fillStyle = "#777"; g.font = "18px Arial"; g.fillText("Quét bằng camera điện thoại, chọn «Chấm thay»", 300, 705, 560); g.fillText("Mã cá nhân, không cho người khác mượn" + (x.HetHan ? " · dùng đến hết " + ngay(x.HetHan) : ""), 300, 735, 560);
        return c;
    }
    function tenTep(x) { return "ma-cham-thay-" + String(x.HoTen || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").replace(/[^a-zA-Z0-9]+/g, "-") + ".png"; }
    function luuAnh(x, da) { var a = document.createElement("a"); a.href = anhCt(x, da).toDataURL("image/png"); a.download = tenTep(x); document.body.appendChild(a); a.click(); a.remove(); }
    function guiAnh(x, da) {   // điện thoại: bảng chia sẻ (Zalo…); máy tính: chép đường dẫn
        var chep = function () { (navigator.clipboard ? navigator.clipboard.writeText(urlCt(x)) : Promise.reject()).then(function () { toast("Đã chép đường dẫn mã của " + x.HoTen + ". Dán vào Zalo để gửi đúng người này."); }, function () { luuAnh(x, da); }); };
        anhCt(x, da).toBlob(function (b) {
            var f = null; try { f = new File([b], tenTep(x), { type: "image/png" }); } catch (e) { }
            if (f && navigator.canShare && navigator.canShare({ files: [f] }) && /Android|iPhone|iPad/i.test(navigator.userAgent)) navigator.share({ files: [f], title: "Mã chấm thay " + x.HoTen, text: urlCt(x) }).catch(function () { }); else chep();
        });
    }
    function inCt(ds, da) {
        var k = document.createElement("iframe"); k.style.cssText = "position:fixed;right:0;bottom:0;width:0;height:0;border:0"; document.body.appendChild(k);
        var t = k.contentDocument; t.open(); t.write("<style>@page{margin:10mm}body{margin:0;display:flex;flex-wrap:wrap;gap:6mm}img{width:85mm;border:1px dashed #999;page-break-inside:avoid}</style>" + ds.map(function (x) { return "<img src='" + anhCt(x, da).toDataURL("image/png") + "'>"; }).join("")); t.close();
        setTimeout(function () { k.contentWindow.focus(); k.contentWindow.print(); setTimeout(function () { k.remove(); }, 60000); }, 400);
    }

    /* 16/12/2026 — dùng chung cho /NhanSuDuAn và «Nhân sự (New)» / «Phân bổ (New)» (sb-phanviec-nhom.js).
       cx: da() = dự án · duoc() = được giao chấm thay · dangGiao(nhanSuId) · xong() = nạp lại màn sau khi giao / bỏ. */
    function napCss() { if (!document.getElementById("snl-css")) { var st = document.createElement("style"); st.id = "snl-css"; st.textContent = CSS; document.head.appendChild(st); } }
    function chamThay(cx) {
        napCss();
        function nutCt(r) {
            if (!cx.duoc()) return "";
            var c = r.ChamThay, ng = c && c.LyDoNgung;
            return "<button type='button' class='snl-ct" + (c ? (ng ? " ngung" : " on") : "") + "' data-ct='" + esc(r.NhanSuId) + "' aria-pressed='" + !!c + "' title='" + (c ? "Đang được giao chấm thay. Bấm để xem mã QR, đổi hạn hoặc bỏ" : "Giao " + esc(r.HoTen) + " chấm công, nhập sản lượng thay cho " + (r.TenTo ? esc(tenToCt(r.TenTo)) : r.TenTo === undefined ? "tổ mình (chưa có tổ: cả dự án)" : "cả dự án") + " bằng mã QR") + "'><i class='" + (c ? (ng ? "fas fa-exclamation-triangle" : "fas fa-user-check") : "far fa-user-plus") + "'></i>" + (c ? (ng ? "Ngưng" : "✓ Chấm thay") : "Chấm thay") + "</button>";
        }
        function nhanCt(r) {
            var c = r.ChamThay; if (!c) return "";
            return c.LyDoNgung ? "<small class='snl-cton ngung'>Chấm thay đang ngưng: " + esc(c.LyDoNgung) + "</small>" : "<small class='snl-cton'>Chấm thay cho " + (c.ToanDuAn ? "cả dự án" : esc(tenToCt(c.TenTo))) + (c.HetHan ? " · đến " + ngay(c.HetHan) : "") + "</small>";
        }
        function giaoCt(ids, han, nut) {
            if (nut) nut.disabled = true;
            return apiCt("giao", { DuAnId: cx.da(), NhanSuIds: ids, HetHan: han || null, DatHan: typeof han === "string" ? 1 : 0 }).then(function (r) { cx.xong(); return r; }, function (m) { if (nut) nut.disabled = false; bao(m, true); return $.Deferred().reject(m).promise(); });
        }
        function boCt(ids) {
            return apiCt("bo", { DuAnId: cx.da(), NhanSuIds: ids }).then(function (r) {
                cx.xong();
                toast(r.So ? "Đã bỏ quyền chấm thay của " + so(r.So) + " người. Mã QR hết tác dụng chấm thay ngay." : "Những người này chưa được giao chấm thay.");
            }, function (m) { bao(m, true); });
        }
        function hopCt(r, moi) {
            var ds = r.Ds || [], co = ds.filter(function (x) { return x.Token; });
            if (!co.length) { bao("Chưa ai trong số này được giao chấm thay.", true); return; }
            var h = hop((moi ? "Đã giao " : "") + "Chấm thay bằng QR · " + (co.length === 1 ? co[0].HoTen : so(co.length) + " người"),
                (r.BoQua ? "<div class='snl-chip canh' style='white-space:normal'>Bỏ qua " + so(r.BoQua) + " người đã nghỉ hoặc không còn trong dự án.</div>" : "") +
                "<div class='snl-goiy'>Gửi mã cho đúng người. Họ quét bằng điện thoại, xác nhận SĐT và 4 số cuối CCCD một lần, rồi điểm danh và nhập sản lượng cho tổ mình. Không cần tài khoản, không thấy tiền công. Mỗi lượt tự lưu lịch sử.</div>" +
                "<div class='snl-ctds'>" + co.map(function (x, i) {
                    var thieu = [x.ThieuSD ? "SĐT" : "", x.ThieuCC ? "CCCD" : ""].filter(Boolean).join(", ");
                    return "<div data-i='" + i + "'><div class='snl-ctqr'></div><div><b>" + esc(x.HoTen) + "</b><br><small class='snl-trong'>" + (x.ToanDuAn ? "Cả dự án" : esc(tenToCt(x.TenTo))) + " · giao bởi " + esc(x.TenGiao) + (x.HetHan ? " · đến " + ngay(x.HetHan) : " · không hạn") + "</small></div>" +
                        (x.LyDoNgung ? "<span class='snl-chip canh' style='white-space:normal'>Đang ngưng: " + esc(x.LyDoNgung) + "</span>" : "") +
                        (thieu ? "<button type='button' class='snl-nut' data-lh-da='" + esc(cx.da()) + "' data-lh-ns='" + esc(x.NhanSuId) + "' data-lh-ten='" + esc(x.HoTen) + "'><i class='fas fa-exclamation-triangle'></i>Thiếu " + thieu + " — bổ sung</button><small class='snl-trong'>Chưa đủ số thì người này chưa xác nhận được.</small>" : "") +
                        "<div class='snl-cthang'><button type='button' class='snl-nut' data-a='gui'><i class='fas fa-share-alt'></i>Gửi</button><button type='button' class='snl-nut' data-a='tai'><i class='fas fa-download'></i>Tải</button><button type='button' class='snl-nut' data-a='in'><i class='fas fa-print'></i>In</button>" +
                        (cx.duoc() ? "<button type='button' class='snl-nut do' data-a='bo'><i class='fas fa-user-times'></i>Bỏ</button>" : "") + "</div></div>";
                }).join("") + "</div>" +
                (cx.duoc() ? "<div class='snl-cthang' style='justify-content:flex-start'><label class='o' style='flex-direction:row;align-items:center;gap:8px'>Ngày hết hạn<input type='date' data-han min='" + new Date().toLocaleDateString("sv-SE") + "' value='" + esc(co.length === 1 ? co[0].HetHan || "" : "") + "'></label><button type='button' class='snl-nut' data-luuhan><i class='fas fa-check'></i>Lưu hạn</button><span class='snl-goiy'>Để trống là không hạn</span></div>" : "") +
                (co.length > 1 ? "<div><button type='button' class='snl-nut' data-intat><i class='fas fa-print'></i>In tất cả " + so(co.length) + " mã</button>" + (cx.duoc() ? " <button type='button' class='snl-nut do' data-botat><i class='fas fa-user-times'></i>Bỏ cả " + so(co.length) + " người</button>" : "") + "</div>" : ""), null, co.length > 1);
            co.forEach(function (x, i) { try { h.n.querySelector("[data-i='" + i + "'] .snl-ctqr").appendChild(qrCanvas(x, 160)); } catch (e) { } });
            h.n.addEventListener("click", function (e) {
                var b = e.target.closest("button"); if (!b) return;
                if (b.hasAttribute("data-intat")) return inCt(co, r);
                if (b.hasAttribute("data-botat")) { b.disabled = true; return boCt(co.map(function (x) { return x.NhanSuId; })).then(h.dong); }
                if (b.hasAttribute("data-luuhan")) {
                    var v = h.n.querySelector("[data-han]").value;
                    return giaoCt(co.map(function (x) { return x.NhanSuId; }), v, b).then(function (q) { h.dong(); toast(v ? "Đã đặt hạn đến hết " + ngay(v) + "." : "Đã đặt không hạn."); hopCt(q); });
                }
                var a = b.getAttribute("data-a"), x = a && co[+b.closest("[data-i]").getAttribute("data-i")];
                if (a === "gui") guiAnh(x, r); else if (a === "tai") luuAnh(x, r); else if (a === "in") inCt([x], r);
                else if (a === "bo") { b.disabled = true; boCt([x.NhanSuId]).then(function () { if (co.length === 1) h.dong(); else b.closest("[data-i]").remove(); }); }
            });
            // bổ sung SĐT / CCCD xong → vẽ lại đúng tình trạng
            var lh = function () { if (!document.body.contains(h.el)) { document.removeEventListener("sb:lienhe", lh); return; } document.removeEventListener("sb:lienhe", lh); apiCt("ct", { DuAnId: cx.da(), NhanSuIds: co.map(function (x) { return x.NhanSuId; }) }).then(function (q) { h.dong(); hopCt(q); }); };
            document.addEventListener("sb:lienhe", lh);
        }
        function moCt(id, nut) {
            if (!cx.dangGiao(id)) return giaoCt([id], null, nut).then(function (q) { hopCt(q, true); });
            nut.disabled = true;
            apiCt("ct", { DuAnId: cx.da(), NhanSuIds: [id] }).then(function (q) { hopCt(q); }, function (m) { bao(m, true); }).always(function () { nut.disabled = false; });
        }
        var LOAI_CT = { VAO: "Vào ca", RA: "Ra ca" };
        function hopCtLs() {
            var nay = new Date(), tu = new Date(nay.getTime() - 6 * 864e5), iso = function (x) { return x.toLocaleDateString("sv-SE"); }, dl = null;
            var h = hop("Lịch sử chấm thay", "<div class='snl-cc'><label class='o' style='flex-direction:row;align-items:center'>Từ<input type='date' data-tu value='" + iso(tu) + "'></label><label class='o' style='flex-direction:row;align-items:center'>Đến<input type='date' data-den value='" + iso(nay) + "'></label><input type='search' data-loc-ls placeholder='Tìm người chấm, người được chấm…' aria-label='Tìm trong lịch sử' style='min-width:180px'><button type='button' class='snl-nut' data-ls-excel title='Tải lịch sử đang xem ra tệp Excel'><i class='fas fa-file-excel'></i><span>Xuất Excel</span></button></div>" +
                "<div class='snl-bo' data-kq style='min-height:300px'><div class='snl-rong'>Đang tải…</div></div><div><b>Các lần giao / bỏ quyền</b></div><div class='snl-bo' data-gi style='min-height:0;flex:0 0 auto;max-height:220px'></div>", null, true);
            function bd(s) { return String(s || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/gi, "d").toLowerCase(); }
            function may(u) { u = u || ""; var m = /iPhone|iPad|Android[^;)]*|Windows|Macintosh/.exec(u), md = /Android[^;]*;\s*([^;)]+?)(?:\s+Build|\)|;)/.exec(u); return md ? md[1] : m ? m[0].replace("Macintosh", "Máy Mac") : u.slice(0, 40); }
            function gio(s) { return s ? ngay(s) + " " + s.slice(11, 16) : ""; }
            function ve() {
                var t = bd(h.n.querySelector("[data-loc-ls]").value), ds = dl.Luot.filter(function (x) { return !t || bd(x.NguoiThay + " " + x.ChoAi + " " + x.NoiDung).indexOf(t) >= 0; });
                h.n.querySelector("[data-kq]").innerHTML = ds.length ? "<table class='snl-bang'><thead><tr><th>Lúc</th><th>Người chấm</th><th>Chấm cho</th><th>Ngày công</th><th>Nội dung</th><th>Máy</th></tr></thead><tbody>" + ds.map(function (x) {
                    var ok = x.KetQua === "OK";
                    return "<tr><td style='white-space:nowrap'>" + gio(x.ThoiGian) + "</td><td>" + esc(String(x.NguoiThay || "").replace(" (quét mã)", "")) + "</td><td>" + esc(x.ChoAi || "(không thuộc dự án)") + "</td><td>" + ngay(x.Ngay) + "</td>" +
                        "<td style='min-width:260px'>" + (ok ? "" : "<span class='snl-kq LOI'>Không ghi</span> ") + (LOAI_CT[x.Loai] ? LOAI_CT[x.Loai] + ": " : "") + esc(x.NoiDung) + (x.CanhBao ? "<br><span class='snl-chip canh' style='white-space:normal'>" + esc(x.CanhBao) + "</span>" : "") + (x.ThietBiLech ? " <span class='snl-chip canh'>Khác máy đã xác nhận</span>" : "") + "</td>" +
                        "<td title='" + esc(x.ThietBi) + "'>" + esc(may(x.ThietBi)) + "<br><small class='snl-trong'>" + esc(x.IP || "") + "</small></td></tr>";
                }).join("") + "</tbody></table>" + (dl.Luot.length >= 500 ? "<div class='snl-goiy' style='padding:8px'>Chỉ hiện 500 lượt mới nhất. Thu hẹp ngày để xem hết.</div>" : "") : "<div class='snl-rong'>Không có lượt chấm thay nào</div>";
            }
            function tai() {
                apiCt("ls", { DuAnId: cx.da(), Tu: h.n.querySelector("[data-tu]").value || null, Den: h.n.querySelector("[data-den]").value || null }).then(function (r) {
                    dl = r; ve();
                    h.n.querySelector("[data-gi]").innerHTML = r.Giao.length ? "<table class='snl-bang'><thead><tr><th>Người được giao</th><th>Phạm vi</th><th>Giao</th><th>Hạn</th><th>Tình trạng</th></tr></thead><tbody>" + r.Giao.map(function (x) {
                        return "<tr><td>" + esc(x.HoTen) + "</td><td>" + (x.ToanDuAn ? "Cả dự án" : esc(tenToCt(x.TenTo || "(đã xoá)"))) + "</td><td>" + esc(x.NguoiGiao) + " · " + gio(x.NgayGiao) + "</td><td>" + (ngay(x.HetHan) || "Không hạn") + "</td><td>" + (x.TrangThai ? "Đang giao" : "Đã bỏ · " + esc(x.NguoiBo) + " · " + gio(x.NgayBo) + (x.LyDoBo ? " · " + esc(x.LyDoBo) : "")) + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<div class='snl-rong' style='padding:20px'>Chưa giao lần nào</div>";
                }, function (m) { h.n.querySelector("[data-kq]").innerHTML = "<div class='snl-rong'>" + esc(m) + "</div>"; });
            }
            $(h.n).on("change", "[data-tu],[data-den]", tai); h.n.querySelector("[data-loc-ls]").oninput = function () { if (dl) ve(); };
            /* 16/12: xuất đúng các lượt đang lọc + các lần giao / bỏ quyền ra Excel (cùng nguồn lệnh «ls») */
            h.n.querySelector("[data-ls-excel]").onclick = function () {
                if (!dl) return;
                var t = bd(h.n.querySelector("[data-loc-ls]").value), ds = dl.Luot.filter(function (x) { return !t || bd(x.NguoiThay + " " + x.ChoAi + " " + x.NoiDung).indexOf(t) >= 0; });
                var o = function (a) { return { cells: a.map(function (v) { return { value: v == null ? "" : v }; }) }; }, tde = function (a) { return { cells: a.map(function (v) { return { value: v, bold: true, background: "#eeeeee" }; }) }; };
                var r1 = [tde(["Lúc", "Người chấm", "Chấm cho", "Ngày công", "Loại", "Nội dung", "Kết quả", "Cảnh báo", "Máy", "IP"])].concat(ds.map(function (x) {
                    return o([gio(x.ThoiGian), String(x.NguoiThay || "").replace(" (quét mã)", ""), x.ChoAi || "(không thuộc dự án)", ngay(x.Ngay), LOAI_CT[x.Loai] || "", x.NoiDung, x.KetQua === "OK" ? "Đã ghi" : "Không ghi", (x.CanhBao || "") + (x.ThietBiLech ? " · Khác máy đã xác nhận" : ""), may(x.ThietBi), x.IP || ""]);
                }));
                var r2 = [tde(["Người được giao", "Phạm vi", "Người giao", "Lúc giao", "Hạn", "Tình trạng", "Người bỏ", "Lúc bỏ", "Lý do bỏ"])].concat((dl.Giao || []).map(function (x) {
                    return o([x.HoTen, x.ToanDuAn ? "Cả dự án" : tenToCt(x.TenTo || "(đã xoá)"), x.NguoiGiao, gio(x.NgayGiao), ngay(x.HetHan) || "Không hạn", x.TrangThai ? "Đang giao" : "Đã bỏ", x.NguoiBo || "", gio(x.NgayBo), x.LyDoBo || ""]);
                }));
                var tu = h.n.querySelector("[data-tu]").value || "", den = h.n.querySelector("[data-den]").value || "";
                var wb = new kendo.ooxml.Workbook({ sheets: [
                    { title: "Luot cham thay", columns: [120, 150, 150, 80, 60, 360, 70, 220, 110, 100].map(function (w) { return { width: w }; }), rows: r1, frozenRows: 1 },
                    { title: "Giao - bo quyen", columns: [150, 100, 120, 120, 80, 80, 120, 120, 200].map(function (w) { return { width: w }; }), rows: r2, frozenRows: 1 }] });
                kendo.saveAs({ dataURI: wb.toDataURL(), fileName: "LichSuChamThay_" + tu + "_" + den + ".xlsx" });
            };
            tai();
        }
        return { nut: nutCt, nhan: nhanCt, giao: giaoCt, bo: boCt, hop: hopCt, mo: moCt, lichSu: hopCtLs };
    }

    function gan(host, opt) {
        opt = opt || {};
        napCss();
        var Q = { them: !!opt.coThem, xoa: !!opt.coXoa };
        var S = { da: "", tq: null, to: "", loc: "", tim: "", trang: 1, co: +(localStorage.getItem("snl.co") || 50) || 50, sap: "to", dong: [], tong: 0, chon: {}, tatCa: false, cv: null };
        host.innerHTML = "<div class='snl'>" +
            "<div class='snl-dau' data-dau></div>" +
            "<div class='snl-than'><aside class='snl-to' data-to aria-label='Tổ trong dự án'></aside>" +
            "<div class='snl-chinh'><div class='snl-cc'>" +
            "<input type='search' data-tim placeholder='Tìm tên, mã, CCCD, SĐT (không dấu)…' aria-label='Tìm người lao động'>" +
            "<select data-sap aria-label='Sắp xếp' title='Sắp xếp'><option value='to'>Theo tổ</option><option value='ten'>Theo tên</option><option value='ma'>Theo mã</option><option value='moi'>Mới thêm</option></select>" +
            (Q.them ? "<button type='button' class='snl-nut' data-them-ct data-sb-cung='nl' title='Thêm người đã có hồ sơ trong công ty'><i class='fas fa-user-plus'></i><span>Thêm từ công ty</span></button>" +
                      "<button type='button' class='snl-nut' data-dan data-sb-cung='nl' title='Dán danh sách từ Excel: họ tên, CCCD, SĐT, tổ — xem trước rồi thêm một lần'><i class='fas fa-paste'></i><span>Dán danh sách</span></button>" : "") +
            "<button type='button' class='snl-nut' data-ls title='Lịch sử thao tác hàng loạt + phục hồi theo lần'><i class='fas fa-history'></i><span>Lịch sử</span></button>" +
            "<button type='button' class='snl-nut' data-ctls hidden title='Ai chấm thay cho ai, thay mặt quản lý nào, lúc nào, bằng máy nào'><i class='fas fa-user-clock'></i><span>Lịch sử chấm thay</span></button></div>" +
            "<div class='snl-tatca' data-tatca hidden></div>" +
            "<div class='snl-bo' data-bo></div>" +
            "<div class='snl-trang' data-trang></div></div></div>" +
            "<div class='snl-hl' data-hl hidden></div></div>";
        var $h = $(host), el = function (s) { return host.querySelector(s); };

        /* ---------- nạp ---------- */
        function napTq() {
            if (!S.da) return $.Deferred().resolve().promise();
            return api("tq", { DuAnId: S.da }).then(function (r) { S.tq = r || {}; veDau(); veTo(); el("[data-ctls]").hidden = !S.tq.DuocGiaoThay && !S.tq.ChamThay; if (S.dong.length) veBang(); }, function (m) { S.tq = null; el("[data-dau]").innerHTML = "<span class='snl-chip canh'>" + esc(m) + "</span>"; el("[data-to]").innerHTML = ""; });
        }
        var _hen = null, _lan = 0;
        function napDs() {
            if (!S.da) { el("[data-bo]").innerHTML = "<div class='snl-rong'><i class='fas fa-hand-point-left fa-2x mb-2'></i><br>Chọn dự án ở cột trái.</div>"; el("[data-trang]").innerHTML = ""; return; }
            var lan = ++_lan;
            el("[data-bo]").style.opacity = ".55";
            api("nl-ds", boLoc({ Trang: S.trang, CoTrang: S.co, Sap: S.sap })).then(function (r) {
                if (lan !== _lan) return;
                r = r || {}; S.dong = r.Dong || []; S.tong = r.Tong || 0; S.trang = r.Trang || 1; veBang(); veTrang();
            }, function (m) { if (lan !== _lan) return; S.dong = []; S.tong = 0; el("[data-bo]").innerHTML = "<div class='snl-rong'>" + esc(m) + "</div>"; el("[data-trang]").innerHTML = ""; })
                .always(function () { if (lan === _lan) el("[data-bo]").style.opacity = ""; });
        }
        function boLoc(x) { return $.extend({ DuAnId: S.da, ToId: S.to || null, Loc: S.loc || null, Tim: S.tim || null }, x || {}); }
        function napLai(giuTrang) { if (!giuTrang) S.trang = 1; boChon(); napTq(); napDs(); }

        /* ---------- vẽ ---------- */
        function veDau() {
            var t = S.tq || {}, c = function (loc, nhan, n, canh, tieuDe) {
                return "<button type='button' class='snl-so" + (canh && n ? " canh" : "") + (S.loc === loc ? " on" : "") + "' data-loc='" + loc + "'" + (loc && !n ? " hidden" : "") + " title='" + esc(tieuDe || "") + "'><b>" + so(n) + "</b>" + esc(nhan) + "</button>";
            };
            el("[data-dau]").innerHTML = c("", "người trong dự án", t.Tong, false, "Tất cả người lao động của dự án") +
                c("thieu", "thiếu CCCD / SĐT", t.Thieu, true, "Bấm để lọc — bổ sung ngay trên dòng") +
                c("chuaviec", "chưa giao việc", t.ChuaViec, true, "Chưa có việc thì không chấm sản lượng được") +
                c("chuanoi", "chưa có nơi làm việc", t.ChuaNoi, true, "Chưa có nơi làm việc") +
                c("moi", "mới 7 ngày", t.Moi, false, "Thêm vào dự án trong 7 ngày qua") +
                c("chamthay", "chấm thay QR", t.ChamThay, false, "Người được giao chấm công, nhập sản lượng thay cho người khác bằng mã QR. Bấm để lọc") +
                (t.ChuaVaoNhanLuc ? "<span class='snl-chip canh' title='Có trong Phân công dự án (đang hiệu lực) nhưng chưa vào nhân lực chấm công'><i class='fas fa-exclamation-triangle'></i> " + so(t.ChuaVaoNhanLuc) + " người ở Phân công dự án chưa vào nhân lực</span>" : "");
        }
        function veTo() {
            var t = S.tq || {}, ds = t.DsTo || [];
            var i = function (id, ten, n, v, phu, suaDuoc) {
                return "<div class='snl-to-i" + (S.to === id ? " on" : "") + "' data-to-id='" + esc(id) + "' role='button' tabindex='0'><span class='t'>" + esc(ten) + (phu ? "<small>" + esc(phu) + "</small>" : "") + "</span>" +
                    (v ? "<span class='v' title='Người có vấn đề (thiếu CCCD/SĐT, chưa việc, chưa nơi)'>⚠" + so(v) + "</span>" : "") + "<span class='n'>" + so(n) + "</span>" +
                    (suaDuoc && Q.them ? "<button type='button' class='sua' data-to-sua='" + esc(id) + "' title='Đổi tên, tổ trưởng, xoá tổ' aria-label='Sửa tổ " + esc(ten) + "'><i class='fal fa-pen'></i></button>" : "") + "</div>";
            };
            el("[data-to]").innerHTML = "<div class='tt'>Tổ <span>" + (Q.them ? "<button type='button' class='snl-nut' style='min-height:32px;padding:2px 8px' data-to-moi title='Thêm tổ'><i class='fas fa-plus'></i></button>" : "") + "</span></div>" +
                i("", "Tất cả", t.Tong) + ds.map(function (o) { return i(o.Id, o.TenTo, o.SoNguoi, o.SoVanDe, o.ToTruong ? "Tổ trưởng: " + o.ToTruong : "", true); }).join("") +
                (t.ChuaTo || !ds.length ? i("chua", "Chưa có tổ", t.ChuaTo) : "") +
                (!ds.length && Q.them ? "<div class='snl-goiy' style='padding:4px'>Chia tổ để chấm công / theo dõi theo tổ: bấm ＋ hoặc dán danh sách có cột Tổ.</div>" : "");
        }
        function veBang() {
            var bo = el("[data-bo]");
            if (!S.dong.length) { bo.innerHTML = "<div class='snl-rong'>Không có dữ liệu" + (S.tim || S.loc || S.to ? " — thử bỏ bộ lọc" : "") + "</div>"; return; }
            var qr = function (r) { try { return w.SBChamNhanh && SBChamNhanh.qrNguoi ? SBChamNhanh.qrNguoi(r.NhanSuId, S.da) : ""; } catch (e) { return ""; } };
            var lh = function (r) {
                var nut = function (noi, lop) { return "<button type='button' class='" + lop + "' data-lh-da='" + esc(S.da) + "' data-lh-ns='" + esc(r.NhanSuId) + "' data-lh-ten='" + esc(r.HoTen) + "' title='Sửa CCCD · SĐT'>" + noi + "</button>"; };
                var cc = r.ThieuCC ? nut("<i class='fas fa-exclamation-triangle'></i> " + (r.CCCD ? "CCCD sai" : "Thiếu CCCD"), "thieu") : nut(esc(r.CCCD), "so");
                var sd = r.ThieuSD ? nut("<i class='fas fa-exclamation-triangle'></i> " + (r.SDT ? "SĐT sai" : "Thiếu SĐT"), "thieu") : nut(esc(r.SDT), "so");
                return "<div class='snl-lh'>" + cc + sd + "</div>";
            };
            bo.innerHTML = "<table class='snl-bang'><thead><tr><th class='ck'><input type='checkbox' data-ck-trang aria-label='Chọn cả trang'></th><th>Người lao động</th><th>CCCD · SĐT</th><th>Tổ</th><th>Việc được giao</th><th class='an-dt'>Nơi làm việc</th><th class='an-dt'>Hệ số OT · CN</th><th class='an-dt'>Vào · công cuối</th></tr></thead><tbody>" +
                S.dong.map(function (r) {
                    var van = r.ThieuCC || r.ThieuSD || !r.SoViec || !r.SoNoi, c = !!S.chon[r.NclId] || S.tatCa;
                    return "<tr data-ncl='" + esc(r.NclId) + "' class='" + (c ? "chon " : "") + (van ? "van" : "") + "'><td class='ck'><input type='checkbox' data-ck " + (c ? "checked" : "") + " aria-label='Chọn " + esc(r.HoTen) + "'></td>" +
                        "<td><div class='snl-ten'>" + qr(r) + nutCt(r) + "<div><b>" + esc(r.HoTen) + "</b><small>" + esc(r.Ma || "") + "</small>" + nhanCt(r) + "</div></div></td>" +
                        "<td>" + lh(r) + "</td>" +
                        "<td>" + (r.TenTo ? "<span class='snl-chip'>" + esc(r.TenTo) + "</span>" : "<span class='snl-trong'>—</span>") + "</td>" +
                        "<td class='snl-viec'>" + (r.Viec ? esc(r.Viec) : "<span class='snl-chip canh'>Chưa giao việc</span>") + "</td>" +
                        "<td class='an-dt snl-viec'>" + (r.Noi ? esc(r.Noi) : "<span class='snl-chip canh'>Chưa có nơi</span>") + "</td>" +
                        "<td class='an-dt'>" + (r.HeSoOT != null ? so(r.HeSoOT) : "—") + " · " + (r.HeSoCN != null ? so(r.HeSoCN) : "—") + "</td>" +
                        "<td class='an-dt' style='white-space:nowrap'>" + ngay(r.CongDau || r.NgayVao) + (r.CongCuoi ? " → " + ngay(r.CongCuoi) : "<br><small class='snl-trong'>chưa có công</small>") + "</td></tr>";
                }).join("") + "</tbody></table>";
            capNhatCk();
        }
        function veTrang() {
            var soTrang = Math.max(1, Math.ceil(S.tong / S.co)), tu = S.tong ? (S.trang - 1) * S.co + 1 : 0, den = Math.min(S.tong, S.trang * S.co);
            el("[data-trang]").innerHTML = "<span>" + so(tu) + "–" + so(den) + " / " + so(S.tong) + " người</span><span class='p'>" +
                "<button type='button' class='snl-nut' data-tr='1' " + (S.trang <= 1 ? "disabled" : "") + " aria-label='Trang đầu'>«</button>" +
                "<button type='button' class='snl-nut' data-tr='" + (S.trang - 1) + "' " + (S.trang <= 1 ? "disabled" : "") + " aria-label='Trang trước'>‹</button>" +
                "<span>Trang " + S.trang + " / " + soTrang + "</span>" +
                "<button type='button' class='snl-nut' data-tr='" + (S.trang + 1) + "' " + (S.trang >= soTrang ? "disabled" : "") + " aria-label='Trang sau'>›</button>" +
                "<button type='button' class='snl-nut' data-tr='" + soTrang + "' " + (S.trang >= soTrang ? "disabled" : "") + " aria-label='Trang cuối'>»</button>" +
                "<select data-co aria-label='Số người mỗi trang'>" + [50, 100, 200].map(function (n) { return "<option value='" + n + "'" + (n === S.co ? " selected" : "") + ">" + n + " / trang</option>"; }).join("") + "</select></span>";
        }

        /* ---------- chọn ---------- */
        function soChon() { return S.tatCa ? S.tong : Object.keys(S.chon).length; }
        function boChon() { S.chon = {}; S.tatCa = false; capNhatCk(); }
        function capNhatCk() {
            var n = soChon(), trang = S.dong.length, tren = S.dong.filter(function (r) { return S.tatCa || S.chon[r.NclId]; }).length;
            var ck = el("[data-ck-trang]"); if (ck) { ck.checked = trang && tren === trang; ck.indeterminate = tren > 0 && tren < trang; }
            var tc = el("[data-tatca]");
            if (S.tatCa) { tc.hidden = false; tc.innerHTML = "Đã chọn <b>cả " + so(S.tong) + " người</b> theo bộ lọc hiện tại. <button type='button' data-tc-bo>Bỏ chọn</button>"; }
            else if (trang && tren === trang && S.tong > trang) { tc.hidden = false; tc.innerHTML = "Đã chọn " + so(tren) + " người trên trang này. <button type='button' data-tc>Chọn cả " + so(S.tong) + " người theo bộ lọc</button>"; }
            else tc.hidden = true;
            var hl = el("[data-hl]");
            var ct = S.tq && S.tq.DuocGiaoThay;
            if (!n || !(Q.them || ct)) { hl.hidden = true; return; }
            hl.hidden = false;
            hl.innerHTML = "<span class='dem'>Đã chọn " + so(n) + " người</span>" +
                (ct ? "<button type='button' class='snl-nut' data-hl-ct title='Giao chấm công, nhập sản lượng thay cho người khác bằng mã QR cá nhân'><i class='fas fa-user-check'></i><span>Giao chấm thay</span></button>" +
                      "<button type='button' class='snl-nut' data-hl-ctbo title='Bỏ quyền chấm thay'><i class='fas fa-user-times'></i><span>Bỏ chấm thay</span></button>" : "") +
                (Q.them ? "<button type='button' class='snl-nut' data-hl-to><i class='fas fa-users'></i><span>Chuyển tổ</span></button>" +
                "<button type='button' class='snl-nut' data-hl-viec><i class='fas fa-tasks'></i><span>Giao việc</span></button>" +
                "<button type='button' class='snl-nut' data-hl-noi><i class='fas fa-map-marker-alt'></i><span>Nơi làm việc</span></button>" +
                "<button type='button' class='snl-nut' data-hl-heso><i class='fas fa-percentage'></i><span>Hệ số OT · CN</span></button>" : "") +
                (Q.them && Q.xoa ? "<button type='button' class='snl-nut do' data-hl-bo><i class='fas fa-user-minus'></i><span>Bỏ khỏi dự án</span></button>" : "") +
                "<button type='button' class='snl-nut' data-hl-x title='Bỏ chọn' aria-label='Bỏ chọn'>✕</button>";
        }
        // tham số người được chọn cho lệnh hl
        function thamChon(x) { return $.extend(S.tatCa ? { TatCa: 1, BoLoc: { ToId: S.to || null, Loc: S.loc || null, Tim: S.tim || null } } : { NclIds: Object.keys(S.chon) }, { DuAnId: S.da }, x); }
        function nhanSuChon() {
            if (!S.tatCa) return $.Deferred().resolve(Object.keys(S.chon).map(function (k) { return S.chon[k]; })).promise();
            return api("nl-ids", boLoc()).then(function (r) { return (r && r.Ds || []).map(function (x) { return x.NhanSuId; }); });
        }

        /* ---------- giao chấm thay bằng QR (16/12/2026): phần dùng chung chamThay() ở trên ---------- */
        var CT = chamThay({
            da: function () { return S.da; }, duoc: function () { return !!(S.tq && S.tq.DuocGiaoThay); }, xong: function () { napLai(true); },
            dangGiao: function (id) { return S.dong.some(function (x) { return x.NhanSuId === id && x.ChamThay; }); }
        });
        var nutCt = CT.nut, nhanCt = CT.nhan, giaoCt = CT.giao, boCt = CT.bo, hopCt = CT.hop, moCt = CT.mo, hopCtLs = CT.lichSu;

        /* ---------- hàng loạt ---------- */
        function chayHl(ts, moTa) {
            var lenh = ts.Kieu === "bo" ? "hl" : "hl";
            return api(lenh, ts).then(function (r) {
                r = r || {};
                var m = moTa + ": " + so(r.So) + " người" + (r.BoQua ? " · bỏ qua " + so(r.BoQua) + " người đã có chấm công" : "") + ".";
                napLai(true);
                toast(r.So ? m : (r.BoQua ? "Không bỏ được — " + so(r.BoQua) + " người đã có chấm công ở dự án." : "Không có gì thay đổi."), r.LanId ? function () { phucHoi(r.LanId); } : null);
            }, function (m) { bao(m, true); });
        }
        function phucHoi(lanId, laPhanBo) {
            return api("phuchoi", { DuAnId: S.da, LanId: lanId }, laPhanBo ? "PhanBoApi" : null).then(function () { toast("Đã phục hồi."); napLai(true); }, function (m) { bao(m, true); });
        }
        function hopTo() {
            var ds = (S.tq && S.tq.DsTo) || [];
            var h = hop("Chuyển " + so(soChon()) + " người sang tổ", "<div class='ds'>" + ds.map(function (o, i) { return "<label><input type='radio' name='snlto' value='" + esc(o.Id) + "'" + (i === 0 ? " checked" : "") + "> " + esc(o.TenTo) + " <small>" + so(o.SoNguoi) + " người</small></label>"; }).join("") +
                "<label><input type='radio' name='snlto' value='__moi'" + (ds.length ? "" : " checked") + "> Tổ mới: <input type='text' data-ten placeholder='Tên tổ mới' maxlength='100' style='flex:1'></label>" +
                "<label><input type='radio' name='snlto' value=''> Bỏ tổ (không thuộc tổ nào)</label></div>", "<i class='fas fa-check'></i> Chuyển");
            h.n.querySelector("[data-ten]").addEventListener("focus", function () { h.n.querySelector("input[value=__moi]").checked = true; });
            h.ok.onclick = function () {
                var v = (h.n.querySelector("input[name=snlto]:checked") || {}).value, ten = h.n.querySelector("[data-ten]").value.trim();
                var tiep = function (toId) { h.dong(); chayHl(thamChon({ Kieu: "to", ToId: toId || null }), toId ? "Đã chuyển tổ" : "Đã bỏ tổ"); };
                if (v === "__moi") { if (!ten) { bao("Nhập tên tổ mới.", true); return; } api("to-luu", { DuAnId: S.da, TenTo: ten }).then(function (r) { tiep(r.Id); }, function (m) { bao(m, true); }); }
                else tiep(v);
            };
        }
        function hopViec() {
            var mo = function (cv) {
                var h = hop("Giao việc cho " + so(soChon()) + " người",
                    "<label class='o'>Công việc<select data-cv>" + cv.map(function (c) { return "<option value='" + esc(c.Id) + "' data-muc='" + esc(c.MucDuAn != null ? c.MucDuAn : (c.MucCongMin != null ? c.MucCongMin : "")) + "'>" + esc(c.TenGoi) + (c.SoNguoi ? " · " + so(c.SoNguoi) + " người đang làm" : "") + "</option>"; }).join("") + "</select></label>" +
                    "<div class='h2'><label class='o'>Mức công (đồng)<input type='text' inputmode='numeric' data-muc></label><label class='o'>Áp dụng từ ngày<input type='date' data-ngay value='" + new Date().toISOString().slice(0, 10) + "'></label></div>" +
                    "<div class='h2'><label><input type='radio' name='snlgan' value='1' checked> Giao việc này</label><label><input type='radio' name='snlgan' value='0'> Bỏ giao việc này</label></div>" +
                    "<div class='snl-goiy'>Ghi qua «Phân bổ nhanh» (có lịch sử, phục hồi theo lần). Mức công gợi ý = mức dự án hay dùng.</div>", "<i class='fas fa-check'></i> Lưu");
                var sel = h.n.querySelector("[data-cv]"), muc = h.n.querySelector("[data-muc]");
                var datMuc = function () { var o = sel.options[sel.selectedIndex]; muc.value = o ? (o.getAttribute("data-muc") || "") : ""; };
                sel.onchange = datMuc; datMuc();
                h.ok.onclick = function () {
                    var gan = (h.n.querySelector("input[name=snlgan]:checked") || {}).value === "1", m = parseFloat(String(muc.value).replace(/[.\s]/g, "").replace(",", "."));
                    if (gan && !(m >= 0)) { bao("Nhập mức công.", true); return; }
                    var ng = h.n.querySelector("[data-ngay]").value || null; h.ok.disabled = true;
                    nhanSuChon().then(function (ids) {
                        var thay = ids.map(function (id) { return { NhanSuId: id, CongViecId: sel.value, Gan: gan ? 1 : 0, MucCong: gan ? m : null, NgayApDung: ng }; });
                        return api("luu", { DuAnId: S.da, NgayApDung: ng, Thay: thay }, "PhanBoApi");
                    }).then(function (r) {
                        h.dong(); napLai(true); S.cv = null;
                        toast((gan ? "Đã giao việc: " + so(r && r.SoGiao) + " mới, " + so(r && r.SoDoi) + " đổi mức" : "Đã bỏ giao: " + so(r && r.SoBo)) + ".", r && r.LanId ? function () { phucHoi(r.LanId, true); } : null);
                    }, function (m2) { h.ok.disabled = false; bao(m2, true); });
                };
            };
            if (S.cv) mo(S.cv); else api("cv-ds", { DuAnId: S.da }).then(function (r) { S.cv = r || []; mo(S.cv); }, function (m) { bao(m, true); });
        }
        function hopNoi() {
            $.ajax({ url: "/NoiLamViecChinhLy/GetList_Combobox", dataType: "json", global: false }).then(function (l) {
                var duAn = {}; ((S.tq && S.tq.NoiDuAn) || []).forEach(function (x) { duAn[String(x.Id).toLowerCase()] = 1; });
                l = (l || []).slice().sort(function (a, b) { return (duAn[String(b.Value).toLowerCase()] || 0) - (duAn[String(a.Value).toLowerCase()] || 0); });
                var h = hop("Nơi làm việc cho " + so(soChon()) + " người",
                    "<label class='o'>Nơi làm việc<select data-noi>" + l.map(function (x) { return "<option value='" + esc(x.Value) + "'>" + esc(x.Text) + (duAn[String(x.Value).toLowerCase()] ? " · đang dùng ở dự án" : "") + "</option>"; }).join("") + "</select></label>" +
                    "<label><input type='checkbox' data-thay> Thay nơi cũ (bỏ các nơi khác của những người này)</label>", "<i class='fas fa-check'></i> Lưu");
                h.ok.onclick = function () { var v = h.n.querySelector("[data-noi]").value; if (!v) return; h.dong(); chayHl(thamChon({ Kieu: "noi", NoiLamViecId: v, ThayNoi: h.n.querySelector("[data-thay]").checked ? 1 : 0 }), "Đã gán nơi làm việc"); };
            }, function () { bao("Không tải được danh mục nơi làm việc.", true); });
        }
        function hopHeSo() {
            var h = hop("Hệ số OT · CN cho " + so(soChon()) + " người",
                "<div class='h2'><label class='o'>Hệ số OT (tăng ca)<input type='text' inputmode='decimal' data-ot placeholder='vd 1,5'></label><label class='o'>Hệ số CN (chủ nhật / lễ)<input type='text' inputmode='decimal' data-cn placeholder='vd 2'></label></div>" +
                "<div class='snl-goiy'>Từ 1 đến 5. Để trống ô nào thì giữ nguyên ô đó.</div>", "<i class='fas fa-check'></i> Lưu");
            h.ok.onclick = function () {
                var f = function (s) { var v = String(h.n.querySelector(s).value || "").trim().replace(",", "."); return v === "" ? null : parseFloat(v); };
                var ot = f("[data-ot]"), cn = f("[data-cn]");
                if (ot == null && cn == null) { bao("Nhập ít nhất một hệ số.", true); return; }
                if ((ot != null && !(ot >= 1 && ot <= 5)) || (cn != null && !(cn >= 1 && cn <= 5))) { bao("Hệ số phải từ 1 đến 5.", true); return; }
                h.dong(); chayHl(thamChon({ Kieu: "heso", HeSoOT: ot, HeSoCN: cn }), "Đã lưu hệ số");
            };
        }
        function hopBo() {
            var h = hop("Bỏ " + so(soChon()) + " người khỏi dự án?", "<div>Chỉ bỏ người <b>chưa có chấm công</b> ở dự án; người đã có công giữ nguyên để bảng công / tiền công không mất người. Phục hồi được ở «Lịch sử».</div>", "<i class='fas fa-user-minus'></i> Bỏ khỏi dự án");
            h.ok.classList.remove("chinh"); h.ok.classList.add("do");
            h.ok.onclick = function () { h.dong(); chayHl(thamChon({ Kieu: "bo" }), "Đã bỏ khỏi dự án"); };
        }

        /* ---------- tổ ---------- */
        function hopSuaTo(id) {
            var o = (((S.tq && S.tq.DsTo) || []).filter(function (x) { return x.Id === id; })[0]) || null;
            var h = hop(o ? "Sửa tổ «" + o.TenTo + "»" : "Thêm tổ",
                "<label class='o'>Tên tổ<input type='text' data-ten maxlength='100' value='" + esc(o ? o.TenTo : "") + "'></label>" +
                (o ? "<label class='o'>Tổ trưởng<select data-tt><option value=''>— chưa chọn —</option></select></label>" : "") +
                (o ? "<button type='button' class='snl-nut do' data-xoa style='align-self:flex-start'><i class='fas fa-trash-alt'></i> Xoá tổ (người trong tổ chuyển về «Chưa có tổ»)</button>" : ""), "<i class='fas fa-check'></i> Lưu");
            var tt = h.n.querySelector("[data-tt]");
            if (o) api("nl-ds", { DuAnId: S.da, ToId: id, CoTrang: 500, Sap: "ten" }).then(function (r) {
                (r && r.Dong || []).forEach(function (x) { var op = document.createElement("option"); op.value = x.NhanSuId; op.textContent = x.HoTen + (x.Ma ? " · " + x.Ma : ""); if (o.ToTruongId && String(o.ToTruongId).toLowerCase() === String(x.NhanSuId).toLowerCase()) op.selected = true; tt.appendChild(op); });
            });
            setTimeout(function () { h.n.querySelector("[data-ten]").focus(); }, 30);
            h.ok.onclick = function () {
                var ten = h.n.querySelector("[data-ten]").value.trim(); if (!ten) { bao("Nhập tên tổ.", true); return; }
                api("to-luu", { DuAnId: S.da, Id: o ? o.Id : null, TenTo: ten, ToTruongId: tt && tt.value ? tt.value : null }).then(function () { h.dong(); toast("Đã lưu tổ."); napTq(); napDs(); }, function (m) { bao(m, true); });
            };
            var x = h.n.querySelector("[data-xoa]");
            if (x) x.onclick = function () {
                api("to-xoa", { DuAnId: S.da, Id: o.Id }).then(function (r) { h.dong(); if (S.to === o.Id) S.to = ""; napLai(); toast("Đã xoá tổ «" + o.TenTo + "».", function () { phucHoi(r.LanId); }); }, function (m) { bao(m, true); });
            };
        }

        /* ---------- thêm từ công ty ---------- */
        function hopThemCt() {
            var ds = (S.tq && S.tq.DsTo) || [], chon = {};
            var h = hop("Thêm người đã có hồ sơ vào dự án",
                "<input type='search' data-q placeholder='Gõ tên, mã, CCCD hoặc SĐT (ít nhất 2 ký tự)…' style='min-height:41px'>" +
                "<div class='ds' data-kq><div class='snl-goiy' style='padding:10px'>Gõ để tìm trong hồ sơ nhân sự công ty (chưa ở dự án này).</div></div>" +
                "<label class='o'>Vào tổ<select data-to><option value=''>— không xếp tổ —</option>" + ds.map(function (o) { return "<option value='" + esc(o.Id) + "'" + (S.to === o.Id ? " selected" : "") + ">" + esc(o.TenTo) + "</option>"; }).join("") + "</select></label>", "<i class='fas fa-user-plus'></i> Thêm");
            var q = h.n.querySelector("[data-q]"), kq = h.n.querySelector("[data-kq]"), hen = null, lan = 0;
            var capNut = function () { var n = Object.keys(chon).length; h.ok.disabled = !n; h.ok.innerHTML = "<i class='fas fa-user-plus'></i> Thêm" + (n ? " " + n + " người" : ""); };
            capNut();
            q.oninput = function () {
                clearTimeout(hen); hen = setTimeout(function () {
                    var t = q.value.trim(), l = ++lan; if (t.length < 2) return;
                    api("ns-tim", { DuAnId: S.da, Tim: t }).then(function (r) {
                        if (l !== lan) return; r = r || [];
                        kq.innerHTML = r.length ? r.map(function (x) {
                            return "<label><input type='checkbox' value='" + esc(x.NhanSuId) + "'" + (chon[x.NhanSuId] ? " checked" : "") + "> <span style='flex:1'>" + esc(x.HoTen) + " <small>" + esc([x.Ma, x.CCCD, x.SDT, x.PhongBan, x.DuAnGanNhat ? "dự án gần nhất " + x.DuAnGanNhat : ""].filter(Boolean).join(" · ")) + "</small></span></label>";
                        }).join("") : "<div class='snl-goiy' style='padding:10px'>Không tìm thấy. Người chưa có hồ sơ → dùng «Thêm người lao động» hoặc «Dán danh sách».</div>";
                    });
                }, 300);
            };
            kq.addEventListener("change", function (e) { var c = e.target; if (c.type !== "checkbox") return; if (c.checked) chon[c.value] = 1; else delete chon[c.value]; capNut(); });
            setTimeout(function () { q.focus(); }, 30);
            h.ok.onclick = function () {
                h.ok.disabled = true;
                api("them", { DuAnId: S.da, NhanSuIds: Object.keys(chon), ToId: h.n.querySelector("[data-to]").value || null }).then(function (r) {
                    h.dong(); napLai(); toast("Đã thêm " + so(r && r.So) + " người vào dự án.", r && r.LanId ? function () { phucHoi(r.LanId); } : null);
                }, function (m) { capNut(); bao(m, true); });
            };
        }

        /* ---------- dán danh sách ---------- */
        function tachDong(txt) {
            var dongs = String(txt || "").replace(/\r/g, "").split("\n").filter(function (x) { return x.trim(); });
            if (!dongs.length) return [];
            var tach = function (l) { return (l.indexOf("\t") >= 0 ? l.split("\t") : l.split(/;|,(?=\s*\D)/)).map(function (x) { return x.trim(); }); };
            var bd = function (s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/[đĐ]/g, "d").toLowerCase(); };
            var dau = tach(dongs[0]).map(bd), map = null;
            if (dau.some(function (x) { return /ho.*ten|^ten$/.test(x); })) {
                map = dau.map(function (x) { return /ho.*ten|^ten$/.test(x) ? "HoTen" : /cccd|cmnd|can cuoc/.test(x) ? "CCCD" : /dien thoai|sdt|so dt|phone/.test(x) ? "SDT" : /^to$|^to |nhom|doi/.test(x) ? "To" : /noi o|dia chi|que/.test(x) ? "NoiO" : ""; });
                dongs = dongs.slice(1);
            }
            return dongs.map(function (l) {
                var o = {}, c = tach(l);
                if (map) { c.forEach(function (v, i) { if (map[i] && v) o[map[i]] = v; }); return o; }
                var chu = [];
                c.forEach(function (v) {
                    var s = v.replace(/[\s.\-+]/g, "");
                    if (/^\d+$/.test(s) && (s.length === 12 || s.length === 9) && !o.CCCD) o.CCCD = s;
                    else if (/^(0|84)\d{9,10}$/.test(s) && !o.SDT) o.SDT = s;
                    else if (v && !/^\d+$/.test(s)) chu.push(v);
                });
                if (chu[0]) o.HoTen = chu[0]; if (chu[1]) o.To = chu[1]; if (chu[2]) o.NoiO = chu[2];
                return o;
            }).slice(0, 2000);
        }
        function hopDan() {
            var h = hop("Dán danh sách người lao động",
                "<div class='snl-goiy'>Chép từ Excel rồi dán vào ô dưới (mỗi dòng một người). Cột nhận tự động: <b>Họ tên</b>, CCCD (12 số), SĐT (10 số), <b>Tổ</b>, Nơi ở — có dòng tiêu đề thì theo tiêu đề. Tối đa 2.000 dòng / lần. Trùng CCCD / SĐT với hồ sơ sẵn có → dùng hồ sơ đó, không tạo trùng.</div>" +
                "<textarea data-txt placeholder='Nguyễn Văn A&#9;079123456789&#9;0901234567&#9;Tổ 1'></textarea><div data-xem></div>", "<i class='fas fa-eye'></i> Xem trước", true);
            var txt = h.n.querySelector("[data-txt]"), xem = h.n.querySelector("[data-xem]"), dong = null, daXem = false;
            txt.oninput = function () { daXem = false; h.ok.innerHTML = "<i class='fas fa-eye'></i> Xem trước"; };
            setTimeout(function () { txt.focus(); }, 30);
            h.ok.onclick = function () {
                if (!daXem) {
                    dong = tachDong(txt.value); if (!dong.length) { bao("Chưa có dòng nào.", true); return; }
                    h.ok.disabled = true;
                    api("dan-xem", { DuAnId: S.da, Dong: dong }).then(function (r) {
                        r = r || {}; daXem = true; h.ok.disabled = !(r.SoMoi + r.SoHoSo + r.SoDaCo);
                        var nhan = { MOI: "Hồ sơ mới", HOSO: "Hồ sơ sẵn có", DACO: "Đã ở dự án", LOI: "Lỗi — bỏ qua" };
                        xem.innerHTML = "<div class='snl-dau' style='margin:6px 0'><span class='snl-kq MOI'>" + so(r.SoMoi) + " hồ sơ mới</span><span class='snl-kq HOSO'>" + so(r.SoHoSo) + " hồ sơ sẵn có</span><span class='snl-kq DACO'>" + so(r.SoDaCo) + " đã ở dự án (chỉ xếp tổ)</span><span class='snl-kq LOI'>" + so(r.SoLoi) + " lỗi</span>" + (r.SoToMoi ? "<span class='snl-chip'>" + so(r.SoToMoi) + " tổ mới</span>" : "") + "</div>" +
                            "<div class='ds' style='max-height:38vh'><table class='snl-bang'><thead><tr><th>#</th><th>Họ tên</th><th>CCCD</th><th>SĐT</th><th>Tổ</th><th>Kết quả</th></tr></thead><tbody>" +
                            (r.Dong || []).map(function (d) { return "<tr><td>" + d.STT + "</td><td>" + esc(d.HoTen) + (d.TenCu && d.TenCu !== d.HoTen ? "<br><small>hồ sơ: " + esc(d.TenCu) + "</small>" : "") + "</td><td>" + esc(d.CCCD || "") + "</td><td>" + esc(d.SDT || "") + "</td><td>" + esc(d.TenTo || "") + (d.ToMoi ? " <small>(mới)</small>" : "") + "</td><td><span class='snl-kq " + d.KQ + "'>" + nhan[d.KQ] + "</span>" + (d.LyDo ? "<br><small>" + esc(d.LyDo) + "</small>" : "") + "</td></tr>"; }).join("") + "</tbody></table></div>";
                        h.ok.innerHTML = "<i class='fas fa-check'></i> Thêm " + so(r.SoMoi + r.SoHoSo) + " người" + (r.SoDaCo ? " + xếp tổ " + so(r.SoDaCo) : "");
                    }, function (m) { h.ok.disabled = false; bao(m, true); });
                    return;
                }
                h.ok.disabled = true; h.ok.innerHTML = "<i class='fas fa-spinner fa-spin'></i> Đang thêm…";
                api("dan-luu", { DuAnId: S.da, Dong: dong }).then(function (r) {
                    r = r || {}; h.dong(); napLai();
                    toast("Đã thêm " + so(r.SoMoi + r.SoHoSo) + " người" + (r.SoDaCo ? ", xếp tổ " + so(r.SoDaCo) : "") + (r.SoBoQua ? ", bỏ qua " + so(r.SoBoQua) + " dòng lỗi" : "") + ".", r.LanId ? function () { phucHoi(r.LanId); } : null);
                }, function (m) { h.ok.disabled = false; h.ok.innerHTML = "<i class='fas fa-check'></i> Thêm lại"; bao(m, true); });
            };
        }

        /* ---------- lịch sử ---------- */
        function hopLs() {
            var h = hop("Lịch sử thao tác nhân lực dự án", "<div data-ds>Đang tải…</div><div class='snl-goiy'>Giao / bỏ giao việc có lịch sử riêng ở tab «Phân bổ nhanh».</div>", null, true);
            var ve = function () {
                api("ls", { DuAnId: S.da }).then(function (r) {
                    r = r || [];
                    h.n.querySelector("[data-ds]").innerHTML = r.length ? "<div class='ds'><table class='snl-bang'><thead><tr><th>Lúc</th><th>Thao tác</th><th>Số người</th><th>Người làm</th><th></th></tr></thead><tbody>" +
                        r.map(function (x) { return "<tr><td style='white-space:nowrap'>" + esc(ngay(x.Ngay) + " " + String(x.Ngay || "").slice(11, 16)) + "</td><td>" + esc(x.MoTa || x.Kieu) + "</td><td>" + so(x.SoNguoi) + "</td><td>" + esc(x.Nguoi || "") + "</td><td>" +
                            (x.DaPhucHoi ? "<span class='snl-chip'>Đã phục hồi</span>" : (Q.them ? "<button type='button' class='snl-nut' data-ph='" + esc(x.LanId) + "'><i class='fas fa-undo'></i> Phục hồi</button>" : "")) + "</td></tr>"; }).join("") + "</tbody></table></div>"
                        : "<div class='snl-rong' style='padding:30px'>Chưa có thao tác nào.</div>";
                }, function (m) { h.n.querySelector("[data-ds]").textContent = m; });
            };
            ve();
            h.n.addEventListener("click", function (e) { var b = e.target.closest("[data-ph]"); if (!b) return; b.disabled = true; phucHoi(b.getAttribute("data-ph")).then(ve, ve); });
        }

        /* ---------- sự kiện ---------- */
        $h.on("click", "[data-loc]", function () { S.loc = this.getAttribute("data-loc"); veDau(); napLai(); });
        $h.on("click keydown", "[data-to-id]", function (e) {
            if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return;
            if (e.target.closest("[data-to-sua]")) return;
            S.to = this.getAttribute("data-to-id"); veTo(); napLai();
        });
        $h.on("click", "[data-to-sua]", function (e) { e.stopPropagation(); hopSuaTo(this.getAttribute("data-to-sua")); });
        $h.on("click", "[data-to-moi]", function () { hopSuaTo(null); });
        $h.on("input", "[data-tim]", function () { var v = this.value.trim(); clearTimeout(_hen); _hen = setTimeout(function () { if (v === S.tim) return; S.tim = v; napLai(); }, 350); });
        $h.on("change", "[data-sap]", function () { S.sap = this.value; napDs(); });
        $h.on("change", "[data-co]", function () { S.co = +this.value || 50; try { localStorage.setItem("snl.co", S.co); } catch (e) { } S.trang = 1; napDs(); });
        $h.on("click", "[data-tr]", function () { S.trang = +this.getAttribute("data-tr") || 1; napDs(); el("[data-bo]").scrollTop = 0; });
        $h.on("change", "[data-ck]", function () {
            var tr = this.closest("tr"), id = tr.getAttribute("data-ncl"), r = S.dong.filter(function (x) { return x.NclId === id; })[0];
            if (S.tatCa) { S.tatCa = false; S.dong.forEach(function (x) { S.chon[x.NclId] = x.NhanSuId; }); }
            if (this.checked) S.chon[id] = r ? r.NhanSuId : id; else delete S.chon[id];
            tr.classList.toggle("chon", this.checked); veLaiCk();
        });
        $h.on("change", "[data-ck-trang]", function () {
            var on = this.checked; if (!on) S.tatCa = false;
            S.dong.forEach(function (x) { if (on) S.chon[x.NclId] = x.NhanSuId; else delete S.chon[x.NclId]; }); veLaiCk();
        });
        function veLaiCk() { host.querySelectorAll("tr[data-ncl]").forEach(function (tr) { var c = S.tatCa || !!S.chon[tr.getAttribute("data-ncl")]; tr.classList.toggle("chon", c); var i = tr.querySelector("[data-ck]"); if (i) i.checked = c; }); capNhatCk(); }
        $h.on("click", "[data-tc]", function () { S.tatCa = true; veLaiCk(); });
        $h.on("click", "[data-tc-bo],[data-hl-x]", function () { boChon(); veLaiCk(); });
        $h.on("click", "[data-hl-to]", hopTo);
        $h.on("click", "[data-ct]", function () { moCt(this.getAttribute("data-ct"), this); });
        $h.on("click", "[data-ctls]", hopCtLs);
        $h.on("click", "[data-hl-ct]", function () { var b = this; nhanSuChon().then(function (ids) { giaoCt(ids, null, b).then(function (q) { hopCt(q, true); }); }, function (m) { bao(m, true); }); });
        $h.on("click", "[data-hl-ctbo]", function () { nhanSuChon().then(boCt, function (m) { bao(m, true); }); });
        $h.on("click", "[data-hl-viec]", hopViec);
        $h.on("click", "[data-hl-noi]", hopNoi);
        $h.on("click", "[data-hl-heso]", hopHeSo);
        $h.on("click", "[data-hl-bo]", hopBo);
        $h.on("click", "[data-them-ct]", function () { if (S.da) hopThemCt(); else bao("Chọn dự án trước.", true); });
        $h.on("click", "[data-dan]", function () { if (S.da) hopDan(); else bao("Chọn dự án trước.", true); });
        $h.on("click", "[data-ls]", function () { if (S.da) hopLs(); else bao("Chọn dự án trước.", true); });
        // CCCD / SĐT sửa qua hộp chung (sb-cc-suanhanh.js) → cập nhật lại số thiếu
        document.addEventListener("sb:lienhe", function () { if (S.da) { napTq(); napDs(); } });

        function chonDuAn(id) {
            id = String(id || "").toLowerCase();
            if (id === S.da) return;
            S.da = id; S.to = ""; S.loc = ""; S.tim = ""; S.cv = null; S.tq = null;
            /* 16/12: link sâu ?duAnId=…&loc=chamthay (từ màn khác) → mở sẵn bộ lọc «chấm thay QR» một lần */
            try { var qs = new URLSearchParams(location.search), ql = qs.get("loc"); if (ql && /^[a-z]+$/.test(ql) && (qs.get("duAnId") || "").toLowerCase() === id && !S.daLocUrl) { S.loc = ql; S.daLocUrl = 1; } } catch (x) { }
            var t = el("[data-tim]"); if (t) t.value = "";
            el("[data-dau]").innerHTML = ""; el("[data-to]").innerHTML = "";
            napLai();
        }
        return { chonDuAn: chonDuAn, napLai: function () { napLai(true); } };
    }

    w.SBNhanLuc = { gan: gan, chamThay: chamThay, apiCt: apiCt };
})(window, window.jQuery);
