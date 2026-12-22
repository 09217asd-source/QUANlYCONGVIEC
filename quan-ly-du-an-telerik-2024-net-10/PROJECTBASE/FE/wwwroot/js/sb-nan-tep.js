/* 06/12/2026 — SBNanTep: CHỈNH SỬA & LƯU TỆP TÀI LIỆU (ảnh JPG/PNG, PDF nhiều trang) — thành phần dùng chung.
   Mở từ nút «Chỉnh sửa» (✂ crop) của trình xem tệp chung (site.js sbXemTep → sbNanTep). Có thể gọi trực tiếp:
       SBNanTep.mo({ Url: "Files/…/a.pdf", Ten: "a.pdf" }, { xong: function () { … } })
   • Ảnh trang (BE vẽ PDF bằng Docnet) + 4 chấm tròn ở 4 góc TỰ NHẬN (OpenCV) + đường viền nối 4 điểm; kéo bằng chuột / cảm ứng (pointer events),
     kính lúp khi kéo; bàn phím: 1–4 chọn góc, mũi tên dịch 1px (Shift: 10px).
   • Thanh công cụ: chọn trang (PDF), Tự nhận góc, Cả trang, Xoay 90°, chế độ Giữ màu / Tăng nét / Thang xám / Scan đen trắng, Xem trước (BE WarpPerspective).
   • Lưu đè (BE giữ bản cũ thành phiên bản vN — «Phiên bản» xem / phục hồi theo lần) · Tải về bản đã sửa (PDF / ảnh) không ghi máy chủ.
   • Popup có nút ✕, Esc, bấm nền (đang có chỉnh sửa thì hỏi trước). Quyền: BE kiểm mọi lệnh (người tạo hồ sơ chứa tệp / CEO / uỷ quyền / quản trị). */
