/* =====================================================================================
   16/12/2026 — sb-chamthay.js: CHẤM THAY TRÊN TRANG QUÉT QR (không cần tài khoản hệ thống)
   Chủ dự án: «gán (hoặc bỏ) cho thành viên này thay mặt người thao tác: được phép chấm công người lao động, cập nhật sản lượng thông qua mã QR».
   - Chỉ hiện khi máy chủ trả Co = 1 (người này đang được giao, còn hạn, còn làm, người giao còn quyền). Không được giao → trang giữ nguyên như cũ.
   - Hai thẻ lớn đầu trang: «Của tôi» (màn chấm công cá nhân sẵn có) · «Chấm thay (n)»: Điểm danh · Vào / Ra · Sản lượng.
   - Không hiện tiền công, CCCD, SĐT. Số quản lý đã nhập / đã duyệt, tháng đã chốt hoặc đã chi: khoá, không sửa được (máy chủ kiểm thật).
   - Mỗi lượt máy chủ tự ghi lịch sử, không hỏi thêm người dùng.
   Nguồn: POST /ChamCongNhanVien/ChamThayQrApi/{xem|xacminh|vaora|dd|khai|bosung} → dbo.sp_CL_CHAMTHAY.
   ===================================================================================== */
(function (w, d) {
    "use strict";
    var host = d.getElementById("vChamThay"); if (!host) return;
    var TOKEN = host.getAttribute("data-token") || "", DIEM = host.getAttribute("data-diem") || "", API = host.getAttribute("data-api");
    if (!TOKEN && !DIEM) return;
    var KHOA = "sbct_tb_" + TOKEN, HASH = "", S = null, tab = "dd", cv = "", tim = "", ngay = "", duAn = "", doi = {}, loi = {}, dang = false, mo = false;
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bo(s) { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function doc(k) { try { return localStorage.getItem(k) || ""; } catch (e) { return ""; } }
    function ghi(k, v) { try { localStorage.setItem(k, v); } catch (e) { } }
    function may() { return (TOKEN && doc(KHOA)) || doc("sbcc_thietbi"); }
    function so(v) { return v == null ? "" : String(+v).replace(".", ","); }
    function tuSo(v) { v = String(v || "").trim().replace(/\s/g, ""); if (!v) return null; if (/^\d{1,3}(\.\d{3})+(,\d+)?$/.test(v)) v = v.replace(/\./g, ""); v = v.replace(",", "."); return /^\d+(\.\d+)?$/.test(v) ? +v : NaN; }
    function goi(lenh, o) {
        o = o || {}; if (TOKEN) o.Token = TOKEN; o.ThietBi = may(); if (HASH) o.Hash = HASH; if (duAn) o.DuAnId = duAn;
        return fetch(API + lenh, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(o), credentials: "same-origin", cache: "no-store" })
            .then(function (r) { if (r.status >= 500) throw new Error("Máy chủ chưa phản hồi. Số vừa nhập vẫn còn, bấm lưu lại sau ít phút."); return r.json(); },
                  function () { throw new Error("Mất kết nối mạng. Số vừa nhập vẫn còn, có mạng thì bấm lưu lại."); })
            .then(function (r) { if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Máy chủ chưa xử lý được, thử lại sau."); return r.Data; });
    }
    function viTri() {
        return new Promise(function (ok) {
            if (!navigator.geolocation) return ok({});
            var xong = false, x = function (v) { if (!xong) { xong = true; ok(v); } };
            setTimeout(function () { x({}); }, 8000);   // không có vị trí vẫn ghi, máy chủ đánh dấu trong lịch sử
            navigator.geolocation.getCurrentPosition(function (p) { x({ Lat: p.coords.latitude, Lon: p.coords.longitude, DoChinhXac: Math.round(p.coords.accuracy) }); }, function () { x({}); }, { enableHighAccuracy: true, timeout: 7500, maximumAge: 120000 });
        });
    }

    var css = d.createElement("style");
    css.textContent =
        ".ct-gat{display:flex;gap:8px;margin:12px 16px 0}.ct-gat button,.ct-tab button{flex:1 1 0;min-height:48px;border:1px solid var(--border-color);border-radius:8px;background:var(--bg-card,#fff);color:var(--text-color);font:inherit;font-weight:700;cursor:pointer;padding:0 8px}" +
        ".ct-gat button.on,.ct-tab button.on{background:var(--primary-color);border-color:var(--primary-color);color:#fff}" +
        "main.ct-on>#vCaNhan,main.ct-on>#vDinhDanh,main.ct-on>#vDangKy,main.ct-on>#vTuChoi,main.ct-on>#tb,main.ct-on>#dongVien{display:none!important}" +
        ".ct-tab{display:flex;gap:8px;margin:12px 16px 0}.ct-tab button{min-height:44px;font-size:14px}" +
        ".ct-hang{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.ct-hang>*{min-width:0}.ct-n{min-height:41px;padding:0 12px;border:1px solid var(--border-color);border-radius:8px;background:var(--bg-card,#fff);color:var(--primary-color);font:inherit;font-weight:700;font-size:14px;cursor:pointer;white-space:nowrap}" +
        ".ct-n.on{background:var(--primary-color);color:#fff;border-color:var(--primary-color)}.ct-n:disabled{color:var(--font-color);background:var(--bg-color);cursor:default}" +
        ".ct-ng{padding:10px 0;border-top:1px solid var(--border-color)}.ct-ng:first-child{border-top:0}.ct-ng.doi{box-shadow:inset 3px 0 0 var(--primary-color);padding-left:10px}" +
        ".ct-ng .t{display:flex;gap:8px;align-items:baseline;flex-wrap:wrap}.ct-ng .t b{overflow-wrap:anywhere}.ct-ng .t small{color:var(--font-color);font-size:13px}" +
        ".ct-tt{display:grid;grid-template-columns:repeat(4,1fr);gap:8px;margin-top:8px}.ct-tt button{min-height:44px;border:1px solid var(--border-color);border-radius:8px;background:var(--bg-card,#fff);color:var(--text-color);font:inherit;font-size:14px;cursor:pointer;padding:0 2px}" +
        ".ct-tt button{position:relative;white-space:nowrap}.ct-tt button.on::after{content:'✓';position:absolute;top:0;right:4px;font-size:12px;line-height:16px}.ct-tt button.on{font-weight:800;border-width:2px;border-color:var(--primary-color);color:var(--primary-color);background:color-mix(in srgb,var(--primary-color) 10%,var(--bg-card,#fff))}.ct-tt button:disabled{opacity:.6;cursor:default}" +
        ".ct-ly{font-size:13px;margin-top:6px;color:var(--font-color)}.ct-ly.loi{color:var(--cn-loi);font-weight:600}.ct-ly.ok{color:var(--cn-ok);font-weight:600}" +
        ".ct-o{display:flex;gap:8px;margin-top:8px}.ct-o label{flex:1 1 0;min-width:0;font-size:13px;color:var(--font-color)}.ct-o input{display:block;width:100%;height:44px;margin-top:2px;border:1px solid var(--border-color);border-radius:8px;padding:0 10px;font:inherit;font-size:16px;font-variant-numeric:tabular-nums;background:var(--bg-card,#fff);color:var(--text-color)}" +
        ".ct-o input:disabled{background:var(--bg-color);color:var(--font-color)}.ct-o input.sai{border-color:var(--cn-loi)}" +
        ".ct-thieu{min-height:41px;border:0;background:none;color:var(--cn-cho);font:inherit;font-size:13px;font-weight:700;cursor:pointer;padding:0;text-align:left}" +
        ".ct-luu{position:sticky;bottom:0;z-index:5;padding:10px 16px calc(10px + env(safe-area-inset-bottom,0px));margin-top:12px;background:var(--bg-card,#fff);border-top:1px solid var(--border-color)}" +
        ".ct-rong{padding:40px 8px;text-align:center;color:var(--font-color)}" +
        /* 16/12 tối (chủ dự án «người lao động vào qua QR được dùng giao diện + hiệu ứng đẹp»): thẻ cảm ơn + pháo giấy khi chấm thay lưu được */
        ".ct-mung{position:fixed;left:50%;bottom:calc(84px + env(safe-area-inset-bottom,0px));z-index:1996;display:flex;align-items:center;gap:12px;width:calc(100vw - 24px);max-width:440px;padding:12px 8px 12px 14px;" +
        "border-radius:14px;background:var(--bg-card,#fff);color:var(--text-main,inherit);border:1px solid color-mix(in srgb,var(--primary-color) 35%,transparent);" +
        "box-shadow:0 14px 36px color-mix(in srgb,var(--primary-color) 28%,rgba(0,0,0,.18));transform:translate(-50%,24px) scale(.96);opacity:0;transition:transform .35s cubic-bezier(.2,.9,.3,1.3),opacity .3s ease}" +
        ".ct-mung.hien{transform:translate(-50%,0) scale(1);opacity:1}.ct-mung .bt{flex:0 0 auto;width:44px;height:44px;border-radius:50%;display:grid;place-items:center;font-size:24px;" +
        "background:color-mix(in srgb,var(--primary-color) 14%,transparent);animation:ctNay .9s ease 1}.ct-mung .nd{flex:1 1 auto;min-width:0}.ct-mung b{display:block;font-size:15px;color:var(--primary-color)}" +
        ".ct-mung span{display:block;font-size:13px;line-height:1.4;margin-top:2px}.ct-mung button{flex:0 0 auto;width:41px;height:41px;border:0;border-radius:8px;background:transparent;color:var(--font-color);font-size:18px;cursor:pointer}" +
        "@keyframes ctNay{0%{transform:scale(.4) rotate(-20deg)}55%{transform:scale(1.18) rotate(8deg)}100%{transform:scale(1) rotate(0)}}" +
        ".ct-phao{position:fixed;inset:0;z-index:1995;pointer-events:none}" +
        "@media (prefers-reduced-motion:reduce){.ct-mung{transition:none}.ct-mung .bt{animation:none}}";
    d.head.appendChild(css);
    var chinh = host.parentNode;
    function datMo(b) { mo = b; ghi("sbct_mo", b ? "1" : "0"); chinh.classList.toggle("ct-on", b); ve(); }
    function soDoi() { return Object.keys(doi).length; }
    function tb(loai, m) { var e = d.getElementById("ctTb"); if (!e) return; e.className = "tb " + loai; e.textContent = m || ""; if (loai && loai !== "dang") e.scrollIntoView({ block: "nearest", behavior: "smooth" }); }

    function ve() {
        if (!S || !S.Co) { host.innerHTML = ""; host.classList.add("an"); chinh.classList.remove("ct-on"); return; }
        host.classList.remove("an");
        var n = (S.Nguoi || []).length;
        var h = "<div class='ct-gat' role='tablist'><button type='button' role='tab' data-mo='0' aria-selected='" + !mo + "' class='" + (mo ? "" : "on") + "'>👤 Của tôi</button>" +
            "<button type='button' role='tab' data-mo='1' aria-selected='" + mo + "' class='" + (mo ? "on" : "") + "'>👥 Chấm thay" + (S.CanXacMinh ? "" : " (" + n + ")") + "</button></div>";
        if (mo) h += S.CanXacMinh ? veXacMinh() : veChinh();
        host.innerHTML = h;
        if (mo && !S.CanXacMinh) veDs();
    }
    function veXacMinh() {
        return "<div class='khoi'><h4>Xác nhận để chấm thay</h4><div><b>" + esc(S.HoTen) + "</b> được giao chấm công thay cho người khác. Nhập đúng số của bạn, chỉ cần làm một lần trên điện thoại này.</div>" +
            (S.ThieuLienHe ? "<div class='tb cho' style='margin:12px 0 0'>Hồ sơ của bạn còn thiếu SĐT hoặc CCCD. Nhờ người quản lý bổ sung rồi quét lại mã.</div>" :
            "<form id='ctXm'><label class='o' for='ctSdt'>Số điện thoại</label><input class='o' id='ctSdt' inputmode='tel' autocomplete='tel' maxlength='15'>" +
            "<label class='o' for='ctC4'>4 số cuối CCCD</label><input class='o' id='ctC4' inputmode='numeric' maxlength='4'>" +
            "<div class='hang'><button type='submit' class='nut'>Xác nhận</button></div></form>") + "</div><div class='tb' id='ctTb' role='status' aria-live='polite'></div>";
    }
    function nutTab(k, t) { return "<button type='button' role='tab' data-tab='" + k + "' aria-selected='" + (tab === k) + "' class='" + (tab === k ? "on" : "") + "'>" + t + "</button>"; }
    function veChinh() {
        var p = (S.PhamVi || []).filter(function (x) { return x.DuAnId === S.DuAnId; })[0] || {}, homNay = S.Ngay === S.HomNay;
        var h = "<div class='khoi'><div class='ten'>" + esc(p.TenDuAn || "") + "</div><div class='phu'>" + (p.ToanDuAn ? "Cả dự án" : esc(/^tổ\b|^tổ /i.test(p.TenTo || "") ? p.TenTo : "Tổ " + (p.TenTo || ""))) + " · thay mặt " + esc(p.TenGiao || "") + (p.HetHan ? " · đến hết " + esc(p.HetHan.split("-").reverse().join("/")) : "") + "</div>" +
            (S.PhamVi.length > 1 ? "<label class='o' for='ctDa'>Dự án</label><select class='o' id='ctDa'>" + S.PhamVi.map(function (x) { return "<option value='" + esc(x.DuAnId) + "'" + (x.DuAnId === S.DuAnId ? " selected" : "") + ">" + esc(x.TenDuAn) + "</option>"; }).join("") + "</select>" : "") +
            "<div class='ct-hang' style='margin-top:10px'><button type='button' class='ct-n" + (homNay ? " on" : "") + "' data-ngay='0'>Hôm nay</button><button type='button' class='ct-n" + (homNay ? "" : " on") + "' data-ngay='1'>Hôm qua</button><span class='phu'>" + esc(S.Ngay.split("-").reverse().join("/")) + "</span></div></div>" +
            (S.KhoaNgay ? "<div class='tb cho'>" + esc(S.KhoaNgay) + ". Không ghi thêm được, cần sửa thì báo người quản lý.</div>" : "") +
            "<div class='ct-tab' role='tablist'>" + nutTab("dd", "Điểm danh") + nutTab("vr", "Vào / Ra") + nutTab("sl", "Sản lượng") + "</div>" +
            "<div class='tb' id='ctTb' role='status' aria-live='polite'></div><div class='khoi'>";
        if (tab === "sl") h += (S.CongViec || []).length ? "<label class='o' for='ctCv' style='margin-top:0'>Công việc</label><select class='o' id='ctCv'>" + S.CongViec.map(function (c) { return "<option value='" + esc(c.Id) + "'" + (c.Id === cv ? " selected" : "") + ">" + esc(c.Ten) + (c.DVT ? " (" + esc(c.DVT) + ")" : "") + "</option>"; }).join("") + "</select>" : "";
        if (tab === "dd") h += "<div class='ct-hang'><button type='button' class='ct-n' data-tatca='CM'>✓ Còn lại có mặt hết</button></div>";
        if (tab === "vr") h += "<div class='ct-hang'><button type='button' class='ct-n' data-vrall='VAO'>Vào ca tất cả</button><button type='button' class='ct-n' data-vrall='RA'>Ra ca tất cả</button></div>";
        if ((S.Nguoi || []).length > 8) h += "<label class='o' for='ctTim'>Tìm tên</label><input class='o' id='ctTim' type='search' value='" + esc(tim) + "' placeholder='Gõ tên, không cần dấu'>";
        return h + "<div id='ctDs' style='margin-top:8px'></div></div><div class='ct-luu an' id='ctLuu'><div class='hang' style='margin:0'><button type='button' class='nut phu2' id='ctBo' style='flex:0 0 88px'>Bỏ</button><button type='button' class='nut' id='ctGui'></button></div></div>";
    }
    var TT = [["CM", "Có mặt"], ["NN", "½ ngày"], ["P", "Phép"], ["V", "Vắng"]];
    function viecCua(x) { return (x.Viec || []).filter(function (v) { return v.Id === cv; })[0]; }
    function loc() { var t = bo(tim); return (S.Nguoi || []).filter(function (x) { return !t || bo(x.HoTen + " " + x.Ma).indexOf(t) >= 0; }); }
    function veDs() {
        var e = d.getElementById("ctDs"); if (!e) return;
        var ds = loc(), khongViec = 0, c = (S.CongViec || []).filter(function (v) { return v.Id === cv; })[0] || {};
        var h = ds.map(function (x) {
            var k = x.Khoa || S.KhoaNgay || (x.DaDuyet ? "Quản lý đã duyệt ngày này" : ""), than = "", y = doi[x.Id];
            if (tab === "dd") {
                var chon = y ? y.TT : x.TT, kh = k || (x.TTKhoa ? "Quản lý đã điểm danh" : "");
                than = "<div class='ct-tt' role='group' aria-label='Điểm danh " + esc(x.HoTen) + "'>" + TT.map(function (t) { return "<button type='button' data-tt='" + t[0] + "' aria-pressed='" + (chon === t[0]) + "' class='" + (chon === t[0] ? "on" : "") + "'" + (kh ? " disabled" : "") + ">" + t[1] + "</button>"; }).join("") + "</div>" + (kh ? "<div class='ct-ly'>🔒 " + esc(kh) + "</div>" : "");
            } else if (tab === "vr") {
                var nay = S.Ngay === S.HomNay;
                than = "<div class='ct-hang' style='margin-top:8px'><span style='flex:1'>Vào <b>" + esc(x.Vao || "--:--") + "</b> · Ra <b>" + esc(x.Ra || "--:--") + "</b></span>" +
                    (!k && nay && !x.Ra ? "<button type='button' class='ct-n' data-vr='" + (x.Vao ? "RA" : "VAO") + "'>" + (x.Vao ? "Ra ca" : "Vào ca") + "</button>" : "") + "</div>" + (k ? "<div class='ct-ly'>🔒 " + esc(k) + "</div>" : "");
            } else {
                var v = viecCua(x); if (!v) { khongViec++; return ""; }
                var kv = k || (v.Khoa ? "Quản lý đã nhập số này" : ""), o = function (f, nhan) { return "<label>" + nhan + "<input data-f='" + f + "' inputmode='decimal' autocomplete='off' value='" + esc(y && f in y ? y[f] : so(v[f])) + "'" + (kv ? " disabled" : "") + " aria-label='" + esc(nhan + " của " + x.HoTen) + "'></label>"; };
                than = "<div class='ct-o'>" + (c.DVT || c.Loai === 2 || v.KL != null ? o("KL", "Số lượng" + (c.DVT ? " (" + esc(c.DVT) + ")" : "")) : "") + (c.Loai !== 2 ? o("TG", "Số giờ") + o("OT", "Tăng ca (giờ)") : "") + "</div>" + (kv ? "<div class='ct-ly'>🔒 " + esc(kv) + "</div>" : "");
            }
            var l = loi[x.Id], thieu = [x.ThieuSD ? "SĐT" : "", x.ThieuCC ? "CCCD" : ""].filter(Boolean).join(", ");
            return "<div class='ct-ng" + (y ? " doi" : "") + "' data-id='" + esc(x.Id) + "'><div class='t'><b>" + esc(x.HoTen) + "</b><small>" + esc([x.Ma, x.TenTo].filter(Boolean).join(" · ")) + "</small></div>" +
                (thieu ? "<button type='button' class='ct-thieu' data-thieu>⚠ Thiếu " + thieu + ", bấm để bổ sung</button>" : "") + than + (l ? "<div class='ct-ly " + (l.Ok ? "ok" : "loi") + "'>" + esc(l.Ly) + "</div>" : "") + "</div>";
        }).join("");
        e.innerHTML = h || "<div class='ct-rong'>" + (tim ? "Không có ai khớp tên này" : tab === "sl" && (S.Nguoi || []).length ? "Chưa ai được giao việc tính sản lượng hay giờ. Báo người quản lý giao việc." : "Chưa có ai để chấm thay") + "</div>";
        if (khongViec && h) e.insertAdjacentHTML("beforeend", "<div class='ct-ly'>" + khongViec + " người khác chưa được giao việc này.</div>");
        veLuu();
    }
    function veLuu() {
        var b = d.getElementById("ctLuu"), n = soDoi(); if (!b) return;
        b.classList.toggle("an", !n); var g = d.getElementById("ctGui"); g.disabled = dang; g.textContent = dang ? "Đang lưu…" : "Lưu " + n + " người";
    }
    function nhan(r) {   // kết quả từng người: lỗi hiện ngay dưới tên
        loi = {}; (r.ChiTiet || []).forEach(function (x) { if (x.Ly) loi[x.Id] = x; });
        return (r.DaGhi ? "Đã ghi " + r.DaGhi + " người. " : "") + (r.KhongGhi ? r.KhongGhi + " người không ghi được, xem lý do dưới tên." : "");
    }
    function tai() {
        var lan = { Ngay: ngay || null };
        return goi("xem", lan).then(function (r) {
            S = r || { Co: 0 };
            if (w.SBQrGiaoDien && S.HoTen) w.SBQrGiaoDien.goiY(S.HoTen, S.GioiTinh);   // 16/12: màu mặc định theo giới tính khi chưa tự chọn
            if (S.Co && !S.CanXacMinh) { duAn = S.DuAnId; ngay = S.Ngay; if (!(S.CongViec || []).some(function (c) { return c.Id === cv; })) cv = ((S.CongViec || [])[0] || {}).Id || ""; }
            ve();
        });
    }
    /* 16/12 tối: ghi nhận đẹp khi lưu được — thẻ cảm ơn (✕ / tự ẩn 4 giây) + pháo giấy màu theo màu giao diện người lao động đã chọn; máy «giảm chuyển động» chỉ hiện thẻ */
    var MUNG = {
        dd: [["🤝", "Cảm ơn bạn đã điểm danh giúp cả tổ!"], ["🌟", "Sổ công hôm nay đã đầy đủ hơn nhờ bạn."], ["👏", "Bạn làm nhanh và gọn lắm. Cả tổ cảm ơn bạn!"], ["💪", "Có bạn lo điểm danh, mọi người yên tâm làm việc."]],
        vaora: [["⏱️", "Giờ vào / ra đã lưu đúng. Cảm ơn bạn!"], ["✅", "Ghi giờ xong rồi. Bạn chu đáo thật!"], ["🌈", "Mọi người được ghi công đầy đủ là nhờ bạn."]],
        khai: [["📈", "Sản lượng đã được ghi nhận. Công sức cả tổ không bị bỏ sót!"], ["🏆", "Cảm ơn bạn đã nhập số cẩn thận cho mọi người."], ["🎯", "Số liệu rõ ràng, tính công chính xác. Tuyệt vời!"], ["🌻", "Từng con số bạn nhập là công sức của cả tổ. Cảm ơn bạn!"]]
    };
    function phaoGiay() {
        if (w.matchMedia && w.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
        var cv = d.createElement("canvas"), x = cv.getContext && cv.getContext("2d"); if (!x) return;
        cv.className = "ct-phao"; var W = cv.width = w.innerWidth, H = cv.height = w.innerHeight; d.body.appendChild(cv);
        var cs = getComputedStyle(d.documentElement), mc = (cs.getPropertyValue("--primary-color") || "#e91e63").trim(),
            mau = [mc, mc, "#ffd166", "#06d6a0", "#4cc9f0", "#f72585", "#ffffff"], ht = [], i;
        for (i = 0; i < 90; i++) ht.push({ x: W / 2 + (Math.random() - .5) * 60, y: H - 110, vx: (Math.random() - .5) * 11, vy: -(7 + Math.random() * 9), r: 4 + Math.random() * 5, g: Math.random() * 6.28, vg: (Math.random() - .5) * .35, m: mau[i % mau.length], hinh: i % 3 });
        var t0 = performance.now();
        (function ve1(t) {
            var tg = t - t0; x.clearRect(0, 0, W, H); x.globalAlpha = Math.max(0, 1 - tg / 1900);
            ht.forEach(function (p) {
                p.vy += .32; p.vx *= .985; p.x += p.vx; p.y += p.vy; p.g += p.vg;
                x.save(); x.translate(p.x, p.y); x.rotate(p.g); x.fillStyle = p.m;
                if (p.hinh === 0) x.fillRect(-p.r, -p.r / 2, p.r * 2, p.r); else if (p.hinh === 1) { x.beginPath(); x.arc(0, 0, p.r / 1.4, 0, 6.28); x.fill(); } else { x.beginPath(); x.moveTo(0, -p.r); x.lineTo(p.r, p.r); x.lineTo(-p.r, p.r); x.fill(); }
                x.restore();
            });
            if (tg < 1900) requestAnimationFrame(ve1); else cv.remove();
        })(t0);
    }
    function mung(lenh, soNguoi) {
        var bo = MUNG[lenh] || MUNG.dd, c = bo[Math.floor(Math.random() * bo.length)], cu = d.querySelector(".ct-mung"); if (cu) cu.remove();
        var e = d.createElement("div"); e.className = "ct-mung"; e.setAttribute("role", "status");
        e.innerHTML = "<div class='bt' aria-hidden='true'>" + c[0] + "</div><div class='nd'><b>Đã ghi " + soNguoi + " người</b><span>" + esc(c[1]) + "</span></div><button type='button' aria-label='Đóng'>✕</button>";
        d.body.appendChild(e); requestAnimationFrame(function () { e.classList.add("hien"); });
        var tat = function () { e.classList.remove("hien"); setTimeout(function () { e.remove(); }, 350); d.removeEventListener("keydown", phim); }, phim = function (k) { if (k.key === "Escape") tat(); };
        e.querySelector("button").onclick = tat; d.addEventListener("keydown", phim); setTimeout(tat, 4000);
        phaoGiay(); try { if (navigator.vibrate) navigator.vibrate(30); } catch (x) { }
    }
    function gui(lenh, ds, giuDoi) {
        if (dang) return; dang = true; veLuu(); tb("dang", "Đang lưu…");
        var gps = lenh === "khai" ? Promise.resolve({}) : viTri();
        gps.then(function (v) { v.Ngay = ngay; v.Ds = ds; return goi(lenh, v); }).then(function (r) {
            var m = nhan(r); if (!giuDoi) { var cu = doi; doi = {}; (r.ChiTiet || []).forEach(function (x) { if (!x.Ok && cu[x.Id] && lenh === "khai" && /vượt|không hợp lệ/i.test(x.Ly || "")) doi[x.Id] = cu[x.Id]; }); }
            dang = false;
            return tai().then(function () { tb(r.KhongGhi ? (r.DaGhi ? "cho" : "loi") : "ok", m); if (r.DaGhi > 0) mung(lenh, r.DaGhi); });
        }).catch(function (e) { dang = false; veLuu(); tb("loi", e.message); });
    }
    function luu() {
        var ds = [], sai = false;
        Object.keys(doi).forEach(function (id) {
            var y = doi[id];
            if (tab === "dd") ds.push({ Id: id, TT: y.TT });
            else {
                var x = S.Nguoi.filter(function (z) { return z.Id === id; })[0], v = viecCua(x) || {}, o = { Id: id, CongViecId: cv, Goc: v.Goc };
                ["KL", "TG", "OT"].forEach(function (f) { if (f in y) { var n = tuSo(y[f]); if (n !== n) sai = true; o[f] = n == null ? 0 : n; } });
                ds.push(o);
            }
        });
        if (sai) return tb("loi", "Có ô chưa phải là số. Sửa ô viền đỏ rồi lưu lại.");
        if (ds.length) gui(tab === "dd" ? "dd" : "khai", ds);
    }
    function roi(tiep) {   // đổi thẻ / việc / ngày khi còn số chưa lưu: nhắc lưu hoặc bỏ (không dùng hộp hỏi của trình duyệt, Zalo chặn)
        if (!soDoi()) { loi = {}; return tiep(); }
        ve(); tb("cho", "Còn " + soDoi() + " người chưa lưu. Bấm «Lưu» hoặc «Bỏ» ở cuối màn hình trước.");
    }
    function boSung(x) {
        var o = d.createElement("div"); o.style.cssText = "position:fixed;inset:0;z-index:20;background:rgba(15,20,30,.6);display:flex;align-items:center;justify-content:center;padding:16px";
        o.innerHTML = "<form class='khoi' role='dialog' aria-modal='true' aria-label='Bổ sung số còn thiếu' style='margin:0;max-width:420px;width:100%'><div class='ct-hang'><h4 style='flex:1;margin:0'>Bổ sung cho " + esc(x.HoTen) + "</h4><button type='button' class='ct-n' data-dong aria-label='Đóng'>✕</button></div>" +
            (x.ThieuSD ? "<label class='o' for='ctbS'>Số điện thoại</label><input class='o' id='ctbS' inputmode='tel' maxlength='15'>" : "") +
            (x.ThieuCC ? "<label class='o' for='ctbC'>Số CCCD (12 số)</label><input class='o' id='ctbC' inputmode='numeric' maxlength='12'>" : "") +
            "<div class='tb' style='margin:12px 0 0' role='alert'></div><div class='hang'><button type='submit' class='nut'>Lưu vào hồ sơ</button></div></form>";
        d.body.appendChild(o);
        var dong = function () { d.removeEventListener("keydown", phim); o.remove(); }, phim = function (e) { if (e.key === "Escape") dong(); }, bl = o.querySelector(".tb");
        d.addEventListener("keydown", phim); o.addEventListener("click", function (e) { if (e.target === o || e.target.closest("[data-dong]")) dong(); });
        o.querySelector("input").focus();
        o.querySelector("form").onsubmit = function (e) {
            e.preventDefault(); var s = o.querySelector("#ctbS"), c = o.querySelector("#ctbC"), b = o.querySelector("[type=submit]"), g = { NhanSuId: x.Id, SDT: s && s.value.trim() || null, CCCD: c && c.value.trim() || null };
            if (!g.SDT && !g.CCCD) { bl.className = "tb loi"; bl.textContent = "Nhập ít nhất một số."; return; }
            b.disabled = true;
            goi("bosung", g).then(function () { if (g.SDT) x.ThieuSD = 0; if (g.CCCD) x.ThieuCC = 0; dong(); loi[x.Id] = { Ok: 1, Ly: "Đã bổ sung vào hồ sơ" }; veDs(); }, function (l) { b.disabled = false; bl.className = "tb loi"; bl.textContent = l.message; });
        };
    }

    host.addEventListener("click", function (e) {
        var b = e.target.closest("button"); if (!b) return;
        var g = function (k) { return b.getAttribute(k); }, ng = b.closest(".ct-ng"), x = ng && S.Nguoi.filter(function (z) { return z.Id === ng.getAttribute("data-id"); })[0];
        if (g("data-mo")) return datMo(g("data-mo") === "1");
        if (dang) return;
        if (g("data-tab")) return roi(function () { tab = g("data-tab"); ve(); });
        if (g("data-ngay")) return roi(function () { var n = new Date(S.HomNay + "T12:00:00"); n.setDate(n.getDate() - (+g("data-ngay"))); ngay = n.getFullYear() + "-" + ("0" + (n.getMonth() + 1)).slice(-2) + "-" + ("0" + n.getDate()).slice(-2); tai().catch(function (l) { tb("loi", l.message); }); });
        if (g("data-tt")) { if (x.TT === g("data-tt")) delete doi[x.Id]; else doi[x.Id] = { TT: g("data-tt") }; delete loi[x.Id]; return veDs(); }
        if (g("data-tatca")) { S.Nguoi.forEach(function (z) { if (!z.TT && !z.Khoa && !z.TTKhoa && !z.DaDuyet && !S.KhoaNgay && !doi[z.Id]) doi[z.Id] = { TT: "CM" }; }); if (!soDoi()) tb("ok", "Mọi người đã được điểm danh."); return veDs(); }
        if (g("data-vr")) return gui("vaora", [{ Id: x.Id, Loai: g("data-vr") }], true);
        if (g("data-vrall")) {
            var vao = g("data-vrall") === "VAO", ds = S.Ngay !== S.HomNay ? [] : S.Nguoi.filter(function (z) { return !z.Khoa && !z.DaDuyet && !S.KhoaNgay && (vao ? !z.Vao : z.Vao && !z.Ra); });
            if (!ds.length) return tb("cho", S.Ngay !== S.HomNay ? "Vào / ra chỉ chấm cho hôm nay." : vao ? "Không còn ai chưa vào ca." : "Không còn ai chờ ra ca.");
            return gui("vaora", ds.map(function (z) { return { Id: z.Id, Loai: vao ? "VAO" : "RA" }; }), true);
        }
        if (b.hasAttribute("data-thieu")) return boSung(x);
        if (b.id === "ctBo") { doi = {}; loi = {}; ve(); return; }
        if (b.id === "ctGui") luu();
    });
    host.addEventListener("input", function (e) {
        var t = e.target;
        if (t.id === "ctTim") { tim = t.value; veDs(); return; }
        var f = t.getAttribute("data-f"); if (!f) return;
        var ng = t.closest(".ct-ng"), id = ng.getAttribute("data-id"), v = viecCua(S.Nguoi.filter(function (z) { return z.Id === id; })[0]), y = doi[id] || {}, n = tuSo(t.value);
        t.classList.toggle("sai", n !== n);
        if ((n == null ? 0 : n) === (v[f] || 0)) delete y[f]; else y[f] = t.value;
        if (Object.keys(y).length) doi[id] = y; else delete doi[id];
        ng.classList.toggle("doi", !!doi[id]); veLuu();
    });
    host.addEventListener("change", function (e) {
        if (e.target.id === "ctCv") { var c = e.target.value; roi(function () { cv = c; ve(); }); }
        if (e.target.id === "ctDa") { var a = e.target.value; roi(function () { duAn = a; tai().catch(function (l) { tb("loi", l.message); }); }); }
    });
    host.addEventListener("submit", function (e) {
        if (e.target.id !== "ctXm") return; e.preventDefault();
        var b = e.target.querySelector("button"); b.disabled = true; tb("dang", "Đang kiểm tra…");
        goi("xacminh", { SDT: d.getElementById("ctSdt").value.trim(), CCCD4: d.getElementById("ctC4").value.trim() }).then(function (r) {
            // máy cũng đang nhớ người này ở phần chấm công cá nhân → đổi sang mã mới (mã cũ vừa hết hiệu lực)
            try { var a = JSON.parse(doc("sbcc_tb_ds") || "[]"), cu = doc("sbcc_thietbi"); a.forEach(function (x) { if (x.ten === S.HoTen) { if (x.t === cu) ghi("sbcc_thietbi", r.ThietBi); x.t = r.ThietBi; } }); ghi("sbcc_tb_ds", JSON.stringify(a)); } catch (z) { }
            ghi(KHOA, r.ThietBi); return tai();
        }).catch(function (l) { b.disabled = false; tb("loi", l.message); });
    });
    w.addEventListener("beforeunload", function (e) { if (soDoi()) { e.preventDefault(); e.returnValue = ""; } });

    function bat() { tai().then(function () { if (S && S.Co) { mo = doc("sbct_mo") !== "0"; chinh.classList.toggle("ct-on", mo); ve(); } }, function () { /* không được giao / mất mạng: trang cá nhân như cũ */ }); }
    (w.sbccHash ? w.sbccHash() : Promise.resolve("")).then(function (h) { HASH = h || ""; bat(); }, bat);
    // trang mã dự án: đổi người trên máy dùng chung → nạp lại theo người đang chấm
    var ten = d.getElementById("ten"), tbCu = may();
    if (DIEM && ten && w.MutationObserver) new MutationObserver(function () { var m = may(); if (m !== tbCu && !soDoi()) { tbCu = m; duAn = ""; ngay = ""; S = null; ve(); bat(); } }).observe(ten, { childList: true, characterData: true, subtree: true });
})(window, document);
