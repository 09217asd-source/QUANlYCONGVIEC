/* =====================================================================================================
   PHÂN CÔNG DỰ ÁN › NGƯỜI LAO ĐỘNG (05/12/2026 — quy trình chi phí mục II)
   - Theo dõi kịp thời: ai vừa đăng ký, đã duyệt (ai, khi nào), bị trả lại, bị từ chối, đang làm, sắp vào, đã nghỉ.
   - Bổ sung người lao động vào dự án, cho nghỉ (không cho làm — thu hồi thẻ QR), nhận lại; dòng thời gian từng người.
   - Gửi / nhận thông báo & ý kiến người lao động theo thời gian (người lao động trả lời ngay trên trang quét mã).
   - Lối tắt dùng lại chức năng sẵn có: duyệt đăng ký / điểm danh / thẻ QR (sb-chamnhanh.js), mã QR dự án + gửi Zalo (tab Chấm công).
   API: POST /ChamCongNhanVien/LaoDongApi/{tq|ds|ls|tim|them|nghi|nhanlai|tn-ds|tn-gui} → sp_DUAN_LAODONG (quyền xét ở SQL theo dự án).
   Dùng:  SBPcld.gan(host, duAnId)   — vẽ trong tab «Người lao động» của popup Phân công dự án
          SBPcld.mo({ duAnId })       — cửa sổ (không duAnId = tổng hợp các dự án của tôi); link sâu /PhanCongDuAn/Index?ld=<DuAnId>
   ===================================================================================================== */
