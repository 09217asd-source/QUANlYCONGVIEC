/* =====================================================================================================================
   09/12/2026 — HIỆU ỨNG VI MÔ DÙNG CHUNG (micro-interactions) — bước 2 «lõi»; CSS: wwwroot/css/sb-hieuung.css
   window.SBHieuUng:
     rung(kieu)                    rung phản hồi trên điện thoại: "nhe" | "ok" | "loi" (máy không hỗ trợ → bỏ qua)
     nhan(el | selector)           gắn cảm giác nhấn (co nhẹ) cho nút / thẻ
     xong(el, {gach})              hiệu ứng «đã xong» (nảy + gạch ngang tuỳ chọn) — trả về Promise khi xong (~280ms)
     so(el, giaTri, {ms, le, donVi, tien})   số chạy từ giá trị cũ → mới, chớp xanh/đỏ khi tăng/giảm
     thanh(el, phanTram, {nguong:[50,80]})   thanh tiến độ: rộng + màu theo ngưỡng; đạt 100% có vệt loé một lần
     vuot(el, {phai, trai, chuPhai, chuTrai, nguong})   thẻ vuốt trên cảm ứng (phải = xác nhận, trái = huỷ…)
     phao({x, y, soLuong})         pháo giấy (tự vẽ canvas, không tải thư viện ngoài), không chặn thao tác, tự dọn
     chuoi(el, soNgay, {moi})      huy hiệu chuỗi ngày 🔥 (fa-fire)
     khung(el, soDong) / boKhung(el)   khung chờ ánh lướt
   10/12/2026 bước 2 đợt 2 (chủ dự án duyệt) — thêm / chỉnh:
     rung("nhe") = vibrate(15); nhan(el, {rung:true}) rung khi chạm; lớp .sb-hu-rung / [data-hu-rung] tự rung khi chạm (uỷ quyền chung)
     xong(el, {gach, ngoc})        ngoc = chữ + gạch chuyển xanh ngọc #10B981, mờ .65
     tick(el)                      biểu tượng / ô đánh dấu nảy + xanh ngọc
     boThe(el, {huong, giu})       thẻ duyệt xong trượt ra 200ms, rồi co lại 200ms để thẻ dưới trượt lên; Promise; giu=true không xoá khỏi DOM
     so(...)                       mặc định 400ms
     thanh(el, pt)                 <50% cam · 50–99% xanh dương · ≥100% xanh ngọc phát sáng (nguong mặc định [50,100])
     toast(chu, {loai, ms, icon})  thông báo nổi nhỏ có nút ✕ (Esc / tự tắt), không chặn thao tác
     mung(loai, chu, {khoa})       pháo giấy 1,5s + toast — CHỈ dùng cho 3 thời điểm: "chamcong" (đủ 100% quân số tổ),
                                   "sanluong" (đạt 100% định mức sản lượng ngày), "donsach" (dọn sạch phiếu chờ duyệt / việc trong ngày);
                                   khoa = chuỗi chống mừng lặp trong ngày (cùng khoá chỉ mừng 1 lần / ngày / máy) → trả về true nếu đã mừng
   14/12/2026 (KPI / điểm tích luỹ — xem sb-kpi-thuong.js):
     phao({el, cucBo:true, ms})    pháo giấy cục bộ bắn từ phần tử, ít hạt, 0,8–2,5s
     toast(chu, {kieu:"diem"|"moc"|"vinh", phu})   toast góc dưới phải (trước: giữa phía trên — chủ dự án duyệt 14/12), dòng phụ, không lấy focus
     khungLuoi(el)                 lưới Kendo: thay vòng xoay đang tải bằng các dòng ánh lướt (chỉ CSS, gắn 1 lớp)
   Mọi hiệu ứng 150–300ms (số chạy 400ms, pháo giấy 1,5s — đều không chặn), tắt chuyển động khi máy đặt «giảm chuyển động».
   Chỉ là công cụ — bước 3 mới gắn vào từng màn (theo xác nhận của chủ dự án).
   ===================================================================================================================== */