(function () {
    "use strict";
    if (window.SBNanTep) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var CHE_DO = [["goc", "Giữ màu", "fas fa-image"], ["net", "Tăng nét", "fas fa-adjust"], ["xam", "Thang xám", "fas fa-tint-slash"], ["scan", "Scan đen trắng", "fas fa-file-alt"]];
    var CA = [0, 0, 1, 0, 1, 1, 0, 1];
    function post(url, data, json) {
        return new Promise(function (ok, loi) {
            $.ajax(json ? { url: url, type: "POST", data: JSON.stringify(data), contentType: "application/json", dataType: "json", global: false } : { url: url, type: "POST", data: data, dataType: "json", global: false })
                .done(function (r) { if (r && r.IsSuccess) ok(r.Data); else loi(new Error((r && r.Message) || "Máy chủ không xử lý được.")); })
                .fail(function (x) { loi(new Error(x && x.status === 401 ? "Hết phiên đăng nhập — hãy đăng nhập lại." : "Không kết nối được máy chủ.")); });
        });
    }
    function laCa(g) { return !g || g.every(function (v, i) { return Math.abs(v - CA[i]) < 0.002; }); }
    // toạ độ chuẩn hoá trên ảnh gốc ↔ trên ảnh hiển thị đã xoay r (chiều kim đồng hồ)
    function xoayDiem(x, y, r) { return r === 90 ? [1 - y, x] : r === 180 ? [1 - x, 1 - y] : r === 270 ? [y, 1 - x] : [x, y]; }
    function nguocDiem(x, y, r) { return r === 90 ? [y, 1 - x] : r === 180 ? [1 - x, 1 - y] : r === 270 ? [1 - y, x] : [x, y]; }

    function mo(tep, o) {
        o = o || {};
        var file = String(tep && (tep.Url || tep.url) || ""), ten = String(tep && (tep.Ten || tep.ten) || file.split("/").pop());
        if (!file) return;
        var st = { tt: null, trang: 0, ds: {}, cheDo: "goc", xem: window.innerWidth >= 1200, dirty: false, ban: false },
            ns = ".snt" + Math.random().toString(36).slice(2, 7), truoc = document.activeElement;
        var $m = $("<div class='snt' role='dialog' aria-modal='true' aria-label='Chỉnh sửa tệp' tabindex='-1'><div class='snt-hop'>" +
            "<header class='snt-dau'><i class='fas fa-crop-alt' aria-hidden='true'></i><div><b>Chỉnh sửa tệp</b><small>" + E(ten) + "</small></div><button type='button' class='snt-x' data-s='dong' title='Đóng (Esc)' aria-label='Đóng'><i class='fas fa-times' aria-hidden='true'></i></button></header>" +
            "<div class='snt-cong'>" +
                "<div class='snt-nhom snt-trangs' hidden><button type='button' class='btn btn-light border' data-s='truoc' title='Trang trước (PgUp)' aria-label='Trang trước'><i class='fas fa-chevron-left' aria-hidden='true'></i></button><select class='form-control' data-s='trang' aria-label='Chọn trang'></select><button type='button' class='btn btn-light border' data-s='sau' title='Trang sau (PgDn)' aria-label='Trang sau'><i class='fas fa-chevron-right' aria-hidden='true'></i></button></div>" +
                "<div class='snt-nhom'><button type='button' class='btn btn-light border' data-s='tunhan' title='Tự nhận 4 góc tài liệu'><i class='fas fa-magic' aria-hidden='true'></i><span>Tự nhận góc</span></button><button type='button' class='btn btn-light border' data-s='ca' title='Chọn cả trang (không nắn)'><i class='fas fa-expand' aria-hidden='true'></i><span>Cả trang</span></button><button type='button' class='btn btn-light border' data-s='xoay' title='Xoay 90° theo chiều kim đồng hồ'><i class='fas fa-redo' aria-hidden='true'></i><span>Xoay 90°</span></button></div>" +
                "<div class='snt-nhom snt-gat' role='radiogroup' aria-label='Chế độ làm nét'>" + CHE_DO.map(function (c) { return "<button type='button' role='radio' data-che='" + c[0] + "' aria-checked='" + (c[0] === "goc") + "' title='" + c[1] + " (áp cho mọi trang)'><i class='" + c[2] + "' aria-hidden='true'></i><span>" + c[1] + "</span></button>"; }).join("") + "</div>" +
                "<div class='snt-nhom'><button type='button' class='btn btn-light border' data-s='xem' aria-pressed='false' title='Xem trước kết quả sau khi nắn'><i class='fas fa-eye' aria-hidden='true'></i><span>Xem trước</span></button></div>" +
            "</div>" +
            "<main class='snt-than'><div class='snt-san' data-s='san'><canvas tabindex='0' aria-label='Kéo 4 chấm tròn tới 4 góc tài liệu (phím 1–4 chọn góc, mũi tên để dịch)'></canvas><div class='snt-cho' data-s='cho'><i class='fas fa-spinner fa-spin' aria-hidden='true'></i><span>Đang mở tệp…</span></div><canvas class='snt-lup' width='132' height='132' aria-hidden='true'></canvas></div>" +
                "<aside class='snt-ket' data-s='ket' hidden><div class='snt-ket-dau'><b>Xem trước</b><small data-s='ketghi'></small><button type='button' class='snt-x' data-s='xemtat' title='Ẩn xem trước' aria-label='Ẩn xem trước'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='snt-ket-anh' data-s='ketanh'></div></aside></main>" +
            "<div class='snt-pb' data-s='pb' hidden></div>" +
            "<footer class='snt-chan'><div class='snt-tt' data-s='tt' role='status' aria-live='polite'></div><input type='text' class='form-control snt-lydo' data-s='lydo' maxlength='500' placeholder='Ghi chú lần sửa (không bắt buộc)' aria-label='Ghi chú lần sửa'>" +
                "<div class='snt-nut'><button type='button' class='btn btn-light border' data-s='phienban' title='Các bản cũ của tệp — xem / phục hồi'><i class='fas fa-history' aria-hidden='true'></i><span>Phiên bản</span><em data-s='sopb'></em></button>" +
                "<select class='form-control snt-dd' data-s='dd' aria-label='Định dạng tải về'></select><button type='button' class='btn btn-light border' data-s='tai' title='Tải về bản đã sửa (không ghi lên máy chủ)'><i class='fas fa-download' aria-hidden='true'></i><span>Tải về</span></button>" +
                "<button type='button' class='btn btn-light border' data-s='dong'>Huỷ</button><button type='button' class='btn btn-primary' data-s='luu' title='Ghi đè tệp trên máy chủ — bản hiện tại được giữ làm phiên bản cũ'><i class='fas fa-save' aria-hidden='true'></i><span>Lưu đè</span></button></div></footer>" +
            "</div></div>").appendTo("body");
        var q = function (k) { return $m.find("[data-s='" + k + "']"); }, cv = $m.find(".snt-san > canvas:first")[0], ctx = cv.getContext("2d"), lup = $m.find(".snt-lup")[0];
        var anh = null, khung = null, keo = -1, chon = 0, henXem = null, lanXem = 0;
        $("html").addClass("snt-mo"); setTimeout(function () { $m.addClass("is-hien"); $m.trigger("focus"); }, 10);

        function bao(chu, loai) { q("tt").attr("data-l", loai || "").html(chu || ""); }
        function trangHt() { var t = st.ds[st.trang]; if (!t) t = st.ds[st.trang] = { goc: CA.slice(), xoay: 0, tuNhan: null, nap: false }; return t; }
        function coChinh(t) { return t && (!laCa(t.goc) || t.xoay % 360 !== 0); }
        function dsChinh() {
            var l = [], n = st.tt ? st.tt.SoTrang : 1;
            for (var i = 0; i < n; i++) { var t = st.ds[i]; if (coChinh(t) || st.cheDo !== "goc") l.push({ Trang: i, Goc: t && !laCa(t.goc) ? t.goc : null, Xoay: t ? t.xoay : 0, CheDo: st.cheDo }); }
            return l;
        }
        function veTrangThai() {
            var l = dsChinh(), n = st.tt ? st.tt.SoTrang : 1;
            var tr = Object.keys(st.ds).filter(function (k) { return coChinh(st.ds[k]); }).map(function (k) { return +k + 1; }).sort(function (a, b) { return a - b; });
            st.dirty = l.length > 0;
            q("luu").prop("disabled", !st.dirty || st.ban);
            if (!st.tt) return;
            var t = trangHt();
            bao((n > 1 ? "Trang <b>" + (st.trang + 1) + "/" + n + "</b> · " : "") + (t.tay ? "<i class='fas fa-hand-pointer is-ok' aria-hidden='true'></i> đã chỉnh 4 góc bằng tay" : t.tuNhan === true ? "<i class='fas fa-check-circle is-ok' aria-hidden='true'></i> đã tự nhận 4 góc" : t.tuNhan === false ? "<i class='fas fa-info-circle' aria-hidden='true'></i> không thấy mép giấy — đang giữ cả trang (kéo 4 chấm nếu cần cắt)" : "kéo 4 chấm tròn tới 4 góc tài liệu") +
                (tr.length ? (n > 1 ? " · đã chỉnh trang " + tr.join(", ") : " · đã chỉnh") : "") + (st.cheDo !== "goc" ? " · chế độ «" + CHE_DO.filter(function (c) { return c[0] === st.cheDo; })[0][1] + "» cho mọi trang" : ""));
            q("trang").find("option").each(function () { var k = +this.value; this.textContent = "Trang " + (k + 1) + "/" + n + (coChinh(st.ds[k]) ? " ✓" : ""); });
        }

        // ===== vẽ =====
        function doKhung() {
            var san = q("san")[0], W = san.clientWidth, H = san.clientHeight, dpr = window.devicePixelRatio || 1;
            cv.width = Math.max(1, Math.round(W * dpr)); cv.height = Math.max(1, Math.round(H * dpr)); cv.style.width = W + "px"; cv.style.height = H + "px";
            if (!anh) { khung = null; return; }
            var t = trangHt(), dung = t.xoay % 180 !== 0, iw = dung ? anh.naturalHeight : anh.naturalWidth, ih = dung ? anh.naturalWidth : anh.naturalHeight, le = 22;
            var k = Math.min((W - 2 * le) / iw, (H - 2 * le) / ih); k = Math.max(k, 0.01);
            khung = { x: (W - iw * k) / 2, y: (H - ih * k) / 2, w: iw * k, h: ih * k, dpr: dpr };
        }
        function diemMan(i) { var t = trangHt(), p = xoayDiem(t.goc[i * 2], t.goc[i * 2 + 1], t.xoay); return [khung.x + p[0] * khung.w, khung.y + p[1] * khung.h]; }
        function veAnhXoay(c, kx, ky, kw, kh) {
            var t = trangHt(); c.save(); c.translate(kx + kw / 2, ky + kh / 2); c.rotate(t.xoay * Math.PI / 180);
            var dung = t.xoay % 180 !== 0, w = dung ? kh : kw, h = dung ? kw : kh; c.drawImage(anh, -w / 2, -h / 2, w, h); c.restore();
        }
        function ve() {
            var d = khung ? khung.dpr : 1; ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.clearRect(0, 0, cv.width, cv.height); if (!anh || !khung) return;
            ctx.setTransform(d, 0, 0, d, 0, 0);
            veAnhXoay(ctx, khung.x, khung.y, khung.w, khung.h);
            var p = [0, 1, 2, 3].map(diemMan), mau = getComputedStyle($m[0]).getPropertyValue("--primary-color").trim() || "#3c6ad6";
            ctx.beginPath(); ctx.rect(khung.x, khung.y, khung.w, khung.h); ctx.moveTo(p[0][0], p[0][1]); for (var i = 3; i >= 0; i--) ctx.lineTo(p[i][0], p[i][1]); ctx.closePath();
            ctx.fillStyle = "rgba(15,23,42,.45)"; ctx.fill("evenodd");
            ctx.beginPath(); ctx.moveTo(p[0][0], p[0][1]); for (i = 1; i < 4; i++) ctx.lineTo(p[i][0], p[i][1]); ctx.closePath();
            ctx.lineWidth = 2.5; ctx.strokeStyle = mau; ctx.stroke(); ctx.lineWidth = 1; ctx.strokeStyle = "rgba(255,255,255,.85)"; ctx.setLineDash([6, 6]); ctx.stroke(); ctx.setLineDash([]);
            p.forEach(function (a, j) {
                ctx.beginPath(); ctx.arc(a[0], a[1], j === keo ? 15 : 12, 0, Math.PI * 2); ctx.fillStyle = j === keo ? mau : "rgba(255,255,255,.92)"; ctx.fill();
                ctx.lineWidth = 3; ctx.strokeStyle = mau; ctx.stroke();
                if (j === chon && document.activeElement === cv) { ctx.beginPath(); ctx.arc(a[0], a[1], 19, 0, Math.PI * 2); ctx.lineWidth = 2; ctx.strokeStyle = mau; ctx.setLineDash([3, 3]); ctx.stroke(); ctx.setLineDash([]); }
            });
            veLup();
        }
        function veLup() {
            if (keo < 0 || !anh) { lup.style.display = "none"; return; }
            var a = diemMan(keo), c = lup.getContext("2d"), z = 2.6, R = 66;
            lup.style.display = "block"; lup.style.left = (a[0] < q("san")[0].clientWidth / 2 ? q("san")[0].clientWidth - 2 * R - 12 : 12) + "px"; lup.style.top = "12px";
            c.save(); c.clearRect(0, 0, 2 * R, 2 * R); c.beginPath(); c.arc(R, R, R - 2, 0, Math.PI * 2); c.clip(); c.fillStyle = "#fff"; c.fillRect(0, 0, 2 * R, 2 * R);
            c.translate(R - a[0] * z, R - a[1] * z); veAnhXoay(c, khung.x * z, khung.y * z, khung.w * z, khung.h * z); c.restore();
            c.strokeStyle = "rgba(0,0,0,.65)"; c.lineWidth = 1; c.beginPath(); c.moveTo(R - 10, R); c.lineTo(R + 10, R); c.moveTo(R, R - 10); c.lineTo(R, R + 10); c.stroke();
        }
        function veLai() { doKhung(); ve(); }

        // ===== trang =====
        function napTrang(k) {
            st.trang = k; q("trang").val(String(k)); var t = trangHt(), lan = ++lanXem; anh = null; ve(); q("cho").show().find("span").text("Đang đọc trang " + (k + 1) + "…");
            var im = new Image();
            im.onload = function () {
                if (lan !== lanXem) return; anh = im; q("cho").hide(); veLai();
                if (!t.nap) { t.nap = true; tuNhan(k, true); } else { veTrangThai(); xemTruocHen(); }
            };
            im.onerror = function () { if (lan !== lanXem) return; q("cho").show().find("span").text("Không đọc được trang này."); bao("Không đọc được ảnh trang " + (k + 1) + " từ máy chủ.", "loi"); };
            im.src = "/Home/NanTrang?file=" + encodeURIComponent(file) + "&trang=" + k + "&v=" + (st.tt.Sua || 0);
            q("truoc").prop("disabled", k <= 0); q("sau").prop("disabled", k >= st.tt.SoTrang - 1);
        }
        function tuNhan(k, dau) {
            bao("<i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tự nhận 4 góc…");
            return post("/Home/NanGoc", { file: file, trang: k }).then(function (d) {
                var t = st.ds[k] || (st.ds[k] = { goc: CA.slice(), xoay: 0, nap: true });
                t.tuNhan = !!d.TuNhan; t.tay = false; if (d.TuNhan || !dau) t.goc = (d.Goc || CA).slice();
                if (k === st.trang) { ve(); veTrangThai(); xemTruocHen(); }
            }, function (e) { bao(E(e.message), "loi"); });
        }

        // ===== xem trước =====
        function xemTruocHen() { if (!st.xem) return; clearTimeout(henXem); henXem = setTimeout(xemTruoc, 450); }
        function xemTruoc() {
            if (!st.xem || !st.tt) return; var t = trangHt(), lan = ++lanXem2;
            q("ketghi").text("Đang nắn…"); q("ket").addClass("is-dang");
            post("/Home/NanXemTruoc", { File: file, Trang: st.trang, Goc: laCa(t.goc) ? null : t.goc, Xoay: t.xoay, CheDo: st.cheDo }, true).then(function (d) {
                if (lan !== lanXem2) return; q("ket").removeClass("is-dang");
                q("ketanh").html("<img alt='Kết quả sau khi nắn trang " + (st.trang + 1) + "' src='data:image/jpeg;base64," + d.Anh + "'>"); q("ketghi").text(st.tt.SoTrang > 1 ? "Trang " + (st.trang + 1) : "");
            }, function (e) { if (lan !== lanXem2) return; q("ket").removeClass("is-dang"); q("ketghi").text(""); q("ketanh").html("<p class='snt-ket-loi'>" + E(e.message) + "</p>"); });
        }
        var lanXem2 = 0;
        function batXem(b) { st.xem = b; q("xem").attr("aria-pressed", b).toggleClass("is-bat", b); q("ket").prop("hidden", !b); $m.toggleClass("co-ket", b); setTimeout(veLai, 0); if (b) xemTruoc(); }

        // ===== kéo góc (chuột + cảm ứng: pointer events) =====
        function viTri(e) { var r = cv.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; }
        function datDiem(i, mx, my) {
            var t = trangHt(), nx = Math.max(0, Math.min(1, (mx - khung.x) / khung.w)), ny = Math.max(0, Math.min(1, (my - khung.y) / khung.h)), g = nguocDiem(nx, ny, t.xoay);
            t.goc[i * 2] = g[0]; t.goc[i * 2 + 1] = g[1];
        }
        cv.addEventListener("pointerdown", function (e) {
            if (!khung || e.button > 0) return; var p = viTri(e), tot = -1, kc = e.pointerType === "touch" ? 34 : 24;
            [0, 1, 2, 3].forEach(function (i) { var a = diemMan(i), d = Math.hypot(a[0] - p[0], a[1] - p[1]); if (d < kc) { kc = d; tot = i; } });
            if (tot < 0) return; e.preventDefault(); keo = chon = tot; try { cv.setPointerCapture(e.pointerId); } catch (er) { } ve();
        });
        cv.addEventListener("pointermove", function (e) {
            if (keo < 0) { if (khung && e.pointerType === "mouse") { var p0 = viTri(e), gan = [0, 1, 2, 3].some(function (i) { var a = diemMan(i); return Math.hypot(a[0] - p0[0], a[1] - p0[1]) < 24; }); cv.style.cursor = gan ? "grab" : "default"; } return; }
            e.preventDefault(); var p = viTri(e); datDiem(keo, p[0], p[1]); cv.style.cursor = "grabbing"; ve();
        });
        function tha(e) { if (keo < 0) return; try { cv.releasePointerCapture(e.pointerId); } catch (er) { } keo = -1; ve(); trangHt().tay = true; veTrangThai(); xemTruocHen(); }
        cv.addEventListener("pointerup", tha); cv.addEventListener("pointercancel", tha);
        cv.addEventListener("focus", ve); cv.addEventListener("blur", ve);
        cv.addEventListener("keydown", function (e) {
            if (!khung) return; var k = e.key;
            if (/^[1-4]$/.test(k)) { chon = +k - 1; ve(); e.preventDefault(); return; }
            var dx = k === "ArrowLeft" ? -1 : k === "ArrowRight" ? 1 : 0, dy = k === "ArrowUp" ? -1 : k === "ArrowDown" ? 1 : 0; if (!dx && !dy) return;
            e.preventDefault(); e.stopPropagation(); var b = e.shiftKey ? 10 : 1, a = diemMan(chon); datDiem(chon, a[0] + dx * b, a[1] + dy * b); trangHt().tay = true; ve(); veTrangThai(); xemTruocHen();
        });

        // ===== phiên bản =====
        function vePhienBan(ds) {
            st.tt.PhienBan = ds || []; q("sopb").text(st.tt.PhienBan.length ? st.tt.PhienBan.length : "");
            var h = st.tt.PhienBan.length ? st.tt.PhienBan.map(function (p) {
                return "<li><div><b>v" + p.PhienBan + "</b> <span>" + E(p.Ten || "") + "</span><small>" + E(kendo.toString(new Date(p.Luc), "dd/MM/yyyy HH:mm")) + " · " + E(p.Nguoi || "") + (p.KichThuoc ? " · " + Math.round(p.KichThuoc / 1024).toLocaleString("vi-VN") + " KB" : "") + (p.LyDo ? " · " + E(p.LyDo) : "") + "</small></div>" +
                    "<button type='button' class='btn btn-light border' data-pb-xem='" + E(p.Tep) + "' data-ten='" + E("v" + p.PhienBan + " - " + (p.Ten || "")) + "'><i class='fas fa-eye' aria-hidden='true'></i><span>Xem</span></button><button type='button' class='btn btn-light border' data-pb-hoi='" + p.PhienBan + "'><i class='fas fa-undo' aria-hidden='true'></i><span>Phục hồi</span></button></li>";
            }).join("") : "<li class='snt-pb-trong'>Tệp chưa có bản cũ — mỗi lần «Lưu đè», bản đang dùng được giữ lại ở đây.</li>";
            q("pb").html("<div class='snt-pb-dau'><b>Phiên bản cũ của tệp</b><small>Phục hồi = bản đang dùng cũng được lưu thành phiên bản mới, không mất gì.</small><button type='button' class='snt-x' data-s='pbtat' aria-label='Đóng phiên bản'><i class='fas fa-times' aria-hidden='true'></i></button></div><ul>" + h + "</ul>");
        }

        // ===== mở =====
        post("/Home/NanMo", { file: file }).then(function (d) {
            st.tt = d; var n = d.SoTrang || 1;
            if (n > 1) { $m.find(".snt-trangs").prop("hidden", false); var s = ""; for (var i = 0; i < n; i++) s += "<option value='" + i + "'>Trang " + (i + 1) + "/" + n + "</option>"; q("trang").html(s); }
            q("dd").html((d.Loai === "pdf" ? "<option value='goc'>PDF (mọi trang)</option><option value='jpg'>Ảnh JPG (trang đang xem)</option>" : "<option value='goc'>Ảnh " + E((d.Ten.split(".").pop() || "").toUpperCase()) + "</option><option value='pdf'>PDF</option>"));
            vePhienBan(d.PhienBan); napTrang(0); veTrangThai();
            if (st.xem) batXem(true);
        }, function (e) { q("cho").html("<i class='fas fa-lock' aria-hidden='true'></i><span>" + E(e.message) + "</span>"); bao(E(e.message), "loi"); q("luu,tai,tunhan,ca,xoay,xem,phienban").prop("disabled", true); $m.find("[data-che]").prop("disabled", true); });

        // ===== lưu / tải =====
        function luu() {
            var l = dsChinh(); if (!l.length || st.ban) return; st.ban = true; veTrangThai();
            bao("<i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang nắn và lưu " + (st.tt.SoTrang > 1 ? st.tt.SoTrang + " trang" : "tệp") + "…");
            post("/Home/NanLuu", { File: file, DsTrang: l, Kieu: "DE", LyDo: q("lydo").val() }, true).then(function (d) {
                st.ban = false; st.dirty = false; if (window.toastr) toastr.success("Đã lưu tệp — bản cũ giữ là v" + d.PhienBanCu + ".");
                dong(true); if (o.xong) o.xong(d);
            }, function (e) { st.ban = false; veTrangThai(); bao(E(e.message), "loi"); });
        }
        function tai() {
            if (st.ban || !st.tt) return; st.ban = true; var nut = q("tai").prop("disabled", true);
            bao("<i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang tạo bản đã sửa…");
            post("/Home/NanLuu", { File: file, DsTrang: dsChinh(), Kieu: "TAI", DinhDang: q("dd").val(), Trang: st.trang }, true).then(function (d) {
                st.ban = false; nut.prop("disabled", false); veTrangThai();
                var b = atob(d.NoiDungBase64), u8 = new Uint8Array(b.length); for (var i = 0; i < b.length; i++) u8[i] = b.charCodeAt(i);
                var url = URL.createObjectURL(new Blob([u8], { type: d.LoaiFile })), a = document.createElement("a"); a.href = url; a.download = d.Ten; document.body.appendChild(a); a.click(); a.remove(); setTimeout(function () { URL.revokeObjectURL(url); }, 4000);
            }, function (e) { st.ban = false; nut.prop("disabled", false); veTrangThai(); bao(E(e.message), "loi"); });
        }

        // ===== đóng =====
        function dong(bo) {
            if (!bo && st.dirty && !confirm("Bỏ các chỉnh sửa chưa lưu?")) return;
            clearTimeout(henXem); $(window).off(ns); document.removeEventListener("keydown", phim, true); $m.remove(); if (!$(".snt").length) $("html").removeClass("snt-mo");
            try { if (truoc && truoc.focus) truoc.focus(); } catch (er) { }
        }
        function phim(e) {   // chặn phím của trình xem tệp phía dưới khi khung chỉnh đang mở
            if (!document.contains($m[0])) return;
            if (e.key === "Escape") { e.preventDefault(); e.stopImmediatePropagation(); if (!q("pb").prop("hidden")) q("pb").prop("hidden", true); else dong(); return; }
            if ($(e.target).closest(".snt").length) { if (st.tt && st.tt.SoTrang > 1 && (e.key === "PageDown" || e.key === "PageUp") && !$(e.target).is("input,select")) { e.preventDefault(); var k = st.trang + (e.key === "PageDown" ? 1 : -1); if (k >= 0 && k < st.tt.SoTrang) napTrang(k); } e.stopImmediatePropagation(); }
        }
        document.addEventListener("keydown", phim, true);
        $(window).on("resize" + ns, function () { clearTimeout(st.hr); st.hr = setTimeout(veLai, 120); });
        $m.on("mousedown", function (e) { st.nen = e.target === $m[0]; }).on("click", function (e) { if (e.target === $m[0] && st.nen) dong(); });
        $m.on("click", "[data-s]", function () {
            var k = this.getAttribute("data-s"), t = st.tt ? trangHt() : null;
            if (k === "dong") dong(); else if (k === "luu") luu(); else if (k === "tai") tai();
            else if (k === "truoc" && st.trang > 0) napTrang(st.trang - 1); else if (k === "sau" && st.tt && st.trang < st.tt.SoTrang - 1) napTrang(st.trang + 1);
            else if (k === "tunhan" && t) tuNhan(st.trang, false);
            else if (k === "ca" && t) { t.goc = CA.slice(); t.tuNhan = null; t.tay = false; ve(); veTrangThai(); xemTruocHen(); }
            else if (k === "xoay" && t) { t.xoay = (t.xoay + 90) % 360; veLai(); veTrangThai(); xemTruocHen(); }
            else if (k === "xem") batXem(!st.xem); else if (k === "xemtat") batXem(false);
            else if (k === "phienban") q("pb").prop("hidden", !q("pb").prop("hidden")); else if (k === "pbtat") q("pb").prop("hidden", true);
        }).on("change", "[data-s='trang']", function () { napTrang(+this.value); })
          .on("click", "[data-che]", function () { st.cheDo = this.getAttribute("data-che"); $m.find("[data-che]").attr("aria-checked", function () { return String(this.getAttribute("data-che") === st.cheDo); }); veTrangThai(); xemTruocHen(); if (!st.xem && st.cheDo !== "goc") batXem(true); })
          .on("click", "[data-pb-xem]", function () { if (window.sbXemTepUrl) window.sbXemTepUrl(this.getAttribute("data-pb-xem"), this.getAttribute("data-ten"), null); })
          .on("click", "[data-pb-hoi]", function () {
              var v = +this.getAttribute("data-pb-hoi"); if (!confirm("Phục hồi tệp về phiên bản v" + v + "? Bản đang dùng sẽ được lưu thành phiên bản mới.")) return;
              bao("<i class='fas fa-spinner fa-spin' aria-hidden='true'></i> Đang phục hồi v" + v + "…");
              post("/Home/NanPhucHoi", { file: file, phienBan: v }).then(function (d) { if (window.toastr) toastr.success("Đã phục hồi v" + v + " — bản trước đó giữ là v" + d.PhienBanCu + "."); dong(true); if (o.xong) o.xong(d); }, function (e) { bao(E(e.message), "loi"); });
          });
        setTimeout(veLai, 30);
        return { dong: dong };
    }
    window.SBNanTep = { mo: mo };
})();