(function () {
    "use strict";
    var API = "/ChamCongNhanVien/LaoDongApi/";
    var TT = {
        CHO: ["Chờ duyệt", "canh"], TRALAI: ["Trả lại sửa", "canh"], DANGLAM: ["Đang làm", "tot"], SAPVAO: ["Sắp vào", "tin"],
        DANGHI: ["Đã nghỉ", "mo"], TUCHOI: ["Từ chối", "loi"]
    };
    var SK = {
        DANGKY: ["fa-user-plus", "Đăng ký"], DUYET: ["fa-check-circle", "Duyệt"], TRALAI: ["fa-undo", "Trả lại sửa"], TUCHOI: ["fa-ban", "Từ chối"],
        THEM: ["fa-user-check", "Bổ sung vào dự án"], DOT: ["fa-calendar-alt", "Đợt làm việc"], THE: ["fa-qrcode", "Thẻ / điện thoại"],
        THUHOI: ["fa-unlink", "Thu hồi"], CHAM: ["fa-clock", "Chấm công"], NGHI: ["fa-user-slash", "Cho nghỉ"], NHANLAI: ["fa-user-check", "Nhận lại"],
        YKIEN: ["fa-comment-dots", "Ý kiến người lao động"], ANH: ["fa-portrait", "Tự đổi ảnh đại diện"], TINQL: ["fa-bullhorn", "Người quản lý nhắn"]
    };
    var KHOI = { THOIVU: "Thời vụ", CTV: "CTV", CHINHTHUC: "Chính thức", CHUAXAC: "" };

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function zl(so) { return window.sbZaloSo && window.sbZaloSo.nut ? window.sbZaloSo.nut(so) : ""; }   // 06/12: nút «Zalo» cá nhân cạnh SĐT (site.js)
    function ngay(s, gio) { if (!s) return ""; var d = s.slice(8, 10) + "/" + s.slice(5, 7); return gio && s.length > 11 ? d + " " + s.slice(11, 16) : d; }
    function tat(ten) { var p = String(ten || "").trim().split(/\s+/); return ((p.length > 1 ? (p[p.length - 2] || "")[0] : "") + ((p[p.length - 1] || "?")[0] || "?")).toUpperCase(); }
    function bao(m, loi) { if (window.toastr) toastr[loi ? "error" : "success"](m); else if (loi && typeof showErrorNotify === "function") showErrorNotify(m); else if (!loi && typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); }
    function goi(lenh, d) {
        return fetch(API + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(d || {}), credentials: "same-origin" })
            .then(function (r) { if (r.status === 401 || r.status === 403) throw new Error("Phiên đăng nhập đã hết, vui lòng đăng nhập lại."); return r.json(); },
                  function () { throw new Error("Không kết nối được máy chủ."); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
    }

    /* 08/12: A3 — quyền phân công theo dự án (config PHANCONG_QUYEN). BatBuoc=0 → ai cũng sửa như cũ;
       =1 → chỉ ceo/admin + chủ trì + người được cấp DUAN_PHANCONG_QUYEN. Dùng lệnh 'quyen' (sp_DUAN_PHANCONG). */
    var _pcQ;
    function pcQuyen() {
        if (!_pcQ) _pcQ = fetch("/PhanCongDuAn/PhanCongApi/quyen", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{}", credentials: "same-origin" })
            .then(function (r) { return r.json(); })
            .then(function (r) { return (r && r.IsSuccess && r.Data) ? r.Data : {}; }, function () { _pcQ = null; return {}; });
        return _pcQ;
    }
    function pcDuocDA(id) {
        return pcQuyen().then(function (q) {
            if (!q || !q.BatBuoc) return true;                 // kiểm soát tắt → sửa như cũ
            if (q.LaCeo || q.TatCa) return true;               // ceo/admin hoặc được giao mọi dự án
            var s = String(id || "").toLowerCase();
            return (q.DuAn || []).some(function (x) { return String(x).toLowerCase() === s; });
        }, function () { return true; });
    }

    /* ---------- CSS (biến theme, nút trắng chữ màu, ≥41px; điện thoại: full màn, nút chia đều) ---------- */
    function css() {
        if (document.getElementById("sbPcldCss")) return;
        var s = document.createElement("style"); s.id = "sbPcldCss";
        s.textContent = [
            ".pcld{--pc-c:var(--primary-color,#4f46e5);--pc-nen:var(--bg-card,#fff);--pc-vien:color-mix(in srgb,var(--pc-c) 14%,var(--border-color,#e5e7eb));--pc-mo:var(--text-muted,#6b7280);--pc-tot:var(--color-success-text,#15803d);--pc-canh:var(--color-warning-text,#b45309);--pc-loi:var(--color-danger-text,#b91c1c);--pc-tin:var(--color-info,#1d4ed8);font-size:14px;color:inherit}",
            ".pcld *{box-sizing:border-box}",
            ".pcld .pc-hang{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin-bottom:10px}",
            ".pcld .pc-chip{min-height:41px;padding:6px 12px;border:1px solid var(--pc-vien);border-radius:999px;background:var(--bg-card, #fff);cursor:pointer;display:inline-flex;align-items:center;gap:6px;white-space:nowrap}",
            ".pcld .pc-chip b{font-weight:700}.pcld .pc-chip.on{border-color:var(--pc-c);color:var(--pc-c);background:var(--primary-color-soft,color-mix(in srgb,var(--pc-c) 8%,var(--bg-card,#fff)))}",
            ".pcld .pc-chip.canh b{color:var(--pc-canh)}.pcld .pc-chip.loi b{color:var(--pc-loi)}.pcld .pc-chip.tin b{color:var(--pc-tin)}",
            ".pcld .pc-nut{min-height:41px;padding:6px 14px;border:1px solid var(--pc-vien);border-radius:var(--sb-bo-o,8px);background:var(--bg-card, #fff);color:var(--pc-c);cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:6px;white-space:nowrap;min-width:max-content}",
            ".pcld .pc-nut:hover{border-color:var(--pc-c)}.pcld .pc-nut.chinh{background:var(--pc-c);color:var(--button-primary-text,#fff);border-color:var(--pc-c)}.pcld .pc-nut.do{color:var(--pc-loi)}.pcld .pc-nut.xanh{color:var(--pc-tot)}",
            ".pcld .pc-nut[disabled]{opacity:.5;cursor:not-allowed}",
            ".pcld .pc-tim{flex:1 1 220px;min-height:41px;border:1px solid var(--pc-vien);border-radius:var(--sb-bo-o,8px);padding:6px 12px}",
            ".pcld .pc-ds{display:flex;flex-direction:column;gap:8px;min-height:200px}",
            ".pcld .pc-dong{display:flex;gap:12px;align-items:flex-start;padding:10px 12px;border:1px solid var(--pc-vien);border-radius:var(--sb-bo-khung,10px);background:var(--bg-card, #fff)}",
            ".pcld .pc-dong.CHO,.pcld .pc-dong.TRALAI{border-left:4px solid var(--pc-canh)}.pcld .pc-dong.TUCHOI{border-left:4px solid var(--pc-loi)}.pcld .pc-dong.DANGHI{opacity:.85}",
            ".pcld .pc-av{flex:0 0 40px;height:40px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-weight:700;color:var(--pc-c);background:var(--primary-color-soft,color-mix(in srgb,var(--pc-c) 10%,var(--bg-card,#fff)))}",
            ".pcld .pc-noi{flex:1 1 auto;min-width:0}.pcld .pc-ten{font-weight:700;display:flex;flex-wrap:wrap;gap:6px;align-items:center}",
            ".pcld .pc-phu{color:var(--pc-mo);font-size:12.5px;margin-top:2px;line-height:1.5}",
            ".pcld .pc-nhan{font-size:12px;font-weight:600;padding:2px 8px;border-radius:999px;border:1px solid currentColor}",
            ".pcld .pc-nhan.tot{color:var(--pc-tot)}.pcld .pc-nhan.canh{color:var(--pc-canh)}.pcld .pc-nhan.loi{color:var(--pc-loi)}.pcld .pc-nhan.tin{color:var(--pc-tin)}.pcld .pc-nhan.mo{color:var(--pc-mo)}",
            ".pcld .pc-tinmoi{font-size:12px;font-weight:700;color:#fff;background:var(--pc-loi);border-radius:999px;padding:1px 7px}",
            ".pcld .pc-thao{display:flex;flex-wrap:wrap;gap:8px;justify-content:flex-end;flex:0 0 auto}",
            ".pcld .pc-rong{padding:40px 10px;text-align:center;color:var(--pc-mo)}",
            ".pcld .pc-da{cursor:pointer}.pcld .pc-da:hover{border-color:var(--pc-c)}",
            ".pcld .pc-moi{border-top:1px dashed var(--pc-vien);padding:8px 2px;font-size:13px}",
            ".pcld .pc-moi i{width:18px;color:var(--pc-c)}",
            ".pcld .pc-tg{list-style:none;margin:0;padding:0 0 0 6px;border-left:2px solid var(--pc-vien)}",
            ".pcld .pc-tg li{position:relative;padding:0 0 12px 18px}.pcld .pc-tg li i{position:absolute;left:-11px;top:1px;background:var(--bg-card, #fff);color:var(--pc-c);width:20px;text-align:center}",
            ".pcld .pc-tg li.YKIEN i{color:var(--pc-tin)}.pcld .pc-tg li.NGHI i,.pcld .pc-tg li.TUCHOI i,.pcld .pc-tg li.THUHOI i{color:var(--pc-loi)}.pcld .pc-tg li.TRALAI i{color:var(--pc-canh)}",
            ".pcld .pc-tn{display:flex;flex-direction:column;gap:8px;max-height:46vh;overflow:auto;padding:4px}",
            ".pcld .pc-bong{max-width:85%;padding:8px 12px;border-radius:12px;line-height:1.45;white-space:pre-wrap;word-break:break-word}",
            ".pcld .pc-bong.QL{align-self:flex-end;background:var(--primary-color-soft,color-mix(in srgb,var(--pc-c) 10%,var(--bg-card,#fff)))}.pcld .pc-bong.LD{align-self:flex-start;background:var(--bg-body, #f3f4f6)}",
            ".pcld .pc-bong small{display:block;color:var(--pc-mo);font-size:12px;margin-top:2px}",
            ".pcld textarea{width:100%;min-height:72px;border:1px solid var(--pc-vien);border-radius:var(--sb-bo-o,8px);padding:8px 12px;resize:vertical}",
            ".pcld .pc-o{display:flex;flex-direction:column;gap:4px;flex:1 1 180px}.pcld .pc-o input,.pcld .pc-o select{min-height:41px;border:1px solid var(--pc-vien);border-radius:var(--sb-bo-o,8px);padding:6px 10px}",
            ".pcld .pc-chon{display:flex;gap:10px;align-items:center;padding:8px 10px;border:1px solid var(--pc-vien);border-radius:var(--sb-bo-o,8px);cursor:pointer;min-height:41px}",
            ".pcld .pc-chon input{width:20px;height:20px}",
            ".pcld .pc-h{font-weight:700;margin:12px 0 8px}",
            /* cửa sổ */
            ".pcld-nen{position:fixed;inset:0;z-index:10050;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}",
            ".pcld-hop{background:var(--background-color-1,#fff);border-radius:var(--sb-bo-khung,10px);width:min(1100px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}",
            ".pcld-hop.nho{width:min(640px,100%)}",
            ".pcld-dau{display:flex;align-items:center;gap:10px;padding:10px 14px;border-bottom:1px solid var(--border-color, #e5e7eb)}",
            ".pcld-dau h5{margin:0;font-weight:700;flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}",
            ".pcld-x{width:41px;height:41px;border:0;background:transparent;font-size:22px;line-height:1;cursor:pointer;color:var(--text-muted, #6b7280);border-radius:8px}.pcld-x:hover{background:var(--bg-body, #f3f4f6)}",
            ".pcld-than{padding:12px 14px;overflow:auto;flex:1 1 auto}",
            ".pcld-chan{display:flex;gap:8px;justify-content:flex-end;padding:10px 14px;border-top:1px solid var(--border-color, #e5e7eb)}",
            ".pcld-ngan{display:flex;flex-direction:column;height:100%;min-height:0}.pcld-ngan>.pcld-than{flex:1 1 auto;min-height:0}.pcld-ngan>.pcld-chan{flex:none}",
            ".pcld-ngan-dau{flex:none;display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:space-between;padding:8px 14px;border-bottom:1px solid var(--border-color, #e5e7eb)}",
            "@media (max-width:767.98px){",
            " .pcld-nen{padding:0}.pcld-hop,.pcld-hop.nho{width:100%;height:100%;max-height:none;border-radius:0}",
            " .pcld .pc-dong{flex-wrap:wrap}.pcld .pc-noi{flex:1 1 calc(100% - 52px)}.pcld .pc-thao{flex:1 1 100%;justify-content:stretch}.pcld .pc-thao .pc-nut{flex:1 1 0}",
            /* 06/12: nút của từng người MỘT hàng (Nhắn tin · Thẻ QR · Cho nghỉ) → thẻ người thấp ~1/3, thấy nhiều người hơn */
            " .pcld .pc-thao{flex-wrap:nowrap}.pcld .pc-thao .pc-nut{min-width:0;padding:6px 6px;font-size:13px;gap:5px}",
            " .pcld .pc-cong .pc-nut{flex:1 1 calc(50% - 8px)}.pcld .pc-tim{flex:1 1 100%}",
            " .pcld-chan .pc-nut{flex:1 1 0}",
            "}"
        ].join("\n");
        document.head.appendChild(s);
    }

    /* ---------- cửa sổ nổi dùng chung (✕ / Esc / bấm nền) ---------- */
    function hop(tieuDe, nho) {
        css();
        var nen = document.createElement("div"); nen.className = "pcld-nen";
        nen.innerHTML = "<div class='pcld-hop" + (nho ? " nho" : "") + "' role='dialog' aria-modal='true'><div class='pcld-dau'><h5></h5><button type='button' class='pcld-x' aria-label='Đóng' title='Đóng (Esc)'>&times;</button></div><div class='pcld-than pcld'></div></div>";
        nen.querySelector("h5").textContent = tieuDe || "";
        document.body.appendChild(nen);
        var o = { nen: nen, than: nen.querySelector(".pcld-than"), dau: nen.querySelector("h5"), khiDong: null };
        var esc1 = function (e) { if (e.key === "Escape" && nen.parentNode && nen === [].slice.call(document.querySelectorAll(".pcld-nen")).pop()) { e.stopPropagation(); o.dong(); } };
        o.dong = function () { document.removeEventListener("keydown", esc1, true); if (nen.parentNode) nen.remove(); if (o.khiDong) o.khiDong(); };
        nen.querySelector(".pcld-x").onclick = o.dong;
        nen.addEventListener("mousedown", function (e) { if (e.target === nen) o.dong(); });
        document.addEventListener("keydown", esc1, true);
        o.chan = function (html) { var c = document.createElement("div"); c.className = "pcld-chan pcld"; c.innerHTML = html; nen.querySelector(".pcld-hop").appendChild(c); return c; };
        return o;
    }
    /* 06/12 (ngăn xem): chi tiết MỘT người (dòng thời gian + tin nhắn) mở ở NGĂN KÉO TRƯỢT PHẢI dùng chung (SBNganKeo, sb-khung.js)
       thay hộp nổi che danh sách — cùng giao diện { than, chan, khiDong, dong } như hop(); nội dung & endpoint giữ nguyên.
       duyet: hàm mở màn duyệt đăng ký (chỉ người Chờ duyệt / Trả lại sửa). Không có SBNganKeo → trả null (dùng hop như cũ). */
    function ngan(tieuDe, duyet) {
        if (!window.SBNganKeo) return null;
        css();
        var bo = document.createElement("div"); bo.className = "pcld-ngan";
        bo.innerHTML = (duyet ? "<div class='pcld-ngan-dau pcld'><span class='pc-phu'>Đăng ký đang chờ duyệt</span><button type='button' class='pc-nut xanh'><i class='fas fa-user-check'></i>Duyệt đăng ký</button></div>" : "") +
            "<div class='pcld-than pcld'></div>";
        var goc = SBNganKeo.mo({ tieuDe: tieuDe, html: bo, rong: 720 });
        if (goc && goc.classList) goc.classList.add("co-iframe");   // bỏ đệm thân ngăn kéo: .pcld-than tự cuộn, chân ghim đáy
        var nk = goc && goc.closest ? goc.closest(".sbk-nk") : null;
        var o = { than: bo.querySelector(".pcld-than"), khiDong: null, laNgan: true }, dangMo = true, theo = null;
        function xong() { if (!dangMo) return; dangMo = false; if (theo) theo.disconnect(); window.removeEventListener("keydown", esc1, true); if (o.khiDong) o.khiDong(); }
        // Esc bắt ở window (pha capture) — TRƯỚC Esc của cửa sổ .pcld-nen bên dưới — chỉ đóng ngăn kéo
        function esc1(e) { if (e.key === "Escape" && dangMo) { e.preventDefault(); e.stopPropagation(); SBNganKeo.dong(); } }
        window.addEventListener("keydown", esc1, true);
        if (nk && window.MutationObserver) {   // đóng bằng ✕ / bấm nền / mở ngăn khác → gọi khiDong như hop()
            var daHien = false;
            theo = new MutationObserver(function () { var hien = nk.classList.contains("hien"); if (hien) daHien = true; if (!bo.isConnected || nk.hidden || (daHien && !hien)) xong(); });
            theo.observe(nk, { attributes: true, attributeFilter: ["class", "hidden"] }); theo.observe(goc, { childList: true });
            setTimeout(function () { if (theo && !SBNganKeo.dangMo()) xong(); }, 400);
        }
        o.dong = function () { if (dangMo) SBNganKeo.dong(); xong(); };
        o.chan = function (html) { var c = document.createElement("div"); c.className = "pcld-chan pcld"; c.innerHTML = html; bo.appendChild(c); return c; };
        if (duyet) bo.querySelector(".pcld-ngan-dau button").onclick = function () { o.dong(); setTimeout(duyet, 220); };
        return o;
    }
    function hoiLyDo(tieuDe, nhan, nutCo, nguyHiem, coNgay) {
        return new Promise(function (ok) {
            var h = hop(tieuDe, true), xong = false;
            h.than.innerHTML = "<div class='pc-o'><label>" + esc(nhan) + "</label><textarea maxlength='300'></textarea></div>" +
                (coNgay ? "<div class='pc-hang' style='margin-top:10px'><div class='pc-o'><label>Làm đến hết ngày</label><input type='date'></div></div>" : "");
            var c = h.chan("<button type='button' class='pc-nut'>Huỷ</button><button type='button' class='pc-nut " + (nguyHiem ? "do" : "chinh") + "'>" + esc(nutCo) + "</button>");
            var ta = h.than.querySelector("textarea"), dt = h.than.querySelector("input[type=date]");
            if (dt) { var d = new Date(); dt.value = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); dt.max = dt.value; }
            setTimeout(function () { ta.focus(); }, 30);
            h.khiDong = function () { if (!xong) ok(null); };
            c.querySelectorAll("button")[0].onclick = h.dong;
            c.querySelectorAll("button")[1].onclick = function () {
                if (ta.value.trim().length < 3) { bao("Nhập lý do (ít nhất 3 ký tự).", true); ta.focus(); return; }
                xong = true; h.dong(); ok({ LyDo: ta.value.trim(), LamDen: dt ? dt.value : null });
            };
        });
    }

    /* =============================== MÀN 1 DỰ ÁN =============================== */
    function DuAn(host, duAnId, opt) {
        css();
        opt = opt || {};
        var st = { loc: "", tim: "", d: null };
        host.classList.add("pcld");
        host.innerHTML = "<div class='pc-rong'>Đang tải người lao động…</div>";
        function q(s) { return host.querySelector(s); }

        function tai() {
            return goi("ds", { DuAnId: duAnId }).then(function (d) { st.d = d; if (opt.khiTai) opt.khiTai(d); pcDuocDA(duAnId).then(function (ok) { st.pcDuoc = ok; ve(); taiLh(); }); },
                function (e) { host.innerHTML = "<div class='pc-rong' style='color:var(--pc-loi)'>" + esc(e.message) + "</div>"; });
        }
        /* 07/12: thiếu / sai CCCD · SĐT → chip «⚠ Thiếu …» cạnh tên, bấm bổ sung tại chỗ (SBCcSua.lienHe, sb-cc-suanhanh.js) */
        function taiLh() {
            st.lh = {}; if (!window.SBCcSua || !SBCcSua.lienHeDs || !st.d) return;
            var ns = [], dk = [];
            (st.d.Ds || []).forEach(function (x) { if (x.Kieu === "DK" && x.DangKyId) dk.push(x.DangKyId); else if (x.NhanSuId) ns.push(x.NhanSuId); });
            SBCcSua.lienHeDs(duAnId, ns, dk).then(function (m) { st.lh = m || {}; if (host.isConnected && q(".pc-ds")) veDs(); });
        }
        function chipLh(x) {
            var r = st.lh && st.lh[String(x.Kieu === "DK" ? x.DangKyId : x.NhanSuId || "").toLowerCase()];
            return r && r.CoQuyen && window.SBCcSua ? " " + SBCcSua.chipThieu(duAnId, r, x.Kieu === "DK" ? "DK" : "NS") : "";
        }
        document.addEventListener("sb:lienhe", function nghe(e) {
            if (!host.isConnected) { document.removeEventListener("sb:lienhe", nghe); return; }
            var id = String((e.detail || {}).id || "").toLowerCase();
            if (st.d && (st.d.Ds || []).some(function (x) { return String(x.NhanSuId || "").toLowerCase() === id || String(x.DangKyId || "").toLowerCase() === id; })) tai();
        });
        function dem(tt) { return (st.d.Ds || []).filter(function (x) { return tt === "" || x.TrangThai === tt; }).length; }
        function ve() {
            var d = st.d, coDuoc = st.pcDuoc !== false, coSua = (d.Quyen & 2) === 2 && coDuoc;
            var chip = function (tt, ten, cls) { var n = tt === "TIN" ? d.TinMoi : dem(tt); if (tt !== "" && tt !== "DANGLAM" && !n) return ""; return "<button type='button' class='pc-chip " + (cls || "") + (st.loc === tt ? " on" : "") + "' data-loc='" + tt + "'>" + ten + " <b>" + n + "</b></button>"; };
            host.innerHTML =
                "<div class='pc-hang'>" + chip("", "Tất cả") + chip("CHO", "Chờ duyệt", "canh") + chip("TRALAI", "Trả lại sửa", "canh") + chip("DANGLAM", "Đang làm") +
                chip("SAPVAO", "Sắp vào", "tin") + chip("DANGHI", "Đã nghỉ") + chip("TUCHOI", "Từ chối", "loi") + chip("TIN", "Ý kiến mới", "tin") + "<button type='button' class='pc-chip' data-l='tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt'></i></button></div>" +
                "<div class='pc-hang pc-cong'><input type='search' class='pc-tim' placeholder='Tìm tên, mã, SĐT…' value='" + esc(st.tim) + "'>" +
                (coSua ? "<button type='button' class='pc-nut' data-l='them' data-sb-cung='nl' title='Bổ sung người lao động vào dự án'><i class='fas fa-user-plus'></i>Bổ sung</button>" : "") +
                (coDuoc ? "<button type='button' class='pc-nut' data-l='duyet' title='Duyệt danh sách đăng ký'><i class='fas fa-user-check'></i>Duyệt đăng ký</button>" : "") +
                "<button type='button' class='pc-nut' data-l='cham' title='Theo dõi chấm công dự án'><i class='fas fa-clipboard-check'></i>Chấm công</button>" +
                (coDuoc ? "<button type='button' class='pc-nut' data-l='phanbo' data-sb-cung='pv' title='Giao công việc được trả công + mức công cho người lao động (Nhân lực dự án & phân bổ)'><i class='fas fa-th'></i>Phân bổ việc</button>" : "") +
                // 06/12/2026 — tạo nhanh công việc danh mục rồi mở Phân bổ việc với cột vừa tạo để giao ngay (sb-cv-taonhanh.js)
                (coDuoc && window.SBCvTaoNhanh ? "<button type='button' class='pc-nut' data-l='cvmoi' title='Tạo nhanh công việc mới trong danh mục Công việc rồi giao cho người lao động'><i class='fas fa-plus'></i>Công việc mới</button>" : "") +
                "<button type='button' class='pc-nut' data-l='qr' title='Mã QR dự án — in, gửi Zalo, khoá / phát hành mã mới'><i class='fas fa-qrcode'></i>Mã QR</button>" +
                "<button type='button' class='pc-nut' data-l='tb' title='Gửi thông báo cho cả dự án'><i class='fas fa-bullhorn'></i>Thông báo</button>" +
                "</div>" +
                "<div class='pc-ds'></div>";
            host.querySelectorAll("[data-loc]").forEach(function (b) { b.onclick = function () { st.loc = b.getAttribute("data-loc"); ve(); }; });
            var ti = q(".pc-tim"); ti.oninput = function () { st.tim = ti.value; veDs(); };
            host.querySelectorAll("[data-l]").forEach(function (b) { b.onclick = function () { lenh(b.getAttribute("data-l")); }; });
            veDs();
        }
        function veDs() {
            var d = st.d, coDuoc = st.pcDuoc !== false, coSua = (d.Quyen & 2) === 2 && coDuoc, tim = (st.tim || "").toLowerCase().trim();
            var ds = (d.Ds || []).filter(function (x) {
                if (st.loc === "TIN") { if (!x.TinMoi) return false; } else if (st.loc && x.TrangThai !== st.loc) return false;
                return !tim || sbCo([x.HoTen, x.MaNV, x.SDT, x.ToTen].join(" "), tim);
            });
            var el = q(".pc-ds");
            if (!ds.length) { el.innerHTML = "<div class='pc-rong'>" + ((d.Ds || []).length ? "Không có người phù hợp bộ lọc." : "Chưa có người lao động. Gửi mã QR dự án qua Zalo để người lao động tự đăng ký, hoặc bấm «Bổ sung người lao động».") + "</div>"; return; }
            el.innerHTML = ds.map(function (x, i) {
                var t = TT[x.TrangThai] || [x.TrangThai, "mo"], phu = [], tg = [];
                if (x.Khoi && KHOI[x.Khoi]) phu.push(KHOI[x.Khoi]);
                if (x.MaNV) phu.push(esc(x.MaNV)); if (x.SDT) phu.push(esc(x.SDT) + zl(x.SDT)); if (x.ToTen) phu.push("Tổ " + esc(x.ToTen)); if (x.VaiTro) phu.push(esc(x.VaiTro));
                if (x.NgayDangKy) tg.push("Đăng ký " + ngay(x.NgayDangKy, 1));
                if (x.TrangThai === "TRALAI") tg.push("<b style='color:var(--pc-canh)'>Trả lại " + ngay(x.NgayDuyet, 1) + (x.NguoiDuyet ? " bởi " + esc(x.NguoiDuyet) : "") + "</b>" + (x.LyDo ? ": " + esc(x.LyDo) : ""));
                else if (x.TrangThai === "TUCHOI") tg.push("<b style='color:var(--pc-loi)'>Từ chối " + ngay(x.NgayDuyet, 1) + (x.NguoiDuyet ? " bởi " + esc(x.NguoiDuyet) : "") + "</b>" + (x.LyDo ? ": " + esc(x.LyDo) : ""));
                else if (x.NgayDuyet) tg.push("Duyệt " + ngay(x.NgayDuyet, 1) + (x.NguoiDuyet ? " bởi " + esc(x.NguoiDuyet) : ""));
                if (x.SuKien === "NGHI") tg.push("<b style='color:var(--pc-loi)'>Cho nghỉ " + ngay(x.SuKienLuc, 1) + (x.SuKienNguoi ? " bởi " + esc(x.SuKienNguoi) : "") + "</b>");
                else if (x.SuKien === "NHANLAI") tg.push("Nhận lại " + ngay(x.SuKienLuc, 1));
                else if (!x.NgayDangKy && x.NgayVao && x.Kieu === "NS") tg.push("Vào dự án " + ngay(x.NgayVao));
                if (x.DenNgay && x.TrangThai !== "CHO") tg.push("đến " + ngay(x.DenNgay));
                if (x.NgayCuoi) tg.push("Công gần nhất " + ngay(x.NgayCuoi) + " · " + (x.SoNgay30 || 0) + " ngày/30");
                else if (x.Kieu === "NS" || x.TrangThai === "CHO") tg.push("Chưa có ngày công");
                var nut = ["<button type='button' class='pc-nut' data-a='xem' data-i='" + i + "' title='Lịch sử + nhắn tin với người lao động'><i class='fas fa-comments'></i>Nhắn tin</button>"];
                if (coDuoc && (x.TrangThai === "CHO" || x.TrangThai === "TRALAI")) nut.push("<button type='button' class='pc-nut xanh' data-a='duyet' data-i='" + i + "'><i class='fas fa-user-check'></i>Duyệt</button>");
                if (coSua && x.Kieu === "NS" && (x.TrangThai === "DANGLAM" || x.TrangThai === "SAPVAO")) {
                    nut.push("<button type='button' class='pc-nut' data-a='the' data-i='" + i + "' title='Cấp / gửi thẻ QR cá nhân qua Zalo'><i class='fas fa-id-card'></i>Thẻ QR</button>");
                    nut.push("<button type='button' class='pc-nut do' data-a='nghi' data-i='" + i + "'><i class='fas fa-user-slash'></i>Cho nghỉ</button>");
                }
                if (coSua && x.Kieu === "NS" && x.TrangThai === "DANGHI") nut.push("<button type='button' class='pc-nut xanh' data-a='nhanlai' data-i='" + i + "'><i class='fas fa-user-check'></i>Nhận lại</button>");
                return "<div class='pc-dong " + esc(x.TrangThai) + "'><div class='pc-av'>" + esc(tat(x.HoTen)) + "</div>" +
                    (x.Kieu === "NS" && x.NhanSuId && window.SBChamNhanh && SBChamNhanh.qrNguoi ? SBChamNhanh.qrNguoi(x.NhanSuId, duAnId || x.DuAnId) : "") +   // 07/12: thẻ QR riêng luôn hiện cạnh tên (chưa phát thẻ → ô tự ẩn)
                    "<div class='pc-noi'>" +
                    "<div class='pc-ten'>" + esc(x.HoTen) + " <span class='pc-nhan " + t[1] + "'>" + t[0] + "</span>" +
                    (x.CoThe ? " <i class='fas fa-qrcode' style='color:var(--pc-tot)' title='Đã có thẻ QR / điện thoại chấm công'></i>" : "") +
                    (x.TinMoi ? " <span class='pc-tinmoi' title='Ý kiến chưa xem'>" + x.TinMoi + "</span>" : "") + chipLh(x) + "</div>" +
                    "<div class='pc-phu'>" + phu.join(" · ") + "</div><div class='pc-phu'>" + tg.join(" · ") + "</div></div>" +
                    "<div class='pc-thao'>" + nut.join("") + "</div></div>";
            }).join("");
            el.querySelectorAll("[data-a]").forEach(function (b) { b.onclick = function () { hanhDong(b.getAttribute("data-a"), ds[+b.getAttribute("data-i")]); }; });
        }
        // 05/12/2026 — Phân bổ nhanh người lao động ↔ công việc (sb-phanbo.js, nạp khi cần; quyền màn Cấu hình nhân sự)
        function moPhanBo(hienCv) {
            if (window.SBPhanBo) return SBPhanBo.mo({ duAnId: duAnId, hienCv: hienCv });
            var s = document.createElement("script"); s.src = "/js/sb-phanbo.js?v=1313av";
            s.onload = function () { SBPhanBo.mo({ duAnId: duAnId, hienCv: hienCv }); }; s.onerror = function () { bao("Không nạp được màn phân bổ.", true); };
            document.head.appendChild(s);
        }
        /* 06/12: màn Chấm công nhanh (.cn z 1060) và khung mã QR (.cn-xem z 1070) nằm DƯỚI cửa sổ này (z 10050)
           → bấm như không có gì. Tạm hạ mọi .pcld-nen khi các màn đó đang mở, đóng hết thì trả lại. */
        function nhuong(fn) {
            // 09/12: gồm cả ngăn kéo SBNganKeo (.sbk-nk) khi Người lao động nhúng trong ngăn ở màn Phân công — trước đây cửa sổ Chấm công nhanh (z 1060) mở NẰM DƯỚI ngăn, bị che nửa phải
            var ds = [].slice.call(document.querySelectorAll(".pcld-nen, .sbk-nk:not([hidden])"));
            var con = function () { return document.querySelector(".cn:not(.cn-nhung), .cn-xem"); };
            var tra = function () { ds.forEach(function (n) { n.style.zIndex = ""; }); };
            ds.forEach(function (n) { n.style.zIndex = "1050"; });
            fn();
            setTimeout(function () {
                if (!con()) return tra();
                var mo = new MutationObserver(function () { if (!con()) { mo.disconnect(); tra(); } });
                mo.observe(document.body, { childList: true });
            }, 60);
        }
        function moCham(tab) { if (window.SBChamNhanh) nhuong(function () { SBChamNhanh.mo({ duAnId: duAnId, tab: tab }); }); else bao("Chưa nạp màn chấm công.", true); }
        function lenh(l) {
            if (l === "tai") return tai();
            if (l === "duyet") return moCham("duyet");
            if (l === "cham") return moCham("tq");
            if (l === "qr") {
                if (opt.moTabQr) return opt.moTabQr();
                if (st.d.MaDiem && window.SBChamNhanh && SBChamNhanh.xemMa) return nhuong(function () { SBChamNhanh.xemMa(duAnId, st.d.MaDiem); });
                return moCham("the");
            }
            if (l === "tb") return hoiThoai(null);
            if (l === "phanbo") return moPhanBo();
            if (l === "cvmoi") return SBCvTaoNhanh.mo({ duAnId: duAnId, khiXong: function (cv) { moPhanBo(cv); } });
            if (l === "them") return boSung();
        }
        function hanhDong(a, x) {
            if (a === "xem") return hoiThoai(x);
            if (a === "duyet") return moCham("duyet");
            if (a === "the") return moCham("the");
            if (a === "nghi") return hoiLyDo("Cho nghỉ · " + x.HoTen, "Lý do không cho làm nữa (ghi vào lịch sử)", "Cho nghỉ", true, true).then(function (r) {
                if (!r) return;
                goi("nghi", { DuAnId: duAnId, NhanSuId: x.NhanSuId, LyDo: r.LyDo, LamDen: r.LamDen }).then(function (k) {
                    bao("Đã cho nghỉ " + x.HoTen + (k && k.SoThe ? " · thu hồi " + k.SoThe + " thẻ/điện thoại" : "") + "."); tai();
                }, function (e) { bao(e.message, true); });
            });
            if (a === "nhanlai") return hoiLyDo("Nhận lại · " + x.HoTen, "Ghi chú (vd: đã trao đổi, cho làm lại từ hôm nay)", "Nhận lại", false).then(function (r) {
                if (!r) return;
                goi("nhanlai", { DuAnId: duAnId, NhanSuId: x.NhanSuId, LyDo: r.LyDo }).then(function () { bao("Đã nhận lại " + x.HoTen + ". Cấp lại thẻ QR nếu cần."); tai(); }, function (e) { bao(e.message, true); });
            });
        }

        /* --- lịch sử + hội thoại 1 người (hoặc thông báo cả dự án khi x = null) --- */
        function hoiThoai(x) {
            var h = (x && ngan(x.HoTen, (x.TrangThai === "CHO" || x.TrangThai === "TRALAI") ? function () { moCham("duyet"); } : null)) || hop(x ? x.HoTen : "Thông báo cả dự án · " + (st.d.MaDuAn || ""), false), tham = { DuAnId: duAnId };   // 06/12: một người → ngăn kéo phải
            if (x) { if (x.NhanSuId) tham.NhanSuId = x.NhanSuId; else tham.DangKyId = x.DangKyId; }
            h.than.innerHTML = (x ? "<div class='pc-hang' style='align-items:flex-start'><div style='flex:1 1 320px;min-width:0'><div class='pc-h'>Dòng thời gian</div><ul class='pc-tg'><li>Đang tải…</li></ul></div>" +
                "<div style='flex:1 1 360px;min-width:0'><div class='pc-h'>Tin nhắn · ý kiến</div><div class='pc-tn'></div></div></div>"
                : "<div class='pc-phu' style='margin-bottom:8px'>Mọi người lao động của dự án thấy thông báo này khi mở trang chấm công (quét mã QR). Ý kiến người lao động gửi về hiện ở từng người.</div><div class='pc-tn'></div>");
            var coSua = (st.d.Quyen & 2) === 2;
            if (coSua) {
                var c = h.chan("<textarea maxlength='1000' placeholder='" + (x ? "Nhắn cho " + esc(x.HoTen) + "…" : "Nội dung thông báo cho cả dự án (giờ tập trung, nhắc chấm công…)") + "' style='flex:1 1 auto;min-height:44px'></textarea><button type='button' class='pc-nut chinh'><i class='fas fa-paper-plane'></i>Gửi</button>");
                c.style.alignItems = "flex-end";
                var ta = c.querySelector("textarea");
                c.querySelector("button").onclick = function () {
                    var nd = ta.value.trim(); if (nd.length < 2) { ta.focus(); return; }
                    var b = this; b.disabled = true;
                    goi("tn-gui", Object.assign({ NoiDung: nd }, tham)).then(function (ds) { ta.value = ""; veTin(ds); bao("Đã gửi."); }, function (e) { bao(e.message, true); }).then(function () { b.disabled = false; });
                };
            }
            function veTin(ds) {
                var el = h.than.querySelector(".pc-tn");
                ds = (ds || []).filter(function (m) { return x ? true : (!m.NhanSuId && !m.DangKyId); });
                el.innerHTML = ds.length ? ds.slice().reverse().map(function (m) {
                    return "<div class='pc-bong " + esc(m.Chieu) + "'>" + esc(m.NoiDung) + "<small>" + (m.Chieu === "LD" ? esc(m.Nguoi || "Người lao động") : esc(m.NguoiGui || "Quản lý") + (m.Nguoi === "Cả dự án" && x ? " · cả dự án" : "")) +
                        " · " + ngay(m.ThoiGian, 1) + (m.Chieu === "QL" && m.NhanSuId ? (m.DaXem ? " · ✓ đã xem" : " · chưa xem") : "") + "</small></div>";
                }).join("") : "<div class='pc-rong' style='padding:20px'>Chưa có tin nhắn.</div>";
                el.scrollTop = el.scrollHeight;
            }
            goi("tn-ds", tham).then(veTin, function (e) { h.than.querySelector(".pc-tn").innerHTML = "<div class='pc-rong'>" + esc(e.message) + "</div>"; });
            if (x) goi("ls", tham).then(function (ds) {
                h.than.querySelector(".pc-tg").innerHTML = (ds || []).map(function (e) {
                    var s = SK[e.Loai] || ["fa-circle", e.Loai];
                    return "<li class='" + esc(e.Loai) + "'><i class='fas " + s[0] + "'></i><b>" + s[1] + "</b> · " + ngay(e.ThoiGian, 1) + (e.Nguoi ? " · " + esc(e.Nguoi) : "") +
                        (e.NoiDung ? "<div class='pc-phu'>" + esc(e.NoiDung) + "</div>" : "") + "</li>";
                }).join("") || "<li>Chưa có sự kiện.</li>";
            }, function (e) { h.than.querySelector(".pc-tg").innerHTML = "<li>" + esc(e.message) + "</li>"; });
            h.khiDong = function () { if (x && x.TinMoi) tai(); };
        }

        /* --- bổ sung người lao động từ hồ sơ nhân sự --- */
        function boSung() {
            var h = hop("Bổ sung người lao động · " + (st.d.MaDuAn || ""), true), chon = {}, hen;
            var homNay = new Date(), hn = homNay.getFullYear() + "-" + ("0" + (homNay.getMonth() + 1)).slice(-2) + "-" + ("0" + homNay.getDate()).slice(-2);
            h.than.innerHTML = "<input type='search' class='pc-tim' style='width:100%' placeholder='Gõ tên, mã nhân sự hoặc SĐT (ít nhất 2 ký tự)…'>" +
                "<div class='pc-phu' style='margin:6px 0 10px'>Thời vụ / CTV vào danh sách nhân lực dự án (điểm danh, sổ SHSL). Nhân viên chính thức mở đợt làm việc tại dự án theo ngày dưới đây. Người chưa có hồ sơ: gửi mã QR để tự đăng ký.</div>" +
                "<div class='pc-ds' style='min-height:120px'></div>" +
                "<div class='pc-hang' style='margin-top:10px'><div class='pc-o'><label>Từ ngày (chính thức)</label><input type='date' class='tu' value='" + hn + "'></div>" +
                "<div class='pc-o'><label>Đến ngày</label><input type='date' class='den'></div><div class='pc-o'><label>Vai trò</label><input type='text' class='vt' maxlength='200' placeholder='vd: Chỉ huy hiện trường'></div></div>";
            var c = h.chan("<button type='button' class='pc-nut'>Đóng</button><button type='button' class='pc-nut chinh' disabled>Thêm vào dự án</button>");
            var ti = h.than.querySelector(".pc-tim"), el = h.than.querySelector(".pc-ds"), nutThem = c.querySelectorAll("button")[1];
            setTimeout(function () { ti.focus(); }, 30);
            c.querySelectorAll("button")[0].onclick = h.dong;
            function capNhat() { var n = Object.keys(chon).length; nutThem.disabled = !n; nutThem.textContent = n ? "Thêm " + n + " người vào dự án" : "Thêm vào dự án"; }
            ti.oninput = function () {
                clearTimeout(hen);
                hen = setTimeout(function () {
                    if (ti.value.trim().length < 2) { el.innerHTML = ""; return; }
                    goi("tim", { DuAnId: duAnId, Tu: ti.value.trim() }).then(function (ds) {
                        el.innerHTML = (ds || []).map(function (x, i) {
                            return "<label class='pc-chon'><input type='checkbox' data-i='" + i + "'" + (chon[x.NhanSuId] ? " checked" : "") + "><span><b>" + esc(x.HoTen) + "</b><div class='pc-phu'>" +
                                [x.MaNV, x.SDT, KHOI[x.Khoi] || "", x.PhongBan].filter(Boolean).map(esc).join(" · ") + zl(x.SDT) + "</div></span></label>";
                        }).join("") || "<div class='pc-rong' style='padding:16px'>Không tìm thấy (hoặc đã có trong dự án).</div>";
                        el.querySelectorAll("input[type=checkbox]").forEach(function (cb) { cb.onchange = function () { var x = ds[+cb.getAttribute("data-i")]; if (cb.checked) chon[x.NhanSuId] = x; else delete chon[x.NhanSuId]; capNhat(); }; });
                    }, function (e) { el.innerHTML = "<div class='pc-rong'>" + esc(e.message) + "</div>"; });
                }, 300);
            };
            nutThem.onclick = function () {
                nutThem.disabled = true;
                goi("them", { DuAnId: duAnId, NhanSuIds: Object.keys(chon), TuNgay: h.than.querySelector(".tu").value || null, DenNgay: h.than.querySelector(".den").value || null, VaiTro: h.than.querySelector(".vt").value || null })
                    .then(function (k) { bao("Đã bổ sung " + (k && k.SoNguoi || 0) + " người vào dự án."); h.dong(); tai(); }, function (e) { bao(e.message, true); capNhat(); });
            };
        }
        tai();
        return { taiLai: tai };
    }

    /* =============================== TỔNG HỢP CÁC DỰ ÁN CỦA TÔI =============================== */
    function TongHop(host, moDuAn) {
        css(); host.classList.add("pcld");
        host.innerHTML = "<div class='pc-rong'>Đang tải…</div>";
        goi("tq", {}).then(function (d) {
            var ds = d.DuAn || [], moi = d.MoiNhat || [];
            if (!ds.length) { host.innerHTML = "<div class='pc-rong'>Bạn chưa được phân công quản lý người lao động ở dự án nào (chủ trì dự án hoặc CEO phân công ở tab Chấm công của dự án).</div>"; return; }
            host.innerHTML = "<div class='pc-hang'><input type='search' class='pc-tim' placeholder='Tìm dự án…'>" +
                "<button type='button' class='pc-nut' data-l='cham'><i class='fas fa-clipboard-check'></i>Theo dõi chấm công mọi dự án</button></div>" +
                "<div class='pc-hang' style='align-items:flex-start'><div class='pc-ds' style='flex:2 1 420px;min-width:0'></div>" +
                "<div style='flex:1 1 300px;min-width:0'><div class='pc-h' style='margin-top:0'>Mới nhất 30 ngày</div><div class='pc-moiDs'></div></div></div>";
            host.querySelector("[data-l=cham]").onclick = function () { if (window.SBChamNhanh) SBChamNhanh.mo({ tab: "all" }); };
            // 08/12 GỘP — nhóm «Dự án của tôi» theo 3 vai: chủ trì · quản lý chấm công · phối hợp (+ dự án khác cho CEO)
            var VAI = [["CHUTRI", "Tôi chủ trì"], ["CHAMCONG", "Tôi quản lý chấm công"], ["PHOIHOP", "Tôi phối hợp (Tester · Code PH · Test PH)"], ["CEO", "Dự án khác (toàn quyền)"]];
            function dongDA(x) {
                var so = [];
                if (x.ChoDuyet) so.push("<span class='pc-nhan canh'>" + x.ChoDuyet + " chờ duyệt</span>");
                if (x.TraLai) so.push("<span class='pc-nhan canh'>" + x.TraLai + " trả lại</span>");
                if (x.TinMoi) so.push("<span class='pc-nhan tin'>" + x.TinMoi + " ý kiến mới</span>");
                return "<div class='pc-dong pc-da' data-id='" + esc(x.DuAnId) + "' data-ten='" + esc(x.MaDuAn) + "'><div class='pc-av'><i class='fas fa-briefcase'></i></div><div class='pc-noi'>" +
                    "<div class='pc-ten'>" + esc(x.MaDuAn) + " " + so.join(" ") + "</div><div class='pc-phu'>" + esc(x.TenDuAn) + "</div>" +
                    "<div class='pc-phu'>Đang làm " + (x.DangLam || 0) + " · chấm hôm nay " + (x.ChamHomNay || 0) + (x.DangKyGanNhat ? " · đăng ký gần nhất " + ngay(x.DangKyGanNhat, 1) : "") + "</div></div>" +
                    "<div class='pc-thao'><span class='pc-nut'>Mở <i class='fas fa-chevron-right'></i></span></div></div>";
            }
            function veDa(tim) {
                tim = (tim || "").toLowerCase();
                var loc = ds.filter(function (x) { return !tim || (x.MaDuAn + " " + x.TenDuAn).toLowerCase().indexOf(tim) >= 0; });
                var nhieuVai = {}; loc.forEach(function (x) { nhieuVai[x.Vai || "CHAMCONG"] = 1; });
                var dungNhom = Object.keys(nhieuVai).length > 1;   // một vai duy nhất → không cần tiêu đề nhóm
                var html = "";
                VAI.forEach(function (g) {
                    var rows = loc.filter(function (x) { return (x.Vai || "CHAMCONG") === g[0]; });
                    if (!rows.length) return;
                    if (dungNhom) html += "<div class='pc-h' style='margin-top:10px'>" + g[1] + " <b>" + rows.length + "</b></div>";
                    html += rows.map(dongDA).join("");
                });
                host.querySelector(".pc-ds").innerHTML = html || "<div class='pc-rong'>Không có dự án phù hợp.</div>";
                host.querySelectorAll(".pc-da").forEach(function (r) { r.onclick = function () { moDuAn(r.getAttribute("data-id"), r.getAttribute("data-ten")); }; });
            }
            host.querySelector(".pc-tim").oninput = function () { veDa(this.value); };
            veDa("");
            host.querySelector(".pc-moiDs").innerHTML = moi.map(function (e) {
                var s = SK[e.Loai] || ["fa-circle", e.Loai];
                return "<div class='pc-moi pc-da' data-id='" + esc(e.DuAnId) + "' data-ten='" + esc(e.MaDuAn) + "'><i class='fas " + s[0] + "'></i> <b>" + s[1] + "</b> · " + esc(e.HoTen || "") +
                    "<div class='pc-phu'>" + esc(e.MaDuAn) + " · " + ngay(e.ThoiGian, 1) + (e.Nguoi ? " · " + esc(e.Nguoi) : "") + (e.NoiDung ? " — " + esc(e.NoiDung) : "") + "</div></div>";
            }).join("") || "<div class='pc-phu'>Chưa có hoạt động.</div>";
            host.querySelectorAll(".pc-moi").forEach(function (r) { r.onclick = function () { moDuAn(r.getAttribute("data-id"), r.getAttribute("data-ten")); }; });
        }, function (e) { host.innerHTML = "<div class='pc-rong' style='color:var(--pc-loi)'>" + esc(e.message) + "</div>"; });
    }

    function mo(opt) {
        opt = opt || {};
        var h = hop("Người lao động", false);
        function veTongHop() { h.dau.textContent = "Người lao động"; TongHop(h.than, veDuAn); }
        function veDuAn(id, ten) {
            h.dau.innerHTML = (opt.duAnId ? "" : "<button type='button' class='pcld-x' style='font-size:16px' title='Các dự án' aria-label='Quay lại danh sách dự án'><i class='fas fa-arrow-left'></i></button> ") + "Người lao động · " + esc(ten || "");
            var lui = h.dau.querySelector("button"); if (lui) lui.onclick = veTongHop;
            h.than.innerHTML = "<div></div>";
            DuAn(h.than.firstChild, id, { khiTai: function (d) { if (!ten) h.dau.lastChild.textContent = "Người lao động · " + d.MaDuAn; } });
        }
        if (opt.duAnId) veDuAn(opt.duAnId, opt.ten); else veTongHop();
        return h;
    }

    window.SBPcld = {
        mo: mo,
        gan: function (host, duAnId, opt) { if (!host || !duAnId) return null; if (host._pcld && host._pcldId === duAnId) return host._pcld.taiLai(); host._pcldId = duAnId; host._pcld = DuAn(host, duAnId, opt); return host._pcld; }
    };

    // link sâu từ thông báo: /PhanCongDuAn/Index?ld=<DuAnId> | ?ld=1 (tổng hợp)
    function linkSau() {
        var m = /[?&]ld=([0-9a-fA-F-]{36}|1)(&|$)/.exec(location.search);
        if (m && /\/phancongduan/i.test(location.pathname)) setTimeout(function () { mo(m[1] === "1" ? {} : { duAnId: m[1] }); }, 300);
    }
    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", linkSau); else linkSau();
})();

/* =====================================================================================================
   06/12/2026 — SBPcNhanh: bộ chọn nhân sự phân công dự án THAO TÁC NHANH (trên 100 người một lượt).
   Dùng chung: tab «Phân công» popup dự án + phân công ngay trên dòng danh sách dự án (ProjectPartialView).
   - Dòng gọn 36px, nhiều cột → thấy cả trăm người một màn; vẽ một lần, tick chỉ đổi lớp (không vẽ lại).
   - Shift + bấm: chọn / bỏ cả dải · Enter ở ô tìm: tick mọi người khớp · lọc phòng ban rồi «Chọn cả».
   - «Dán danh sách»: dán cột mã / họ tên từ Excel → tick hàng loạt, báo dòng không khớp.
   - Đánh dấu thay đổi (+ thêm / − bỏ) so với lúc mở, «Hoàn tác» về ban đầu.
   Dữ liệu: /TaiKhoan/GetAllByPhongBanId (Id rỗng = tất cả; Id phòng ban = lọc), /TaiKhoan/GetAllForComboboxDonVi.
   ===================================================================================================== */
(function () {
    "use strict";
    if (window.SBPcNhanh) return;
    var G0 = "00000000-0000-0000-0000-000000000000";
    function esc(t) { return String(t == null ? "" : t).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function kd(t) { return String(t || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase().trim(); }
    function tach(t) { t = String(t || ""); var m = t.match(/^(.*?)\s*(?:[-–|]\s*|\()([^()]*?)\)?\s*$/); return m && m[1] ? [m[1].trim(), m[2].trim()] : [t.trim(), ""]; }
    var _tatCa = null, _pb = null, _pbNs = {};
    function layJson(url) { return $.ajax({ url: url, dataType: "json", global: false, cache: false }); }
    function dsTatCa() { if (!_tatCa) _tatCa = layJson("/TaiKhoan/GetAllByPhongBanId?Id=" + G0).then(function (l) { return l || []; }, function () { _tatCa = null; return []; }); return _tatCa; }
    function dsPhongBan() { if (!_pb) _pb = layJson("/TaiKhoan/GetAllForComboboxDonVi").then(function (l) { return l || []; }, function () { _pb = null; return []; }); return _pb; }
    function nsPhongBan(id) { if (!_pbNs[id]) _pbNs[id] = layJson("/TaiKhoan/GetAllByPhongBanId?Id=" + encodeURIComponent(id)).then(function (l) { var s = {}; (l || []).forEach(function (x) { s[x.Value] = 1; }); return s; }, function () { delete _pbNs[id]; return {}; }); return _pbNs[id]; }

    var CSS = "" +
        ".pcn{display:flex;flex-direction:column;gap:8px;min-width:0;font-size:14px}" +
        ".pcn-hang{display:flex;flex-wrap:wrap;align-items:center;gap:8px}" +
        ".pcn-hang>input[type=search]{flex:1 1 220px;min-width:0;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;background:var(--color-white,#fff)}" +
        ".pcn-hang>select{flex:0 1 220px;min-width:0;min-height:41px;padding:0 30px 0 10px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;background-color:var(--color-white,#fff)}" +
        ".pcn-nut{min-height:41px;min-width:max-content;padding:0 12px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);font-weight:600;font-size:13px;cursor:pointer;display:inline-flex;align-items:center;gap:6px}" +
        ".pcn-nut:hover{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3)}" +
        ".pcn-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff)}.pcn-nut.chinh:hover{color:var(--button-primary-text,#fff);filter:brightness(1.06)}" +
        ".pcn-nut:disabled{opacity:.5;cursor:default}.pcn-nut.pcn-icon{width:41px;padding:0;justify-content:center}" +
        ".pcn-seg{display:inline-flex;padding:3px;gap:2px;border-radius:10px;background:var(--primary-color-soft,#eef3fb)}" +
        ".pcn-seg button{min-height:35px;min-width:max-content;padding:0 10px;border:0;border-radius:8px;background:transparent;color:var(--text-color,#4c5768);font-weight:600;font-size:13px;cursor:pointer}" +
        ".pcn-seg button.on{background:var(--color-white,#fff);color:var(--primary-color,#3166b3);box-shadow:0 1px 3px rgba(0,0,0,.12)}" +
        ".pcn-seg b{margin-left:5px}" +
        ".pcn-tom{margin-left:auto;color:var(--font-color,#7a869c);font-size:13px;white-space:nowrap}.pcn-tom b{color:var(--primary-color,#3166b3)}.pcn-tom .them{color:var(--color-success-text,#2e8b57)}.pcn-tom .bo{color:var(--color-danger-text,#c0392b)}" +
        ".pcn-ds{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));grid-auto-rows:max-content;gap:4px 8px;align-content:start;overflow:auto;padding:2px;min-height:240px;user-select:none}" +
        ".pcn-ng{display:flex;align-items:center;gap:8px;margin:0;min-height:36px;padding:0 8px;border:1px solid transparent;border-radius:8px;cursor:pointer;font-weight:400;line-height:1.2;min-width:0;text-align:left}" +
        ".pcn-ng:hover{background:var(--background-color-1,#f5f7fa);border-color:var(--border-color,#dfe5ee)}" +
        ".pcn-ng input{width:18px;height:18px;flex:0 0 auto;margin:0;accent-color:var(--primary-color,#3166b3);pointer-events:none}" +
        ".pcn-ng .t{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--text-title-color,#35445c)}" +
        ".pcn-ng .t small{margin-left:6px;color:var(--font-color,#7a869c);font-size:12px}" +
        ".pcn-ng.chon{background:var(--primary-color-soft,#eef3fb)}.pcn-ng.chon .t{font-weight:600}" +
        ".pcn-ng.them{border-color:var(--success-color,#2e8b57)}.pcn-ng.bo{border-color:var(--danger-color,#c0392b);border-style:dashed}" +
        ".pcn-ng.an{display:none}" +
        ".pcn-ng .t .p{display:block;overflow:hidden;text-overflow:ellipsis;font-size:12px;font-weight:400;line-height:1.35;color:var(--font-color,#7a869c)}.pcn-ng .t .p:empty{display:none}" +
        ".pcn-ng .t .p{white-space:normal;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical}.pcn-ng .t .p em{font-style:normal;color:var(--color-warning-text,#b7791f);white-space:nowrap}.pcn-ng.co-p{padding-top:4px;padding-bottom:4px}" +
        ".pcn-ng .tag{display:none;flex:0 0 auto;padding:0 6px;border-radius:6px;font-size:11px;font-weight:700;line-height:18px}" +
        ".pcn-ng.bo .tag.nghi,.pcn-ng.them .tag.moi{display:inline-block}.pcn-ng .tag.nghi{color:var(--color-danger-text,#c0392b);background:rgba(192,57,43,.1)}.pcn-ng .tag.moi{color:var(--color-success-text,#2e8b57);background:rgba(46,139,87,.12)}" +
        ".pcn-ng.bo .t{text-decoration:line-through;color:var(--font-color,#7a869c)}" +
        ".pcn-rong{grid-column:1/-1;display:flex;align-items:center;justify-content:center;min-height:120px;color:var(--font-color,#7a869c)}" +
        ".pcn-dan{display:none;gap:8px;flex-direction:column}.pcn-dan.mo{display:flex}" +
        ".pcn-dan textarea{min-height:96px;padding:8px 10px;border:1px solid var(--border-color,#dfe5ee);border-radius:8px;font-size:13px;resize:vertical}" +
        ".pcn-dan .kq{font-size:13px;color:var(--font-color,#7a869c)}.pcn-dan .kq b{color:var(--color-danger-text,#c0392b)}" +
        ".pcn-meo{font-size:12px;color:var(--font-color,#7a869c)}" +
        /* 09/12 chế độ GỌN (o.gon): mặc định chỉ hiện người đã chọn; «＋ Thêm người» mở chế độ chọn thêm + người lao động không tài khoản */
        ".pcn-themdau{display:none;align-items:center;gap:8px;flex-wrap:wrap;padding:8px 10px;border-radius:8px;background:var(--primary-color-soft,#eef3fb);font-size:13px;color:var(--text-title-color,#35445c)}" +
        ".pcn-themdau b{color:var(--primary-color,#3166b3)}.pcn-themdau .pcn-nut{margin-left:auto}" +
        ".pcn.gon .pcn-chithem,.pcn.gon .pcn-ld,.pcn.gon [data-loc=tat],.pcn.gon [data-loc=chua]{display:none}" +
        ".pcn.gon.dangthem .pcn-themdau{display:flex}.pcn.gon.dangthem .pcn-chithem{display:inline-flex}.pcn.gon.dangthem .pcn-seg,.pcn.gon.dangthem [data-l=themmo],.pcn.gon.dangthem [data-l=hoan],.pcn.gon.dangthem [data-l=bo]{display:none}" +
        ".pcn.gon.dangthem .pcn-ld{display:flex}.pcn.gon.chixem .pcn-ds .pcn-ng{cursor:default}.pcn.gon.chixem .pcn-ds .pcn-ng input,.pcn.gon.chixem .pcn-chithem,.pcn.gon.chixem.dangthem .pcn-ds,.pcn.gon.chixem.dangthem .pcn-themdau .ns{display:none}" +
        ".pcn-ld{flex-direction:column;gap:6px;padding:10px;border:1px dashed var(--border-color,#dfe5ee);border-radius:10px}" +
        ".pcn-ld .tt{display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-weight:600;color:var(--text-title-color,#35445c)}.pcn-ld .tt small{font-weight:400;color:var(--font-color,#7a869c)}" +
        ".pcn-ld .ds{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:4px 8px;max-height:240px;overflow:auto}" +
        ".pcn-ld .ds .pcn-ng .t .p{white-space:nowrap;display:block}.pcn-ld .rong{color:var(--font-color,#7a869c);font-size:13px;padding:6px 2px}" +
        ".pcn-ld .chan{display:flex;align-items:center;gap:8px;flex-wrap:wrap}.pcn-ld .chan .pcn-nut.chinh{margin-left:auto}" +
        "@media (max-width:767.98px){.pcn-hang>input[type=search]{flex:1 1 100%}.pcn-hang>select{flex:1 1 0}.pcn-seg{width:100%}.pcn-seg button{flex:1 1 0;padding:0 4px}.pcn-tom{margin-left:0;width:100%}" +
        ".pcn-ds{grid-template-columns:minmax(0,1fr);gap:2px}.pcn-ng{min-height:40px}.pcn-meo{display:none}.pcn-ld .ds{grid-template-columns:minmax(0,1fr)}}";
    function napCss() { if (document.getElementById("pcnCss")) return; var s = document.createElement("style"); s.id = "pcnCss"; s.textContent = CSS; document.head.appendChild(s); }

    /* gan(host, {daChon:[{Text,Value}], doiChon(values[]), chieuCao:"css", duAnId })  → { layChon(), coDoi(), datGoc(values) } */
    function gan(host, o) {
        o = o || {}; napCss();
        var st = { gon: !!o.gon, muc: [], chi: {}, chon: {}, goc: {}, loc: o.gon ? "chon" : "tat", pb: "", pbSet: null, q: "", cuoi: -1, lh: {} };   // lh: 08/12 — thiếu/sai CCCD·SĐT (SBCcSua.lienHeDs) để chip bổ sung tại chỗ
        (o.daChon || []).forEach(function (x) { st.chon[x.Value] = 1; st.goc[x.Value] = 1; });
        host.innerHTML = "<div class='pcn" + (o.gon ? " gon" : "") + (o.gon && o.chiXem ? " chixem" : "") + "'>" +
            "<div class='pcn-hang'><input type='search' class='pcn-tim' placeholder='Tìm mã, tên, SĐT, phòng ban…' title='Gõ rồi Enter = tick hết người khớp (tìm cả SĐT, phòng ban, dự án khác)' aria-label='Tìm nhân sự'>" +
            "<select class='pcn-pb' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option></select>" +
            "<button type='button' class='pcn-nut pcn-icon' data-l='dan' title='Dán danh sách mã / họ tên (từ Excel) để tick hàng loạt' aria-label='Dán danh sách'><i class='fas fa-paste'></i></button></div>" +
            "<div class='pcn-dan'><textarea placeholder='Dán mã nhân sự hoặc họ tên — mỗi dòng / dấu phẩy một người'></textarea>" +
            "<div class='pcn-hang'><span class='kq'></span><span style='margin-left:auto;display:flex;gap:8px'><button type='button' class='pcn-nut' data-l='dan-dong'>Đóng</button><button type='button' class='pcn-nut chinh' data-l='dan-ap'><i class='fas fa-check-double'></i>Tick những người này</button></span></div></div>" +
            "<div class='pcn-hang'><div class='pcn-seg' role='tablist'>" +
            "<button type='button' data-loc='tat'" + (o.gon ? "" : " class='on'") + ">Tất cả<b data-k='tat'>0</b></button><button type='button' data-loc='chon' title='Đang phân công (đã tick)'" + (o.gon ? " class='on'" : "") + ">Đang làm<b data-k='chon'>0</b></button><button type='button' data-loc='chua'>Chưa<b data-k='chua'>0</b></button><button type='button' data-loc='doi' title='Người thêm mới / cho nghỉ so với lúc mở'>Đổi<b data-k='doi'>0</b></button></div>" +
            (o.gon && !o.khongThem ? "<button type='button' class='pcn-nut chinh' data-l='themmo' title='Chọn thêm người vào dự án (nhân sự có tài khoản + người lao động hiện trường)'><i class='fas fa-user-plus'></i>" + (o.chiXem ? "Thêm người lao động" : "Thêm người") + "</button>" : "") +
            "<button type='button' class='pcn-nut pcn-chithem' data-l='het' title='Tick mọi người đang hiện (theo tìm / phòng ban)'><i class='fas fa-check-double'></i>Chọn cả</button>" +
            "<button type='button' class='pcn-nut pcn-icon' data-l='bo' title='Bỏ tick mọi người đang hiện' aria-label='Bỏ cả'><i class='fas fa-times'></i></button>" +
            "<button type='button' class='pcn-nut pcn-icon' data-l='hoan' title='Hoàn tác — trả về như lúc mở' aria-label='Hoàn tác'><i class='fas fa-undo'></i></button>" +
            "</div>" +
            (o.gon ? "<div class='pcn-themdau'><span class='ns'><i class='fas fa-user-plus'></i> Gõ tìm rồi <b>tick</b> nhân sự (có tài khoản) cần thêm — người mới viền xanh, bấm <b>Lưu</b> để ghi.</span><button type='button' class='pcn-nut' data-l='themxong'><i class='fas fa-check'></i>Xong</button></div>" : "") +
            "<div class='pcn-ds' role='list'><div class='pcn-rong'>Đang tải danh sách nhân sự…</div></div>" +
            (o.gon && o.duAnId ? "<div class='pcn-ld' aria-label='Người lao động hiện trường'><div class='tt'><i class='fas fa-user-clock'></i>Người lao động hiện trường <small>— ai có tên trong Thông tin nhân sự (thời vụ, CTV, khoán… không cần tài khoản, SĐT hay CCCD): tìm bằng ô trên, tick rồi thêm; <b>ghi ngay</b>, không cần Lưu</small></div>" +
                "<div class='ds'><div class='rong'>Gõ ít nhất 2 ký tự vào ô tìm để tìm trong Thông tin nhân sự.</div></div>" +
                "<div class='chan'><span class='dem pcn-meo'></span><button type='button' class='pcn-nut chinh' data-l='ldthem' disabled><i class='fas fa-user-plus'></i>Thêm vào người lao động</button></div></div>" : "") +
            "<div class='pcn-meo'>Mẹo: Shift + bấm để chọn cả dải · Enter ở ô tìm tick hết người khớp · lọc phòng ban rồi «Chọn cả».</div></div>";
        var $h = $(host), ds = host.querySelector(".pcn-ds");
        if (o.chieuCao) ds.style.height = o.chieuCao;
        function bao() { if (o.doiChon) o.doiChon(layChon().map(function (v) { var m = st.chi[v]; return m ? { Text: m.x.Text, Value: m.x.Value } : { Text: v, Value: v }; })); }
        function layChon() { return Object.keys(st.chon); }
        function lop(el, v) { var c = !!st.chon[v], g = !!st.goc[v]; el.classList.toggle("chon", c); el.classList.toggle("them", c && !g); el.classList.toggle("bo", !c && g); el.firstChild.checked = c; }
        function hien(v) {
            var x = st.chi[v]; if (!x) return false;
            if (st.q && x.k.indexOf(st.q) < 0) return false;
            if (st.pbSet && !st.pbSet[v]) return false;
            var c = !!st.chon[v], g = !!st.goc[v];
            if (st.gon && st.loc === "chon") return c || g;          // 09/12 gọn: người đang / vừa bỏ (gạch) — để hoàn tác
            if (st.loc === "them") return !g;                          // 09/12 chế độ thêm: người chưa có trong dự án (tick vẫn hiện)
            return st.loc === "tat" || (st.loc === "chon" && c) || (st.loc === "chua" && !c) || (st.loc === "doi" && c !== g);
        }
        function dem() {
            var n = st.muc.length, k = 0, t = 0, b = 0;
            st.muc.forEach(function (x) { var c = !!st.chon[x.v], g = !!st.goc[x.v]; if (c) k++; if (c && !g) t++; if (!c && g) b++; });
            $h.find("[data-k=tat]").text(n); $h.find("[data-k=chon]").text(k); $h.find("[data-k=chua]").text(n - k); $h.find("[data-k=doi]").text(t + b);
            $h.find(".pcn-tom").html("Phân công <b>" + k + "</b> người" + (t ? " · <span class='them'>+" + t + "</span>" : "") + (b ? " · <span class='bo'>−" + b + "</span>" : ""));
        }
        function loc() {
            var co = 0; st.muc.forEach(function (x) { var h = hien(x.v); x.el.classList.toggle("an", !h); if (h) co++; });
            var r = ds.querySelector(".pcn-rong");
            if (!co) { if (!r) { r = document.createElement("div"); r.className = "pcn-rong"; ds.appendChild(r); } r.textContent = st.gon && st.loc === "chon" && !st.q ? "Chưa phân công ai — bấm «＋ Thêm người»" : st.muc.length ? "Không có nhân sự khớp" : "Không có dữ liệu"; r.style.display = ""; }
            else if (r) r.style.display = "none";
            st.cuoi = -1; dem();
        }
        /* 06/12: dòng phụ dưới tên — phòng ban · SĐT · 4 số cuối CCCD · dự án khác đang phân công (lệnh nsinfo, chỉ đọc; lỗi thì bỏ qua) */
        function chipPcn(m) {   // 08/12: chip «⚠ Thiếu CCCD·SĐT» cạnh tên để bổ sung tại chỗ (chỉ khi có quyền — lh-ds trả CoQuyen theo quyền hồ sơ / thuộc dự án)
            var r = st.lh && st.lh[String(m.v || "").toLowerCase()];
            return r && r.CoQuyen && window.SBCcSua && SBCcSua.chipThieu ? " " + SBCcSua.chipThieu(o.duAnId || "", r, "NS") : "";
        }
        function gopPhu() {
            if (!st.info) return;
            st.muc.forEach(function (m) {
                var x = st.info[m.v.toUpperCase()]; if (!x) return;
                var a = [x.PB, x.SDT, x.CC ? "CCCD …" + x.CC : ""].filter(Boolean).map(function (v) { return "<span style='white-space:nowrap'>" + esc(v) + "</span>"; });
                if (x.SoDA) a.push("<em title='" + esc((o.duAnId ? "Đang phân công ở dự án khác: " : "Đang phân công ở: ") + (x.DA || "")) + "'><i class='fas fa-briefcase'></i> " + esc(x.DA || "") + (x.SoDA > 3 ? " +" + (x.SoDA - 3) : "") + "</em>");
                var p = m.el.querySelector(".t .p"); if (p) p.innerHTML = a.join(" · ") + chipPcn(m);
                m.el.classList.toggle("co-p", a.length > 0 || !!chipPcn(m));
                m.k = m.k0 + " " + kd([x.PB, x.SDT, x.CC, x.DA].filter(Boolean).join(" "));
            });
        }
        function taiLh2() {   // 08/12: hỏi máy chủ ai thiếu/sai CCCD·SĐT trong danh sách phân công nhanh rồi vẽ chip
            if (!window.SBCcSua || !SBCcSua.lienHeDs || !st.muc.length) return;
            var ns = st.muc.map(function (m) { return m.v; }).filter(Boolean);
            if (!ns.length) return;
            SBCcSua.lienHeDs(o.duAnId || "", ns, []).then(function (mp) { st.lh = mp || {}; if (ds.isConnected) gopPhu(); });
        }
        document.addEventListener("sb:lienhe", function nghe(e) {   // ai đó vừa bổ sung → làm mới cờ + vẽ lại
            if (!ds.isConnected) { document.removeEventListener("sb:lienhe", nghe); return; }
            var id = String((e.detail || {}).id || "").toLowerCase();
            if (st.muc.some(function (m) { return String(m.v || "").toLowerCase() === id; })) taiLh2();
        });
        $.ajax({ url: "/PhanCongDuAn/PhanCongApi/nsinfo", type: "POST", contentType: "application/json", data: JSON.stringify(o.duAnId ? { DuAnId: o.duAnId } : {}), dataType: "json", global: false })
            .done(function (r) { if (!r || !r.IsSuccess || !$.isArray(r.Data)) return; st.info = {}; r.Data.forEach(function (x) { st.info[String(x.Id).toUpperCase()] = x; }); gopPhu(); if (st.q) loc(); });
        function hienCa() { return st.muc.filter(function (x) { return !x.el.classList.contains("an"); }); }
        function dat(x, c) { if (c) st.chon[x.v] = 1; else delete st.chon[x.v]; lop(x.el, x.v); }
        function veDs(list) {
            var them = {}; list.forEach(function (x) { them[x.Value] = 1; });
            (o.daChon || []).forEach(function (x) { if (!them[x.Value]) { list.push(x); them[x.Value] = 1; } });   // người đã phân công không còn trong danh sách vẫn hiện để bỏ được
            list.sort(function (a, b) { return (st.goc[b.Value] ? 1 : 0) - (st.goc[a.Value] ? 1 : 0) || String(a.Text).localeCompare(String(b.Text), "vi"); });
            ds.innerHTML = list.map(function (x, i) {
                var t = tach(x.Text);
                return "<label class='pcn-ng' role='listitem' data-i='" + i + "' title='" + esc(x.Text) + "'><input type='checkbox' tabindex='-1' aria-label='" + esc(t[0]) + "'><span class='t'>" + esc(t[0]) + (t[1] ? "<small>" + esc(t[1]) + "</small>" : "") + "<span class='p'></span></span><span class='pcn-hs' data-sb-hs='" + esc(x.Value) + "' data-sb-hs-ten='" + esc(x.Text) + "'></span><span class='tag nghi' title='Đang phân công — bỏ tick = cho nghỉ khỏi dự án khi Lưu; tick lại để nhận lại'>Cho nghỉ</span><span class='tag moi'>Mới</span></label>";
            }).join("");
            var els = ds.querySelectorAll(".pcn-ng");
            st.muc = list.map(function (x, i) { var t = tach(x.Text); var m = { v: String(x.Value), x: x, el: els[i], k: kd(x.Text), k0: kd(x.Text), ten: kd(t[0]), ma: kd(t[1]) }; st.chi[m.v] = m; lop(m.el, m.v); return m; });
            gopPhu(); taiLh2(); loc();
            if (window.sbHieuSuatGan) sbHieuSuatGan(ds);   // 15/12/2026: 📈 xem hiệu suất cạnh tên (chỉ người mình được xem)
        }
        ds.addEventListener("click", function (e) {
            if (e.target.closest(".ccs-thieu, [data-lh-da]")) return;   // 08/12: bấm chip «⚠ Thiếu» → mở hộp bổ sung, KHÔNG tick chọn người
            var el = e.target.closest(".pcn-ng"); if (!el) return; e.preventDefault();
            if (st.gon && o.chiXem) return;   // 09/12: không có quyền phân công → chỉ xem
            var i = +el.getAttribute("data-i"), x = st.muc[i], c = !st.chon[x.v];
            if (e.shiftKey && st.cuoi >= 0 && st.cuoi !== i) {
                var a = Math.min(st.cuoi, i), b = Math.max(st.cuoi, i);
                for (var j = a; j <= b; j++) if (!st.muc[j].el.classList.contains("an")) dat(st.muc[j], c);
            } else dat(x, c);
            st.cuoi = i; dem(); bao();
        });
        /* 09/12 BƯỚC 2 — người lao động hiện trường KHÔNG có tài khoản: cùng ô tìm, lệnh sẵn có /ChamCongNhanVien/LaoDongApi tim / them
           (10/12: ai có tên trong Thông tin nhân sự đều thêm được, kể cả có tài khoản — CoTK chỉ để gắn nhãn). Ghi ngay khi bấm Thêm. */
        var ldChon = {}, ldDs = [], ldHen;
        function ldGoi(lenh, d) {
            return fetch("/ChamCongNhanVien/LaoDongApi/" + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(d), credentials: "same-origin" })
                .then(function (r) { return r.json(); }).then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data; });
        }
        function ldDem() { var n = Object.keys(ldChon).length, b = $h.find("[data-l=ldthem]"); b.prop("disabled", !n).html("<i class='fas fa-user-plus'></i>" + (n ? "Thêm " + n + " người lao động" : "Tick người lao động để thêm")); }
        function timLd() {
            if (!st.gon || !o.duAnId || st.loc !== "them") return;
            var hop = $h.find(".pcn-ld .ds"), tu = ($h.find(".pcn-tim").val() || "").trim();
            clearTimeout(ldHen);
            if (tu.length < 2) { ldDs = []; hop.html(Object.keys(ldChon).length ? veLd([]) : "<div class='rong'>Gõ ít nhất 2 ký tự vào ô tìm để tìm trong Thông tin nhân sự.</div>"); return; }
            ldHen = setTimeout(function () {
                ldGoi("tim", { DuAnId: o.duAnId, Tu: tu }).then(function (ds) {
                    ldDs = (ds || []).slice().sort(function (a, b) { return (a.CoTK === true) - (b.CoTK === true); });   // 10/12 chủ dự án: chỉ cần có tên trong TTNS — không bỏ người có tài khoản, chỉ xếp sau
                    hop.html(veLd(ldDs) || "<div class='rong'>Không có hồ sơ nhân sự khớp «" + esc(tu) + "» (hoặc đã có trong dự án).</div>");
                }, function (e) { hop.html("<div class='rong'>" + esc(e.message) + "</div>"); });
            }, 300);
        }
        function veLd(ds) {
            var them = {}, ds2 = [];
            Object.keys(ldChon).forEach(function (id) { them[id] = 1; ds2.push(ldChon[id]); });
            ds.forEach(function (x) { if (!them[x.NhanSuId]) ds2.push(x); });
            var KH = { THOIVU: "Thời vụ", CTV: "Cộng tác viên", CHINHTHUC: "Chính thức" };
            return ds2.map(function (x) {
                var c = !!ldChon[x.NhanSuId];
                return "<label class='pcn-ng co-p" + (c ? " chon them" : "") + "' data-ld='" + esc(x.NhanSuId) + "'><input type='checkbox' tabindex='-1'" + (c ? " checked" : "") + "><span class='t'>" + esc(x.HoTen) + (x.MaNV ? "<small>" + esc(x.MaNV) + "</small>" : "") +
                    "<span class='p'>" + [KH[x.Khoi] || x.Khoi || "", x.SDT || "", x.PhongBan || "", x.CoTK === true ? "có tài khoản" : ""].filter(Boolean).map(esc).join(" · ") + "</span></span></label>";
            }).join("");
        }
        $h.on("click", ".pcn-ld .pcn-ng", function (e) {
            e.preventDefault(); var id = this.getAttribute("data-ld");
            if (ldChon[id]) delete ldChon[id]; else { var x = ldDs.filter(function (y) { return y.NhanSuId === id; })[0]; if (x) ldChon[id] = x; }
            var c = !!ldChon[id]; this.classList.toggle("chon", c); this.classList.toggle("them", c); this.firstChild.checked = c; ldDem();
        });
        function themLd(nut) {
            var ids = Object.keys(ldChon); if (!ids.length) return;
            nut.disabled = true;
            ldGoi("them", { DuAnId: o.duAnId, NhanSuIds: ids }).then(function (k) {
                var n = (k && k.SoNguoi) || ids.length;
                if (window.toastr) toastr.success("Đã thêm " + n + " người lao động vào dự án.");
                ldChon = {}; ldDem(); timLd(); if (o.khiThemLd) o.khiThemLd(n);
            }, function (e) { if (window.toastr) toastr.error(e.message); else alert(e.message); ldDem(); });
        }
        var hen; $h.find(".pcn-tim").on("input", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { st.q = kd(v); loc(); }, 120); timLd(); })
            .on("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); st.q = kd(this.value); loc(); if (st.q) { hienCa().forEach(function (x) { dat(x, 1); }); dem(); bao(); this.select(); } } });
        var $pb = $h.find(".pcn-pb").on("change", function () {
            st.pb = this.value; if (!st.pb) { st.pbSet = null; loc(); return; }
            var pb = st.pb; nsPhongBan(pb).then(function (s) { if (st.pb === pb) { st.pbSet = s; loc(); } });
        });
        dsPhongBan().then(function (l) { $pb.append(l.map(function (x) { return "<option value='" + esc(x.Value) + "'>" + esc(x.Text) + "</option>"; }).join("")); });
        $h.on("click", ".pcn-seg button", function () { st.loc = this.getAttribute("data-loc"); $h.find(".pcn-seg button").removeClass("on"); $(this).addClass("on"); loc(); });
        $h.on("click", "[data-l]", function () {
            var l = this.getAttribute("data-l");
            if (l === "het" || l === "bo") { hienCa().forEach(function (x) { dat(x, l === "het"); }); if (st.loc !== "tat") loc(); else dem(); bao(); }
            else if (l === "hoan") { st.chon = $.extend({}, st.goc); st.muc.forEach(function (x) { lop(x.el, x.v); }); loc(); bao(); }
            else if (l === "themmo") { st.loc = "them"; $h.find(".pcn").addClass("dangthem"); loc(); $h.find(".pcn-tim").trigger("focus"); timLd(); }
            else if (l === "themxong") { st.loc = "chon"; $h.find(".pcn").removeClass("dangthem"); $h.find(".pcn-tim").val(""); st.q = ""; $h.find(".pcn-seg button").removeClass("on").filter("[data-loc=chon]").addClass("on"); loc(); }
            else if (l === "ldthem") themLd(this);
            else if (l === "dan") { $h.find(".pcn-dan").toggleClass("mo"); $h.find(".pcn-dan textarea").trigger("focus"); }
            else if (l === "dan-dong") $h.find(".pcn-dan").removeClass("mo");
            else if (l === "dan-ap") {
                var tok = $h.find(".pcn-dan textarea").val().split(/[\n\r,;\t]+/).map(kd).filter(Boolean), sai = [], n = 0;
                tok.forEach(function (t) {
                    var m = st.muc.filter(function (x) { return x.ma === t || x.ten === t; });
                    if (!m.length && t.length >= 3) m = st.muc.filter(function (x) { return x.k.indexOf(t) >= 0; });
                    if (m.length) m.forEach(function (x) { if (!st.chon[x.v]) n++; dat(x, 1); }); else sai.push(t);
                });
                $h.find(".pcn-dan .kq").html("Đã tick thêm " + n + " người" + (sai.length ? " · không khớp <b>" + sai.length + "</b>: " + esc(sai.slice(0, 8).join(", ")) + (sai.length > 8 ? "…" : "") : ""));
                loc(); bao();
            }
        });
        (o.nguon ? o.nguon() : dsTatCa()).then(function (l) { veDs((l || []).slice()); });
        return {
            layChon: layChon,
            coDoi: function () { return st.muc.some(function (x) { return !!st.chon[x.v] !== !!st.goc[x.v]; }); },
            thayDoi: function () { var t = [], b = []; st.muc.forEach(function (x) { var c = !!st.chon[x.v], g = !!st.goc[x.v]; if (c && !g) t.push(tach(x.x.Text)[0]); if (!c && g) b.push(tach(x.x.Text)[0]); }); return { them: t, nghi: b }; },
            datGoc: function () { st.goc = $.extend({}, st.chon); st.muc.forEach(function (x) { lop(x.el, x.v); }); loc(); }
        };
    }

    /* Lưu phân công một dự án — dùng lại action sẵn có PhanCongDuAn/Post (DuAnId + PhanCongNhanSu, thay cả danh sách) */
    function luu(duAnId, ids) {
        var d = [{ name: "DuAnId", value: duAnId }];
        ids.forEach(function (v) { d.push({ name: "PhanCongNhanSu", value: v }); });
        var tk = $("input[name=__RequestVerificationToken]").first().val(); if (tk) d.push({ name: "__RequestVerificationToken", value: tk });
        return $.ajax({ url: "/PhanCongDuAn/Post", type: "POST", data: $.param(d), global: false });
    }
    /* Câu xác nhận trước khi lưu: ai cho nghỉ / ai thêm mới (null = không cần hỏi) */
    function cauHoi(td, ten) {
        if (!td || !td.nghi.length) return null;
        function ds(a) { return a.slice(0, 10).join(", ") + (a.length > 10 ? " … (+" + (a.length - 10) + ")" : ""); }
        return "Cho nghỉ " + td.nghi.length + " người khỏi " + (ten || "dự án") + ":\n" + ds(td.nghi) + (td.them.length ? "\n\nThêm mới " + td.them.length + " người: " + ds(td.them) : "") + "\n\nLưu thay đổi?";
    }
    window.SBPcNhanh = { gan: gan, luu: luu, cauHoi: cauHoi, xoaDem: function () { _tatCa = null; } };
})();