(function (w) {
    "use strict";
    if (w.SBHieuUng) return;
    var d = w.document;
    function giam() { try { return w.matchMedia && w.matchMedia("(prefers-reduced-motion: reduce)").matches; } catch (e) { return false; } }
    function tim(el) { return typeof el === "string" ? d.querySelectorAll(el) : (el && el.jquery ? el.toArray() : (el && el.length !== undefined && !el.nodeType ? el : [el])); }
    function mot(el) { var a = tim(el); return a && a[0] ? a[0] : null; }
    function mau(bien, macDinh) { try { var v = getComputedStyle(d.documentElement).getPropertyValue(bien).trim(); return v || macDinh; } catch (e) { return macDinh; } }

    /* 1. rung */
    var MAU_RUNG = { nhe: 15, ok: [10, 40, 14], loi: [30, 60, 30] };
    function rung(kieu) {
        try { if (navigator.vibrate && (w.matchMedia && w.matchMedia("(pointer:coarse)").matches)) navigator.vibrate(MAU_RUNG[kieu] || MAU_RUNG.nhe); } catch (e) { }
    }

    /* 2. nhấn: lớp CSS + giữ trạng thái khi chạm (iOS không áp :active nếu không có touch listener) */
    function nhan(el, o) {
        o = o || {};
        Array.prototype.forEach.call(tim(el) || [], function (x) {
            if (!x || x.__sbHuNhan) return; x.__sbHuNhan = 1; x.classList.add("sb-hu-nhan");
            if (o.rung) x.classList.add("sb-hu-rung");
            x.addEventListener("touchstart", function () { x.classList.add("sb-hu-dangnhan"); }, { passive: true });
            ["touchend", "touchcancel"].forEach(function (k) { x.addEventListener(k, function () { x.classList.remove("sb-hu-dangnhan"); }, { passive: true }); });
        });
    }

    /* 2b. Rung nhẹ khi chạm nút hành động chính (.sb-hu-rung / [data-hu-rung]) — một trình nghe chung, không gắn từng nút */
    d.addEventListener("touchstart", function (e) {
        var t = e.target && e.target.closest ? e.target.closest(".sb-hu-rung, [data-hu-rung], .btn-primary, .k-primary, .cn-nut.chinh") : null;   // nút hành động chính
        if (t && !t.disabled && !t.classList.contains("disabled")) rung("nhe");
    }, { passive: true, capture: true });

    /* 3. xong */
    function xong(el, o) {
        o = o || {}; var x = mot(el);
        return new Promise(function (ok) {
            if (!x) return ok();
            rung("ok");
            if (o.ngoc) x.classList.add("sb-hu-ngoc");
            if (o.gach) { x.classList.add("sb-hu-gach"); void x.offsetWidth; x.classList.add("sb-hu-dagach"); }
            if (giam()) return ok();
            x.classList.remove("sb-hu-xong"); void x.offsetWidth; x.classList.add("sb-hu-xong");
            setTimeout(function () { x.classList.remove("sb-hu-xong"); ok(); }, 290);
        });
    }

    /* 3b. tick hoàn thành (biểu tượng ✓ / ô đánh dấu) */
    function tick(el) {
        var x = mot(el); if (!x) return Promise.resolve();
        x.classList.add("sb-hu-tick");
        return xong(x);
    }

    /* 3c. thẻ duyệt xong trượt ra rồi co lại (thẻ dưới tự trượt lên) */
    function boThe(el, o) {
        o = o || {};
        return new Promise(function (ok) {
            var x = mot(el); if (!x || x.__sbHuBo) return ok(); x.__sbHuBo = 1;
            function het() { if (!o.giu && x.parentNode) x.parentNode.removeChild(x); else { x.style.display = "none"; x.classList.remove("sb-hu-bothe", "co"); } ok(); }
            if (giam()) return het();
            var laDong = /^(TR|TD)$/.test(x.tagName);
            x.style.setProperty("--hu-bothe", o.huong === "trai" ? "-60%" : "60%");
            x.classList.add("sb-hu-bothe");
            setTimeout(function () {
                if (laDong) return het();   // dòng bảng không co chiều cao mượt được → bỏ luôn sau khi trượt
                x.style.height = x.offsetHeight + "px"; void x.offsetWidth;
                x.classList.add("co");
                x.style.height = "0px"; x.style.marginTop = x.style.marginBottom = "0px"; x.style.paddingTop = x.style.paddingBottom = "0px"; x.style.borderTopWidth = x.style.borderBottomWidth = "0px";
                setTimeout(het, 210);
            }, 200);
        });
    }

    /* 4. số chạy */
    function dinhDang(v, o) {
        var s = Number(v).toLocaleString("vi-VN", { minimumFractionDigits: o.le || 0, maximumFractionDigits: o.le || 0 });
        return (o.truoc || "") + s + (o.donVi ? (o.donVi === "%" ? "%" : " " + o.donVi) : "");
    }
    function so(el, giaTri, o) {
        o = o || {}; var x = mot(el); if (!x) return;
        var moi = Number(giaTri); if (isNaN(moi)) { x.textContent = "—"; return; }
        var cu = x.__sbHuSo != null ? x.__sbHuSo : (o.tu != null ? Number(o.tu) : moi);
        x.__sbHuSo = moi; x.classList.add("sb-hu-so");
        if (x.__sbHuRaf) cancelAnimationFrame(x.__sbHuRaf);
        clearTimeout(x.__sbHuChop);
        if (cu !== moi) {
            x.classList.remove("sb-hu-tang", "sb-hu-giam"); x.classList.add(moi > cu ? "sb-hu-tang" : "sb-hu-giam");
            x.__sbHuChop = setTimeout(function () { x.classList.remove("sb-hu-tang", "sb-hu-giam"); }, 700);
        }
        var ms = o.ms != null ? o.ms : 400;
        if (giam() || cu === moi || ms <= 0) { x.textContent = dinhDang(moi, o); return; }
        var t0 = null;
        function buoc(t) {
            if (t0 === null) t0 = t;
            var p = Math.min(1, (t - t0) / ms), e = 1 - Math.pow(1 - p, 3);
            x.textContent = dinhDang(cu + (moi - cu) * e, o);
            if (p < 1) x.__sbHuRaf = requestAnimationFrame(buoc); else x.__sbHuRaf = 0;
        }
        x.__sbHuRaf = requestAnimationFrame(buoc);
    }

    /* 5. thanh tiến độ */
    function thanh(el, phanTram, o) {
        o = o || {}; var x = mot(el); if (!x) return;
        x.classList.add("sb-hu-thanh");
        var i = x.querySelector(":scope > i"); if (!i) { i = d.createElement("i"); x.appendChild(i); }
        var goc = Number(phanTram) || 0, p = Math.max(0, Math.min(100, goc)), ng = o.nguong || [50, 100];
        var truoc = Number(x.getAttribute("data-pt") || 0);
        x.setAttribute("data-pt", p); x.setAttribute("role", "progressbar"); x.setAttribute("aria-valuenow", Math.round(p)); x.setAttribute("aria-valuemin", 0); x.setAttribute("aria-valuemax", 100);
        i.className = o.mau || (p < ng[0] ? "thap" : p < ng[1] ? "vua" : "tot");
        if (p >= 100 && truoc < 100 && !giam()) i.classList.add("du");
        x.classList.toggle("dat", p >= 100);
        x.setAttribute("title", o.title || (Math.round(goc * 10) / 10).toLocaleString("vi-VN") + "%");
        i.style.width = p + "%";
    }

    /* 6. thẻ vuốt */
    function vuot(el, o) {
        o = o || {}; var x = mot(el); if (!x || x.__sbHuVuot) return; x.__sbHuVuot = 1;
        var than, nenP = { style: {} }, nenT = { style: {} };
        if (o.khongBoc) {   // dòng có bố cục riêng (grid/flex): không bọc con — dịch chính dòng, tô nền nhạt theo hướng vuốt
            than = x; x.classList.add("sb-hu-vuot1");
        } else {
            x.classList.add("sb-hu-vuot");
            than = d.createElement("div"); than.className = "sb-hu-vuot-than";
            while (x.firstChild) than.appendChild(x.firstChild);
            nenP = d.createElement("div"); nenP.className = "sb-hu-vuot-nen phai"; nenP.textContent = o.chuPhai || "Xác nhận";
            nenT = d.createElement("div"); nenT.className = "sb-hu-vuot-nen trai"; nenT.textContent = o.chuTrai || "Bỏ qua";
            if (o.phai) x.appendChild(nenP); if (o.trai) x.appendChild(nenT); x.appendChild(than);
        }
        function huong(v) { if (!o.khongBoc) return; x.classList.toggle("sb-hu-vuot-p", v > 0); x.classList.toggle("sb-hu-vuot-t", v < 0); x.style.setProperty("--hu-vuot", Math.min(1, Math.abs(v) / nguong)); }
        var nguong = o.nguong || 80, x0 = 0, y0 = 0, dx = 0, keo = false, khoa = false;
        x.addEventListener("touchstart", function (e) { var t = e.touches[0]; x0 = t.clientX; y0 = t.clientY; dx = 0; keo = false; khoa = false; }, { passive: true });
        x.addEventListener("touchmove", function (e) {
            if (khoa) return; var t = e.touches[0], mx = t.clientX - x0, my = t.clientY - y0;
            if (!keo) { if (Math.abs(my) > 10 && Math.abs(my) > Math.abs(mx)) { khoa = true; return; } if (Math.abs(mx) < 10) return; keo = true; x.classList.add("dangvuot"); }
            dx = mx; if ((dx > 0 && !o.phai) || (dx < 0 && !o.trai)) dx = dx / 4;
            than.style.transform = "translateX(" + dx + "px)";
            nenP.style.opacity = dx > 0 ? Math.min(1, dx / nguong) : 0; nenT.style.opacity = dx < 0 ? Math.min(1, -dx / nguong) : 0; huong(dx);
        }, { passive: true });
        function tha() {
            x.classList.remove("dangvuot"); if (!keo) return;
            var fn = dx >= nguong ? o.phai : dx <= -nguong ? o.trai : null;
            than.style.transform = ""; nenP.style.opacity = 0; nenT.style.opacity = 0; huong(0);
            if (fn) { rung("ok"); try { fn(x); } catch (e) { } }
        }
        x.addEventListener("touchend", tha, { passive: true }); x.addEventListener("touchcancel", tha, { passive: true });
    }

    /* 7. pháo giấy — tự vẽ, 1 lớp canvas dùng chung, chặn bắn dồn trong 800ms */
    var _phaoLuc = 0;
    function phao(o) {
        o = o || {};
        if (giam()) { rung("ok"); return; }
        var nay = Date.now(); if (nay - _phaoLuc < 800) return; _phaoLuc = nay;
        var c = d.createElement("canvas"); c.className = "sb-hu-phao"; c.setAttribute("aria-hidden", "true");
        var dpr = Math.min(2, w.devicePixelRatio || 1), W = w.innerWidth, H = w.innerHeight;
        c.width = W * dpr; c.height = H * dpr; d.body.appendChild(c);
        var g = c.getContext("2d"); g.scale(dpr, dpr);
        var mauDs = [mau("--primary-color", "#1769aa"), mau("--success-color", "#10b981"), mau("--warning-color", "#f59e0b"), "#f43f5e", "#8b5cf6", "#06b6d4"];
        // 14/12: o.cucBo = pháo nhỏ bắn từ phần tử (thẻ KPI / huy hiệu), ít hạt, toả hẹp — không phủ kín màn; o.ms = thời gian (mặc định 1,5s)
        var cb = !!o.cucBo, ox = o.x != null ? o.x : W / 2, oy = o.y != null ? o.y : H * 0.35, n = Math.min(160, o.soLuong || (cb ? 46 : 90)), ht = [];
        if (o.el) { var hc = mot(o.el); if (hc && hc.getBoundingClientRect) { var rc = hc.getBoundingClientRect(); if (rc.width) { ox = rc.left + rc.width / 2; oy = rc.top + rc.height / 2; } } }
        for (var k = 0; k < n; k++) {
            var goc = cb ? Math.PI / 2 + (Math.random() - 0.5) * Math.PI * 1.6 : -Math.PI / 2 + (Math.random() - 0.5) * Math.PI * 0.9, v = cb ? 2.5 + Math.random() * 4.5 : 6 + Math.random() * 7;
            ht.push({ x: ox, y: oy, vx: Math.cos(goc) * v, vy: Math.sin(goc) * v, r: Math.random() * Math.PI, vr: (Math.random() - 0.5) * 0.3,
                w: 5 + Math.random() * 5, h: 8 + Math.random() * 6, m: mauDs[k % mauDs.length] });
        }
        var t0 = performance.now(), keoDai = Math.max(800, Math.min(2500, o.ms || 1500));
        function ve(t) {
            var p = (t - t0) / keoDai; g.clearRect(0, 0, W, H);
            if (p >= 1 || d.hidden) { c.remove(); return; }
            g.globalAlpha = p > 0.7 ? (1 - p) / 0.3 : 1;
            for (var j = 0; j < ht.length; j++) {
                var q = ht[j]; q.vy += cb ? 0.16 : 0.28; q.vx *= 0.985; q.vy *= 0.985; q.x += q.vx; q.y += q.vy; q.r += q.vr;
                g.save(); g.translate(q.x, q.y); g.rotate(q.r); g.fillStyle = q.m; g.fillRect(-q.w / 2, -q.h / 2, q.w, q.h * Math.abs(Math.cos(q.r * 2))); g.restore();
            }
            requestAnimationFrame(ve);
        }
        requestAnimationFrame(ve);
        rung("ok");
    }

    /* 7b. toast nhỏ (có ✕, Esc, tự tắt) */
    var _toastHop = null;
    function toast(chu, o) {
        o = o || {};
        if (!_toastHop || !_toastHop.isConnected) { _toastHop = d.createElement("div"); _toastHop.className = "sb-hu-toasts"; _toastHop.setAttribute("role", "status"); _toastHop.setAttribute("aria-live", "polite"); d.body.appendChild(_toastHop); }
        // 14/12: góc dưới phải (tự đẩy lên khi cửa sổ nhắc #sbNhac mở — body.sb-nhac-goc, CSS sb-hieuung.css); o.kieu = "diem" (xanh tích luỹ) | "moc" (hổ phách cột mốc) | "vinh" (vinh danh);
        //       o.phu = dòng phụ chữ nhỏ; không lấy focus bàn phím / con trỏ (chỉ có nút ✕ và Esc)
        var t = d.createElement("div"); t.className = "sb-hu-toast" + (o.loai === "loi" ? " loi" : "") + (o.kieu ? " " + o.kieu : "");
        var ic = d.createElement("i"); ic.className = o.icon || (o.loai === "loi" ? "fas fa-exclamation-circle" : "fas fa-check-circle"); ic.setAttribute("aria-hidden", "true");
        var sp = d.createElement("span"); sp.textContent = String(chu == null ? "" : chu);
        if (o.phu) { var sm = d.createElement("small"); sm.textContent = String(o.phu); sp.appendChild(sm); }
        var nut = d.createElement("button"); nut.type = "button"; nut.tabIndex = -1; nut.title = "Đóng"; nut.setAttribute("aria-label", "Đóng"); nut.innerHTML = "<i class='fas fa-times' aria-hidden='true'></i>";
        t.appendChild(ic); t.appendChild(sp); t.appendChild(nut); _toastHop.appendChild(t);
        while (_toastHop.children.length > 3) _toastHop.removeChild(_toastHop.firstChild);
        var hen = 0;
        function dong() {
            clearTimeout(hen); d.removeEventListener("keydown", phim, true); if (!t.parentNode) return;
            if (giam()) return t.remove();
            t.classList.add("ra"); setTimeout(function () { t.remove(); }, 210);
        }
        function phim(e) { if (e.key === "Escape" && t.parentNode && _toastHop.lastChild === t) { dong(); } }
        nut.onclick = dong; d.addEventListener("keydown", phim, true);
        hen = setTimeout(dong, o.ms || 3500);
        t.addEventListener("mouseenter", function () { clearTimeout(hen); });
        t.addEventListener("mouseleave", function () { hen = setTimeout(dong, 1500); });
        return { dong: dong };
    }

    /* 7c. mừng: pháo giấy + toast — chỉ cho 3 thời điểm đã duyệt */
    var MUNG = {
        chamcong: { chu: "Tuyệt vời! Đã chấm công đủ 100% quân số tổ hôm nay.", icon: "fas fa-user-check" },
        sanluong: { chu: "Xuất sắc! Đã đạt 100% định mức sản lượng ngày.", icon: "fas fa-trophy" },
        donsach: { chu: "Gọn gàng! Không còn việc nào chờ xử lý.", icon: "fas fa-check-double" }
    };
    function mung(loai, chu, o) {
        o = o || {}; var m = MUNG[loai]; if (!m) return false;
        if (o.khoa) {
            var k = "sbhu.mung." + loai + "." + o.khoa + "." + new Date().toISOString().slice(0, 10);
            try { if (localStorage.getItem(k)) return false; localStorage.setItem(k, "1"); } catch (e) { }
        }
        phao(o);
        toast(chu || m.chu, { icon: m.icon, ms: 4000 });
        return true;
    }


    /* 16/12/2026 — hiệu ứng động viên (chủ dự án: «hoa, pháo…», «hộp quà mở điểm KPI, điểm thưởng… khi tăng»).
       Tắt riêng máy này: SBHieuUng.tatHieuUng(true) (localStorage sbhu.tat) — cùng với «giảm chuyển động» của máy. */
    function tat() { try { return giam() || localStorage.getItem("sbhu.tat") === "1"; } catch (e) { return giam(); } }
    function soVi(n) { return (+n || 0).toLocaleString("vi-VN", { maximumFractionDigits: 2 }); }
    function tatHieuUng(v) { try { if (v) localStorage.setItem("sbhu.tat", "1"); else localStorage.removeItem("sbhu.tat"); } catch (e) { } return !!v; }

    /* 7d. hoa rơi — cánh hoa màu theo theme (--chart-1..8), cả màn hoặc cục bộ quanh phần tử (o.el), 2 giây, không chặn thao tác */
    var _hoaLuc = 0;
    function hoa(o) {
        o = o || {};
        if (tat()) return;
        var nay = Date.now(); if (nay - _hoaLuc < 800) return; _hoaLuc = nay;
        var c = d.createElement("canvas"); c.className = "sb-hu-phao"; c.setAttribute("aria-hidden", "true");
        var dpr = Math.min(2, w.devicePixelRatio || 1), W = w.innerWidth, H = w.innerHeight;
        c.width = W * dpr; c.height = H * dpr; d.body.appendChild(c);
        var g = c.getContext("2d"); g.scale(dpr, dpr);
        var mauDs = []; for (var i = 1; i <= 8; i++) mauDs.push(mau("--chart-" + i, ["#f472b6", "#fb7185", "#f9a8d4", "#fda4af", "#fbbf24", "#c084fc", "#f0abfc", "#fecdd3"][i - 1]));
        var x0 = 0, x1 = W, y0 = -20;
        if (o.el) { var hc = mot(o.el); if (hc && hc.getBoundingClientRect) { var rc = hc.getBoundingClientRect(); if (rc.width) { x0 = Math.max(0, rc.left - 80); x1 = Math.min(W, rc.right + 80); y0 = Math.max(-20, rc.top - 60); } } }
        var n = Math.min(90, o.soLuong || (o.el ? 28 : 60)), ht = [];
        for (var k = 0; k < n; k++) ht.push({ x: x0 + Math.random() * (x1 - x0), y: y0 - Math.random() * 120, vy: 1.2 + Math.random() * 2, pha: Math.random() * 6.28,
            r: Math.random() * 6.28, vr: (Math.random() - 0.5) * 0.08, s: 6 + Math.random() * 7, m: mauDs[k % mauDs.length] });
        var t0 = performance.now(), keoDai = Math.max(1200, Math.min(3500, o.ms || 2200));
        function ve(t) {
            var p = (t - t0) / keoDai; g.clearRect(0, 0, W, H);
            if (p >= 1 || d.hidden) { c.remove(); return; }
            g.globalAlpha = p > 0.75 ? (1 - p) / 0.25 : 1;
            for (var j = 0; j < ht.length; j++) {
                var q = ht[j]; q.y += q.vy; q.x += Math.sin(q.pha + t / 400) * 0.9; q.r += q.vr;
                g.save(); g.translate(q.x, q.y); g.rotate(q.r); g.fillStyle = q.m;
                g.beginPath(); g.ellipse(0, 0, q.s, q.s * 0.55, 0, 0, 6.283); g.fill();
                g.globalAlpha *= 0.6; g.beginPath(); g.ellipse(q.s * 0.35, 0, q.s * 0.45, q.s * 0.25, 0.5, 0, 6.283); g.fillStyle = "#fff"; g.fill();
                g.restore(); g.globalAlpha = p > 0.75 ? (1 - p) / 0.25 : 1;
            }
            requestAnimationFrame(ve);
        }
        requestAnimationFrame(ve);
    }

    /* 7e. hộp quà mở điểm — góc dưới phải; bấm (hoặc tự mở sau 4 giây) → nắp bật, «+X điểm» bay lên + hoa + pháo + lời khen.
       Nhiều khoản trong lúc hộp chưa mở thì cộng dồn vào cùng hộp. o = {diem, loai:"kpi"|"tichluy"|"thuong", chu, lyDo, khoa, moXong:function} */
    var _qua = null;
    function hopQua(o) {
        o = o || {};
        if (o.khoa) { var kk = "sbhu.qua." + o.khoa; try { if (localStorage.getItem(kk)) return false; localStorage.setItem(kk, "1"); } catch (e) { } }
        var diem = +o.diem || 0, tenLoai = o.loai === "tichluy" ? "điểm tích luỹ" : o.loai === "thuong" ? "điểm thưởng" : "điểm KPI";
        if (tat()) { toast((o.chu || ("Bạn được cộng " + (diem > 0 ? "+" + soVi(diem) + " " : "") + tenLoai)), { kieu: "vinh", phu: o.lyDo || null, ms: 5000, icon: "fas fa-gift" }); if (o.moXong) o.moXong(); return true; }
        if (_qua && _qua.el.isConnected && !_qua.mo) {
            _qua.diem += diem; _qua.ds.push(o); _qua.so.textContent = _qua.diem > 0 ? "+" + soVi(_qua.diem) : ""; rung("nhe"); return true;
        }
        var el = d.createElement("div"); el.className = "sb-hu-qua"; el.setAttribute("role", "dialog"); el.setAttribute("aria-label", "Bạn có quà");
        el.innerHTML = "<button type='button' class='sb-hu-qua-hop' title='Mở quà'><span class='sb-hu-qua-nap'><i class='fas fa-gift' aria-hidden='true'></i></span>" +
            "<span class='sb-hu-qua-so'></span></button><div class='sb-hu-qua-chu'><b>Bạn có quà!</b><small>Bấm để mở</small></div>" +
            "<button type='button' class='sb-hu-qua-tat' title='Đóng' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button>";
        d.body.appendChild(el);
        _qua = { el: el, diem: diem, ds: [o], mo: false, so: el.querySelector(".sb-hu-qua-so") };
        _qua.so.textContent = diem > 0 ? "+" + soVi(diem) : "";
        var q = _qua, hen = setTimeout(moQua, 4000), henDong = 0;
        function dong() { clearTimeout(hen); clearTimeout(henDong); d.removeEventListener("keydown", phim, true); el.classList.add("ra"); setTimeout(function () { el.remove(); }, 220); if (_qua === q) _qua = null; }
        function phim(e) { if (e.key === "Escape") dong(); }
        function moQua() {
            if (q.mo) return; q.mo = true; clearTimeout(hen);
            el.classList.add("mo");
            var bay = d.createElement("span"); bay.className = "sb-hu-qua-bay"; bay.textContent = q.diem > 0 ? "+" + soVi(q.diem) + " " + tenLoai : "🎉"; el.appendChild(bay);
            var dau = q.ds[q.ds.length - 1] || {};
            el.querySelector(".sb-hu-qua-chu").innerHTML = "";
            var b = d.createElement("b"); b.textContent = q.ds.length > 1 ? ("Bạn nhận " + q.ds.length + " phần quà") : (dau.chu || "Chúc mừng bạn!");
            var sm = d.createElement("small"); sm.textContent = dau.lyDo || (q.diem > 0 ? ("+" + soVi(q.diem) + " " + tenLoai) : "");
            el.querySelector(".sb-hu-qua-chu").appendChild(b); el.querySelector(".sb-hu-qua-chu").appendChild(sm);
            phao({ el: el.querySelector(".sb-hu-qua-hop"), cucBo: true, ms: 1800 });
            setTimeout(function () { _hoaLuc = 0; hoa({ ms: 2400 }); }, 250);
            rung("ok");
            q.ds.forEach(function (x) { try { if (x.moXong) x.moXong(); } catch (e) { } });
            henDong = setTimeout(dong, 7000);
        }
        el.querySelector(".sb-hu-qua-hop").onclick = moQua;
        el.querySelector(".sb-hu-qua-chu").onclick = moQua;
        el.querySelector(".sb-hu-qua-tat").onclick = dong;
        d.addEventListener("keydown", phim, true);
        rung("nhe");
        return true;
    }

    /* 8. chuỗi ngày */
    function chuoi(el, soNgay, o) {
        o = o || {}; var x = mot(el); if (!x) return;
        var n = Math.max(0, parseInt(soNgay, 10) || 0);
        x.className = "sb-hu-chuoi" + (o.lop ? " " + o.lop : "") + (n ? "" : " tat") + (o.moi && n ? " moi" : "");
        x.setAttribute("title", o.title || (n ? n + " ngày liên tiếp" : "Chưa có chuỗi ngày"));
        x.innerHTML = "<i class='fas " + (o.icon || "fa-fire") + "' aria-hidden='true'></i>" + n + (o.chu ? " " + String(o.chu).replace(/[<>&]/g, "") : "");
    }

    /* 9. khung chờ */
    function khung(el, soDong) {
        var x = mot(el); if (!x) return;
        var k = d.createElement("div"); k.className = "sb-hu-khung"; k.setAttribute("aria-busy", "true"); k.setAttribute("aria-label", "Đang tải");
        for (var j = 0; j < (soDong || 3); j++) k.appendChild(d.createElement("i"));
        x.__sbHuKhung = k; x.appendChild(k);
    }
    function boKhung(el) { var x = mot(el); if (x && x.__sbHuKhung) { x.__sbHuKhung.remove(); x.__sbHuKhung = null; } }
    /* 9b. khung chờ cho lưới Kendo: chỉ gắn lớp, CSS thay vòng xoay k-loading-mask bằng dòng ánh lướt */
    function khungLuoi(el) { Array.prototype.forEach.call(tim(el) || [], function (x) { if (x && x.classList) x.classList.add("sb-hu-khungluoi"); }); }

    /* 10. Huy hiệu chuỗi ngày ở thanh đầu trang (cạnh «Điểm tích luỹ của tôi») — 09/12/2026 bước 3, chủ dự án duyệt.
       Nguồn: lệnh dact-chuoi (sp_CL_DUAN_TomTat): số ngày làm việc liên tiếp có chấm công / công lao động / tự nhập sản lượng (bỏ Chủ nhật).
       Nhớ kết quả theo ngày + tài khoản (sessionStorage) để không gọi máy chủ mỗi lần đổi trang; chuỗi tăng so với lần trước → lửa nhảy. 0 ngày → không hiện. */
    function chuoiDau() {
        var diem = d.querySelector("a[href='/?tab=diem']"); if (!diem) return;
        var li = diem.closest("li"); if (!li || d.getElementById("sbHuChuoiDau")) return;
        var u = String(w.currentUserNhanSuId || (function () { try { return localStorage.getItem("smartBeeUserName") || ""; } catch (e) { return ""; } })()).toLowerCase(), hom = ngayVn(), k = "sbhu.chuoi." + u + "." + hom;
        function ve(r) {
            if (r && r.HomNay) dongVien("NGAY", r.SoNgay);   // 16/12 mục 12
            var gio = r ? +r.SoNgayDungGio || 0 : 0;   // 10/12: chuỗi ngày vào ĐÚNG GIỜ (dact-chuoi bản mới; BE cũ không có → 0, chỉ hiện 🔥)
            if (!r || !(r.SoNgay > 0 || gio > 0)) return;
            var cu = 0, cuG = 0; try { cu = +localStorage.getItem("sbhu.chuoi.cu." + u) || 0; localStorage.setItem("sbhu.chuoi.cu." + u, r.SoNgay || 0); cuG = +localStorage.getItem("sbhu.chuoi.gio." + u) || 0; localStorage.setItem("sbhu.chuoi.gio." + u, gio); } catch (e) { }
            var moi = d.createElement("li"); moi.className = "nav-item"; moi.id = "sbHuChuoiDau"; moi.style.display = "flex"; moi.style.alignItems = "center";   // không chép lớp của mục Điểm (có lớp ẩn riêng)
            var s = d.createElement("span"); moi.appendChild(s); li.parentNode.insertBefore(moi, li);
            s.style.margin = "0 4px"; s.style.alignSelf = "center";
            if (r.SoNgay > 0) chuoi(s, r.SoNgay, { moi: r.SoNgay > cu && cu > 0, title: r.SoNgay + " ngày làm việc liên tiếp có chấm công / sản lượng (không tính Chủ nhật)" + (r.HomNay ? "" : " — hôm nay chưa có, chấm công để giữ chuỗi") });
            if (!(r.SoNgay > 0)) s.remove(); else if (!r.HomNay) s.classList.add("tat");
            if (gio > 0) {   // ⏰ cạnh 🔥: ngày Mon–Sat liên tiếp vào đúng giờ (ngày đi muộn đứt chuỗi); hôm nay chưa vào đúng giờ → mờ
                var g = d.createElement("span"); g.style.margin = "0 4px"; g.style.alignSelf = "center"; moi.appendChild(g);
                chuoi(g, gio, { lop: "gio", icon: "fa-alarm-clock", moi: gio > cuG && cuG > 0, title: gio + " ngày làm việc liên tiếp vào đúng giờ (không tính Chủ nhật)" + (r.HomNayDungGio ? "" : " — hôm nay chưa ghi nhận vào đúng giờ") });
                if (!r.HomNayDungGio) g.classList.add("tat");
            }
        }
        var nho = null; try { nho = JSON.parse(sessionStorage.getItem(k) || "null"); } catch (e) { }
        if (nho && nho.HomNay) return ve(nho);
        if (!w.jQuery) return;
        w.jQuery.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/dact-chuoi", type: "POST", contentType: "application/json", dataType: "json", data: "{}", global: false })
            .then(function (r) { var x = r && r.Data !== undefined ? r.Data : r; if (typeof x === "string") try { x = JSON.parse(x); } catch (e) { } if (!x || r.IsSuccess === false) return; try { sessionStorage.setItem(k, JSON.stringify(x)); } catch (e) { } ve(x); });
    }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", function () { setTimeout(chuoiDau, 1500); }); else setTimeout(chuoiDau, 1500);

    /* 11. Khung chờ tự gắn cho danh sách nhân sự / công việc (10/12 bước 3, chủ dự án duyệt): lưới #gridData của
       /ThongTinNhanSu và /QuanLyCongViec (+ mọi lưới có data-hu-khung) hiện dòng ánh lướt thay vòng xoay khi đang tải. */
    function khungTuGan() {
        khungLuoi("[data-hu-khung]");
        if (/\/(thongtinnhansu|quanlycongviec)(\/|$|\?)/i.test(w.location.pathname)) khungLuoi("#gridData");
    }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", khungTuGan); else khungTuGan();

    /* 12. LỜI ĐỘNG VIÊN cho người có tài khoản (16/12/2026, chủ dự án «nếu người lao động có tài khoản và điểm danh hàng ngày thì cũng có lời động viên»).
       a) Vừa bấm Vào / Ra ở Chấm công hiện trường (/ChamCongTaiHienTruong/Post) → hiện ngay.  b) Chấm bằng máy / quét QR / quản lý chấm → lần đầu mở phần mềm sau khi
       đã có công hôm nay, mỗi ngày một lần. Câu chữ ở sb-dongvien.js (nạp khi cần); chuỗi ngày từ lệnh dact-chuoi sẵn có. Lỗi ở đây bỏ qua, không ảnh hưởng chấm công. */
    function ngayVn() { var t = new Date(); return t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2) + "-" + ("0" + t.getDate()).slice(-2); }
    function tenDn() { try { return String(localStorage.getItem("smartBeeUserName") || w.currentUserNhanSuId || "").toLowerCase(); } catch (e) { return ""; } }
    function dongVien(loai, so) {
        var k = "sbhu.dongvien." + tenDn(), hom = ngayVn();
        try { if (loai === "NGAY" && localStorage.getItem(k) === hom) return; localStorage.setItem(k, hom); } catch (e) { }
        function hien() {
            if (!w.SBDongVien) return;
            var t = new Date(), c = w.SBDongVien.nguoi({ loai: loai, gio: ("0" + t.getHours()).slice(-2) + ":" + ("0" + t.getMinutes()).slice(-2), ngay: hom, ten: tenDn(), chuoi: so });
            var cu = d.getElementById("sbHuDongVien"); if (cu) cu.remove();
            var o = d.createElement("div"); o.id = "sbHuDongVien"; o.className = "sb-hu-dongvien"; o.setAttribute("role", "status");
            o.innerHTML = "<span class='sb-hu-dongvien__bt' aria-hidden='true'></span><div class='sb-hu-dongvien__chu'><b></b><small></small></div><button type='button' aria-label='Đóng' title='Đóng'><i class='fal fa-times' aria-hidden='true'></i></button>";
            o.firstChild.textContent = c.bt; o.querySelector("b").textContent = c.chu;
            var s = o.querySelector("small"); if (c.phu) s.textContent = c.phu; else s.remove();
            function dong() { o.remove(); d.removeEventListener("keydown", phim); } function phim(e) { if (e.key === "Escape") dong(); }
            o.querySelector("button").onclick = dong; d.addEventListener("keydown", phim); d.body.appendChild(o); setTimeout(dong, 10000);
        }
        if (w.SBDongVien) return hien();
        var x = d.createElement("script"); x.src = "/js/sb-dongvien.js"; x.onload = hien; d.head.appendChild(x);
    }
    function ganCham() {
        if (!w.jQuery) return;
        w.jQuery(d).ajaxSuccess(function (e, xhr, o) {
            if (!/\/ChamCongTaiHienTruong\/Post(\?|$)/i.test((o && o.url) || "")) return;
            var r = xhr.responseJSON; if (!r || !r.IsSuccess) return;
            var loai = /IsCheckIn=true/i.test(String(o.data || "")) ? "VAO" : "RA";
            w.jQuery.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/dact-chuoi", type: "POST", contentType: "application/json", dataType: "json", data: "{}", global: false })
                .then(function (z) { var y = z && z.Data; if (typeof y === "string") try { y = JSON.parse(y); } catch (er) { } dongVien(loai, y && y.SoNgay); }, function () { dongVien(loai, 0); });
        });
    }
    if (d.readyState === "loading") d.addEventListener("DOMContentLoaded", ganCham); else ganCham();

    w.SBHieuUng = { dongVien: dongVien, rung: rung, nhan: nhan, xong: xong, tick: tick, boThe: boThe, so: so, thanh: thanh, vuot: vuot, phao: phao, toast: toast, mung: mung, hoa: hoa, hopQua: hopQua, tatHieuUng: tatHieuUng,
        chuoi: chuoi, khung: khung, boKhung: boKhung, khungLuoi: khungLuoi, giamChuyenDong: giam };
})(window);
