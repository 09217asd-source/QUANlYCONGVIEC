/* 11/12/2026 — QUẢN TRỊ CẬP NHẬT & PHỤC HỒI HỆ THỐNG (cập nhật không gián đoạn — cổng điều phối + YARP, BE/Helper/CapNhat)
   Dùng ở: /CauHinhHeThong/CapNhatHeThong và tab «Cập nhật & Phục hồi» của /CauHinhHeThong (chỉ tài khoản quản trị cấp cao).
   API: /CauHinhHeThong/CapNhatApi/{status|history|upload|repair|<id>/deploy|<id>/rollback|<id>/repair|<id>/logs} → BE api/system/updates/…
   Gói nhận: gói chuẩn build-release.ps1 (manifest.json) hoặc gói thô BE / FE (trừ wwwroot) / wwwroot — tệp trong gói chép đè, tệp thiếu giữ bản đang chạy.
   SBCapNhatHT.mount($el, { laQuanTri: true }) */
(function (w, $) {
    "use strict";
    if (w.SBCapNhatHT) return;
    var E = function (s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    var NG = function (v, f) { if (!v) return ""; var d = w.kendo ? kendo.parseDate(v) : new Date(v); if (!d) d = new Date(v); return isNaN(d) ? "" : (w.kendo ? kendo.toString(d, f || "HH:mm dd/MM/yyyy") : d.toLocaleString("vi-VN")); };
    var KB = function (b) { if (b == null) return ""; return b > 1048576 ? (b / 1048576).toFixed(1) + " MB" : Math.max(1, Math.round(b / 1024)) + " KB"; };
    var API = "/CauHinhHeThong/CapNhatApi/";
    var TEN_THA = "Kéo thả tệp .zip, tệp lẻ hoặc thư mục vào đây — hoặc bấm để chọn";
    var PHU_THA = "Chỉ cần tải lên phần muốn cập nhật: tệp có trong gói chép đè, tệp khác giữ nguyên bản đang chạy. Cấu hình kết nối máy chủ không bao giờ bị ghi đè.";

    function api(lenh, post) {
        var d = $.Deferred();
        $.ajax({ url: API + lenh, type: post ? "POST" : "GET", contentType: "application/json; charset=utf-8", data: post ? "{}" : undefined, dataType: "json", global: false, cache: false, timeout: 120000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không thực hiện được."); })
            .fail(function (x) { d.reject(x && x.status === 403 ? (x.responseText || "Không có quyền.") : x && x.status === 401 ? "Phiên đăng nhập đã hết hạn." : (x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ.")); });
        return d.promise();
    }
    // 12/12/2026 — lệnh có thân JSON (duyệt / hẹn giờ / tạo khoá)
    function apiJ(lenh, obj) {
        var d = $.Deferred();
        $.ajax({ url: API + lenh, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(obj || {}), dataType: "json", global: false, cache: false, timeout: 120000 })
            .done(function (r) { if (r && r.IsSuccess) d.resolve(r.Data); else d.reject((r && r.Message) || "Không thực hiện được."); })
            .fail(function (x) { d.reject(x && x.status === 403 ? (x.responseText || "Không có quyền.") : (x && x.responseText && x.responseText.length < 300 ? x.responseText : "Không kết nối được máy chủ.")); });
        return d.promise();
    }
    function bao(ok, m) { if (ok && w.showSuccessNotify) showSuccessNotify(m); else if (!ok && w.showErrorNotify) showErrorNotify(m); else alert(m); }

    var PV = { FullStack: ["Cả BE & FE", "ca"], BackendOnly: ["Chỉ BE", "be"], FrontendOnly: ["Chỉ FE", "fe"] };
    function badgePV(p) { var x = PV[p]; return x ? "<span class='cnht-pv " + x[1] + "'>" + x[0] + "</span>" : ""; }
    var TT = { Uploaded: ["Đã tải lên", "xam"], Verifying: ["Đang kiểm tra", "canh"], Deploying: ["Đang cài", "canh"], Active: ["Đã cài", "ok"], Failed: ["Lỗi", "loi"], RolledBack: ["Đã quay lui", "xam"] };
    function chipTT(b) { if (b.IsCurrent) return "<span class='cnht-chip ok'><i class='fas fa-play-circle'></i>Đang chạy</span>"; var x = TT[b.Status] || [b.Status, "xam"]; return "<span class='cnht-chip " + x[1] + "'>" + E(x[0]) + "</span>"; }
    var LOAI = { "": ["Tự nhận", "fas fa-magic", "Gói chuẩn (có manifest.json) hoặc tự nhận theo nội dung"], BE: ["BE", "fas fa-server", "Nội dung thư mục deploy BE"], FE: ["FE (trừ wwwroot)", "fas fa-desktop", "Nội dung thư mục deploy FE, bỏ qua wwwroot"], wwwroot: ["wwwroot", "fas fa-folder-open", "Nội dung thư mục wwwroot của FE"] };

    function css() {
        if (document.getElementById("sbCnhtCss")) return;
        var s = document.createElement("style"); s.id = "sbCnhtCss";
        s.textContent =
            ".cnht{display:flex;flex-direction:column;gap:10px}.cnht *{box-sizing:border-box}" +
            ".cnht-the{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-khung,10px);padding:14px 16px;display:flex;flex-direction:column;gap:12px;min-width:0}" +
            ".cnht-dau{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.cnht-dau h3{flex:1 1 auto;font-size:14.5px;font-weight:700;margin:0;display:flex;gap:8px;align-items:center;color:var(--text-title-color,#35445c)}.cnht-dau h3 i{color:var(--primary-color,#3166b3)}" +
            ".cnht-chip{display:inline-flex;align-items:center;gap:6px;padding:2px 10px;border-radius:999px;border:1px solid currentColor;font-size:12.5px;font-weight:600;white-space:nowrap}" +
            ".cnht-chip.ok{color:var(--success,#198754)}.cnht-chip.canh{color:var(--warning-dark,#b7791f)}.cnht-chip.loi{color:var(--danger,#dc3545)}.cnht-chip.xam{color:var(--text-muted,#6b7686)}" +
            ".cnht-pv{display:inline-flex;align-items:center;padding:2px 9px;border-radius:6px;font-size:12px;font-weight:700;white-space:nowrap;border:1px solid currentColor}" +
            ".cnht-pv.ca{color:var(--primary-color,#3166b3)}.cnht-pv.be{color:var(--info,#0d6efd)}.cnht-pv.fe{color:var(--success,#198754)}" +
            ".cnht-o{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);overflow:hidden}" +
            ".cnht-o>div{padding:10px 12px;border-right:1px solid var(--border-color-grid,#ecf0f5);border-bottom:1px solid var(--border-color-grid,#ecf0f5);min-width:0;display:flex;flex-direction:column;gap:3px}" +
            ".cnht-o small{color:var(--text-muted,#6b7686);font-size:12px}.cnht-o b{font-size:14px;overflow-wrap:anywhere}.cnht-o b.so{font-size:18px;color:var(--primary-color,#3166b3)}.cnht-o em{font-style:normal;font-size:12px;color:var(--text-muted,#6b7686);overflow-wrap:anywhere}" +
            ".cnht-ghi{margin:0;color:var(--text-muted,#6b7686);font-size:13px;line-height:1.55}.cnht-ghi code{font-size:12px}" +
            ".cnht-bao{padding:10px 12px;border-radius:var(--sb-bo-o,8px);border:1px solid currentColor;font-size:13.5px}.cnht-bao.loi{color:var(--danger,#dc3545)}.cnht-bao.canh{color:var(--warning-dark,#b7791f)}.cnht-bao.ok{color:var(--success,#198754)}.cnht-bao span{color:var(--text-color,#35445c)}" +
            ".cnht-nut{display:flex;gap:8px;flex-wrap:wrap;align-items:center}.cnht-nut.phai{justify-content:flex-end}" +
            ".cnht .btn.cnht-b{min-height:41px;border-radius:var(--sb-bo-o,8px);min-width:max-content;padding:0 14px;display:inline-flex;align-items:center;justify-content:center;gap:8px;background:var(--bg-card,#fff);border:1px solid var(--border-color,#d6dbe3);color:var(--primary-color,#3166b3);font-weight:600}" +
            ".cnht .btn.cnht-b.do{color:var(--danger,#dc3545)}.cnht .btn.cnht-b.xanh{color:var(--success,#198754)}.cnht .btn.cnht-b.nho{min-height:34px;padding:0 10px;font-size:12.5px}.cnht .btn.cnht-b:disabled{opacity:.45;cursor:not-allowed}" +
            ".cnht-luoi{display:grid;grid-template-columns:minmax(0,1.3fr) minmax(0,1fr);gap:10px}" +
            ".cnht-loai{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px}" +
            ".cnht-loai button{min-height:52px;border-radius:var(--sb-bo-o,8px);border:1px solid var(--border-color,#d6dbe3);background:var(--bg-card,#fff);color:var(--text-color,#35445c);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;font-size:13px;font-weight:600;padding:6px;cursor:pointer;min-width:0}" +
            ".cnht-loai button small{font-weight:400;font-size:11.5px;color:var(--text-muted,#6b7686);text-align:center;line-height:1.25}" +
            ".cnht-loai button.chon{border-color:var(--primary-color,#3166b3);color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3)}" +
            ".cnht-tha{border:2px dashed var(--border-color,#c9d1dc);border-radius:var(--sb-bo-khung,10px);min-height:130px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;padding:14px;text-align:center;cursor:pointer;color:var(--text-muted,#6b7686);transition:border-color .15s,background .15s}" +
            ".cnht-tha.keo{border-color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 6%,transparent)}.cnht-tha i.to{font-size:28px;color:var(--primary-color,#3166b3)}.cnht-tha b{color:var(--text-color,#35445c);overflow-wrap:anywhere}" +
            ".cnht-o2{display:grid;grid-template-columns:1fr 1fr;gap:8px}.cnht-o2 label,.cnht-nhan{font-size:12.5px;color:var(--text-muted,#6b7686);margin:0 0 3px;display:block}" +
            ".cnht input.form-control,.cnht textarea.form-control{min-height:41px;border-radius:var(--sb-bo-o,8px)}" +
            ".cnht-tick{display:flex;align-items:center;gap:8px;min-height:41px;font-size:13.5px;cursor:pointer}.cnht-tick input{width:18px;height:18px}" +
            ".cnht-thanh{height:8px;border-radius:99px;background:var(--border-color-grid,#ecf0f5);overflow:hidden}.cnht-thanh>i{display:block;height:100%;width:0;background:var(--primary-color,#3166b3);transition:width .2s}" +
            ".cnht-buoc{list-style:none;margin:0;padding:0;display:flex;flex-direction:column;gap:6px}" +
            ".cnht-buoc li{display:grid;grid-template-columns:28px minmax(0,1fr) auto;gap:8px;align-items:start;padding:7px 10px;border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);font-size:13.5px}" +
            ".cnht-buoc li i{font-size:16px;margin-top:2px;text-align:center}.cnht-buoc li small{display:block;color:var(--text-muted,#6b7686);font-size:12px;overflow-wrap:anywhere}" +
            ".cnht-buoc li.cho i{color:var(--text-muted,#9aa3b1)}.cnht-buoc li.dang{border-color:var(--primary-color,#3166b3)}.cnht-buoc li.dang i{color:var(--primary-color,#3166b3)}.cnht-buoc li.xong i{color:var(--success,#198754)}.cnht-buoc li.loi{border-color:var(--danger,#dc3545)}.cnht-buoc li.loi i{color:var(--danger,#dc3545)}.cnht-buoc li.boqua{opacity:.65}" +
            ".cnht-buoc li time{font-size:12px;color:var(--text-muted,#6b7686);white-space:nowrap}" +
            ".cnht-log{background:#111827;color:#d1fae5;font:12px/1.5 ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;border-radius:var(--sb-bo-o,8px);padding:10px 12px;min-height:240px;max-height:420px;overflow:auto;white-space:pre-wrap;word-break:break-word;margin:0}" +
            ".cnht-bang{overflow-x:auto;border:1px solid var(--border-color-grid,#ecf0f5);border-radius:var(--sb-bo-o,8px);min-height:413px}" +
            ".cnht-bang table{width:100%;border-collapse:collapse;font-size:13px}.cnht-bang th{position:sticky;top:0;background:var(--bg-header-grid,#f5f7fa);text-align:left;font-weight:600;padding:9px 10px;white-space:nowrap;color:var(--text-title-color,#35445c);border-bottom:1px solid var(--border-color-grid,#ecf0f5)}" +
            ".cnht-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);vertical-align:top}.cnht-bang td small{display:block;color:var(--text-muted,#6b7686);font-size:12px}.cnht-bang tr.hien td{background:color-mix(in srgb,var(--success,#198754) 5%,transparent)}" +
            ".cnht-bang td.tt{white-space:nowrap}.cnht-bang td.tt .cnht-nut{flex-wrap:nowrap}.cnht-bang .loi-nho{color:var(--danger,#dc3545);font-size:12px;max-width:340px;overflow-wrap:anywhere}" +
            ".cnht-rong{display:flex;align-items:center;justify-content:center;min-height:200px;color:var(--text-muted,#6b7686)}" +
            ".cnht-phu{position:fixed;inset:0;background:rgba(15,23,42,.45);z-index:10050;display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".cnht-hop{background:var(--color-white,#fff);border-radius:var(--sb-bo-khung,10px);width:min(920px,100%);max-height:90vh;display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".cnht-hop.nho{width:min(520px,100%)}.cnht-hop header{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.cnht-hop header b{flex:1;font-size:14.5px}" +
            ".cnht-hop header button{width:41px;height:41px;border:0;background:transparent;font-size:18px;color:var(--text-muted,#6b7686);border-radius:8px;cursor:pointer}.cnht-hop header button:hover{background:var(--border-color-grid,#ecf0f5)}" +
            ".cnht-hop .than{padding:14px;overflow:auto;display:flex;flex-direction:column;gap:10px}.cnht-hop footer{display:flex;justify-content:flex-end;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color-grid,#ecf0f5)}" +
            "@media(max-width:991.98px){.cnht-luoi{grid-template-columns:1fr}}" +
            "@media(max-width:767.98px){.cnht-o{grid-template-columns:1fr 1fr}.cnht-loai{grid-template-columns:1fr 1fr}.cnht-o2{grid-template-columns:1fr}.cnht-the{padding:10px}.cnht-nut.phai .btn.cnht-b{flex:1 1 0}.cnht-phu{padding:0}.cnht-hop{max-height:100vh;height:100%;border-radius:0}}";
        document.head.appendChild(s);
    }

    // hộp nổi chung: ✕, Esc, bấm nền
    function hop(tieuDe, noiDung, nut, nho) {
        var $p = $("<div class='cnht-phu' role='dialog' aria-modal='true'><div class='cnht-hop" + (nho ? " nho" : "") + "'><header><b></b><button type='button' aria-label='Đóng' title='Đóng (Esc)'>&times;</button></header><div class='than'></div>" + (nut ? "<footer></footer>" : "") + "</div></div>");
        $p.find("header b").text(tieuDe);
        $p.find(".than").append(noiDung);
        function dong() { $(document).off("keydown.cnhtHop"); $p.remove(); }
        $p.on("click", function (e) { if (e.target === $p[0]) dong(); });
        $p.find("header button").on("click", dong);
        $(document).on("keydown.cnhtHop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        (nut || []).forEach(function (n) {
            var $b = $("<button type='button' class='btn cnht-b'></button>").addClass(n.cls || "").html(n.html);
            $b.on("click", function () { if (n.bam && n.bam() === false) return; dong(); });
            $p.find("footer").append($b);
        });
        $p.addClass("cnht").appendTo(document.body);
        return { dong: dong, $: $p };
    }
    function xacNhan(tieuDe, noiDung, nhanNut, cls, ok) {
        hop(tieuDe, $("<div class='cnht-ghi' style='color:inherit;font-size:14px'></div>").html(noiDung), [
            { html: "Huỷ" },
            { html: nhanNut, cls: cls || "", bam: ok }
        ], true);
    }

    function mount($r, o) {
        o = o || {}; css();
        if (!o.laQuanTri) { $r.html("<div class='cnht'><div class='cnht-bao canh'><b>Bạn chưa được phân quyền</b> <span>chức năng «Cập nhật &amp; Phục hồi hệ thống» (nhóm Hệ thống). Nhờ admin cấp quyền ở Phân quyền.</span></div></div>"); return {}; }
        // 11/12/2026: quyền theo chức năng — Thêm = tải gói lên, Cập nhật = cài đặt / rollback / sửa chữa (admin mặc định đủ)
        var Q = { them: o.them !== false, capNhat: o.capNhat !== false };
        $r.html(
            "<div class='cnht'>" +
            "<section class='cnht-the' data-k='tongquan'><div class='cnht-rong'>Đang tải…</div></section>" +
            "<section class='cnht-the' data-k='trienkhai'><div class='cnht-rong'>Đang tải…</div></section>" +
            "<div class='cnht-luoi'>" +
            (Q.them ? "<section class='cnht-the' data-k='tailen'></section>" : "") +
            "<section class='cnht-the' data-k='tientrinh'></section>" +
            "</div>" +
            "<section class='cnht-the' data-k='lichsu'><div class='cnht-dau'><h3><i class='fas fa-history'></i>Lịch sử cập nhật</h3><a class='btn cnht-b nho' href='/CauHinhHeThong/TepKhongDangNhap' title='Nhật ký tệp /Files/… mở khi chưa đăng nhập (12/12/2026)'><i class='fas fa-user-lock'></i>Tệp mở khi chưa đăng nhập</a><button type='button' class='btn cnht-b nho' data-act='tai-ls'><i class='fas fa-sync-alt'></i>Tải lại</button></div><div class='cnht-bang'><div class='cnht-rong'>Đang tải…</div></div></section>" +
            "</div>");
        var $tk = $r.find("[data-k=trienkhai]");
        var $tq = $r.find("[data-k=tongquan]"), $tl = $r.find("[data-k=tailen]"), $tt = $r.find("[data-k=tientrinh]"), $ls = $r.find("[data-k=lichsu] .cnht-bang");
        var st = { tuDong: 0, maTT: null, dangChay: false, hen: null, loai: "", tep: null, teps: [], dangTai: false, huy: false, log: [], cheDo: null, feDaGui: {}, matKetNoi: 0 };

        // ───── tải lên ─────
        function veTaiLen() {
            var h = "<div class='cnht-dau'><h3><i class='fas fa-cloud-upload-alt'></i>Tải lên cập nhật</h3></div>" +
                "<div><span class='cnht-nhan'>Loại gói</span><div class='cnht-loai'>";
            Object.keys(LOAI).forEach(function (k) { h += "<button type='button' data-loai='" + k + "' class='" + (st.loai === k ? "chon" : "") + "' title='" + E(LOAI[k][2]) + "'><i class='" + LOAI[k][1] + "'></i>" + E(LOAI[k][0]) + "<small>" + E(LOAI[k][2]) + "</small></button>"; });
            h += "</div></div>" +
                "<div class='cnht-tha' tabindex='0' role='button' aria-label='Chọn hoặc kéo thả tệp .zip, tệp lẻ hoặc thư mục'><i class='fas fa-file-archive to'></i><b data-k='ten'>" + TEN_THA + "</b><span data-k='phu'>" + PHU_THA + "</span><span data-k='badge'></span></div>" +
                "<input type='file' data-k='f1' multiple hidden><input type='file' data-k='fd' webkitdirectory hidden>" +
                "<div class='cnht-nut'><button type='button' class='btn cnht-b nho' data-act='chon-tep'><i class='fas fa-file'></i>Chọn tệp</button><button type='button' class='btn cnht-b nho' data-act='chon-tm'><i class='fas fa-folder-open'></i>Chọn thư mục</button></div>" +
                "<div data-k='o-con' hidden><label class='cnht-nhan'>Đặt các tệp lẻ vào thư mục con (tuỳ chọn)</label><input class='form-control' data-k='con' maxlength='200' placeholder='vd js hoặc Views/HeThong — để trống = gốc thư mục BE / FE / wwwroot'></div>" +
                "<div class='cnht-o2'><div><label>Phiên bản (tuỳ chọn — gói BE/FE/wwwroot)</label><input class='form-control' data-k='pb' maxlength='60' placeholder='vd 2026.12.11-b2'></div>" +
                "<div><label>&nbsp;</label><label class='cnht-tick'><input type='checkbox' data-k='tucai'>Tự cài ngay khi hợp lệ</label></div></div>" +
                "<div><label class='cnht-nhan'>Ghi chú phát hành</label><textarea class='form-control' rows='2' data-k='ghichu' maxlength='4000' placeholder='Nội dung thay đổi…'></textarea></div>" +
                "<div class='cnht-thanh' hidden><i></i></div>" +
                "<div data-k='kq'></div>" +
                "<div class='cnht-nut phai'><button type='button' class='btn cnht-b' data-act='bo' disabled><i class='fas fa-times'></i>Bỏ chọn</button><button type='button' class='btn cnht-b xanh' data-act='tai' disabled><i class='fas fa-upload'></i>Tải lên &amp; kiểm tra</button></div>";
            $tl.html(h);
            var $tha = $tl.find(".cnht-tha"), $inp = $tl.find("[data-k=f1]"), $dir = $tl.find("[data-k=fd]");
            $tha.on("click keydown", function (e) { if (e.type === "click" || e.key === "Enter" || e.key === " ") { e.preventDefault(); if (!st.dangTai) $inp.trigger("click"); } });
            $tl.on("click", "[data-act=chon-tep]", function () { if (!st.dangTai) $inp.trigger("click"); });
            $tl.on("click", "[data-act=chon-tm]", function () { if (!st.dangTai) $dir.trigger("click"); });
            $inp.on("change", function () { chonDs([].map.call(this.files || [], function (f) { return { f: f, p: f.name }; })); this.value = ""; });
            $dir.on("change", function () { chonDs([].map.call(this.files || [], function (f) { return { f: f, p: boGoc(f.webkitRelativePath || f.name) }; })); this.value = ""; });
            $tha.on("dragover dragenter", function (e) { e.preventDefault(); e.stopPropagation(); $tha.addClass("keo"); })
                .on("dragleave dragend", function (e) { e.preventDefault(); $tha.removeClass("keo"); })
                .on("drop", function (e) { e.preventDefault(); e.stopPropagation(); $tha.removeClass("keo"); docTha(e.originalEvent.dataTransfer).then(chonDs); });
            $tl.on("click", "[data-loai]", function () { st.loai = $(this).data("loai") || ""; $tl.find("[data-loai]").removeClass("chon"); $(this).addClass("chon"); veBadge(); });
            $tl.on("click", "[data-act=bo]", function () { st.tep = null; st.teps = []; veBadge(); });
            $tl.on("click", "[data-act=tai]", taiLen);
            veBadge();
        }
        function doanPV() {
            if (st.loai === "BE") return "BackendOnly";
            if (st.loai === "FE" || st.loai === "wwwroot") return "FrontendOnly";
            if (!st.tep) return null;
            var m = /-(full|fullstack|backend|frontend)\.zip$/i.exec(st.tep.name);
            if (!m) return null;
            var k = m[1].toLowerCase();
            return k.indexOf("full") === 0 ? "FullStack" : k === "backend" ? "BackendOnly" : "FrontendOnly";
        }
        function veBadge() {
            var f = st.tep, n = st.teps.length, pv = doanPV(), tong = 0;
            st.teps.forEach(function (x) { tong += x.f.size || 0; });
            var duoi = st.loai === "wwwroot" ? " · vào FE/wwwroot" : st.loai === "FE" ? " · vào thư mục FE (mục wwwroot bị bỏ qua)" : st.loai === "BE" ? " · vào thư mục BE" : "";
            $tl.find("[data-k=ten]").text(f ? f.name : n ? n + " tệp lẻ" + (n <= 3 ? ": " + st.teps.map(function (x) { return x.p; }).join(", ") : "") : TEN_THA);
            $tl.find("[data-k=phu]").text(f ? KB(f.size) + duoi : n ? KB(tong) + duoi + (st.loai ? "" : " · chưa chọn loại: tự nhận (có BE.dll → BE, FE.dll → FE, còn lại → wwwroot)") : PHU_THA);
            $tl.find("[data-k=badge]").html(pv ? badgePV(pv) + (st.loai ? "" : " <small>(theo tên tệp — xác nhận sau khi kiểm manifest)</small>") : "");
            $tl.find("[data-k=o-con]").prop("hidden", !n);
            $tl.find("[data-act=tai],[data-act=bo]").prop("disabled", !(f || n) || st.dangTai);
        }
        function boGoc(p) { p = String(p || "").replace(/\\/g, "/"); var i = p.indexOf("/"); return i > 0 ? p.slice(i + 1) : p; }
        function docTha(dt) {
            // thả thư mục: đọc cây bằng webkitGetAsEntry (giữ đường dẫn tương đối, bỏ tên thư mục ngoài cùng khi thả đúng một thư mục)
            var items = dt && dt.items ? [].slice.call(dt.items) : [];
            var entries = items.map(function (it) { return it.webkitGetAsEntry ? it.webkitGetAsEntry() : null; }).filter(Boolean);
            if (!entries.length) return $.Deferred().resolve([].map.call(dt && dt.files || [], function (f) { return { f: f, p: f.name }; })).promise();
            var kq = [], d = $.Deferred(), cho = 0;
            function xong() { if (--cho === 0) d.resolve(kq); }
            function di(en, duong, laGoc) {
                cho++;
                if (en.isFile) en.file(function (f) { kq.push({ f: f, p: duong ? duong + "/" + f.name : f.name }); xong(); }, xong);
                else {
                    var r = en.createReader(), con = laGoc ? "" : (duong ? duong + "/" : "") + en.name;
                    (function doc() { r.readEntries(function (ds) { if (!ds.length) { xong(); return; } ds.forEach(function (x) { di(x, con, false); }); doc(); }, xong); })();
                }
            }
            var motThuMuc = entries.length === 1 && entries[0].isDirectory;
            entries.forEach(function (en) { di(en, "", motThuMuc); });
            return d.promise();
        }
        function chonDs(ds) {
            ds = (ds || []).filter(function (x) { return x && x.f; });
            if (!ds.length) return;
            $tl.find("[data-k=kq]").empty();
            if (ds.length === 1 && /\.zip$/i.test(ds[0].f.name)) { st.tep = ds[0].f; st.teps = []; }
            else { st.tep = null; st.teps = ds; }
            veBadge();
        }
        function taiLen() {
            if (!(st.tep || st.teps.length) || st.dangTai) return;
            var fd = new FormData();
            fd.append("loai", st.loai || "");
            fd.append("phienBan", ($tl.find("[data-k=pb]").val() || "").trim());
            fd.append("ghiChu", ($tl.find("[data-k=ghichu]").val() || "").trim());
            fd.append("tuCai", $tl.find("[data-k=tucai]").is(":checked") ? "true" : "false");
            if (st.tep) fd.append("file", st.tep, st.tep.name);
            else {
                fd.append("thuMucCon", ($tl.find("[data-k=con]").val() || "").trim());
                st.teps.forEach(function (x) { fd.append("p", x.p); fd.append("tep", x.f, x.f.name); });
            }
            st.dangTai = true; veBadge();
            var $th = $tl.find(".cnht-thanh").prop("hidden", false), $i = $th.find("i").css("width", "0");
            $tl.find("[data-k=kq]").html("<div class='cnht-bao canh'><i class='fas fa-spinner fa-spin'></i> <span>Đang tải lên…</span></div>");
            $.ajax({
                url: API + "upload", type: "POST", data: fd, processData: false, contentType: false, dataType: "json", global: false, timeout: 0,
                xhr: function () { var x = $.ajaxSettings.xhr(); if (x.upload) x.upload.addEventListener("progress", function (e) { if (e.lengthComputable) { var p = Math.round(e.loaded * 100 / e.total); $i.css("width", p + "%"); if (p >= 100) $tl.find("[data-k=kq] span").text("Đã tải xong — máy chủ đang giải nén & kiểm SHA-256…"); } }); return x; }
            }).done(function (r) {
                if (!r || !r.IsSuccess) { $tl.find("[data-k=kq]").html("<div class='cnht-bao loi'><b>Gói bị từ chối.</b> <span>" + E(r && r.Message || "Không rõ lỗi") + "</span></div>"); return; }
                var d = r.Data || {}, m = d.Manifest || {}, b = d.Ban || {};
                var h = "<div class='cnht-bao ok'><b>Gói hợp lệ</b> — <span>" + E(m.Version) + " " + badgePV(m.PhamVi) + (m.LoaiGoi ? " · gói " + E(m.LoaiGoi) : "") + " · " + E(m.SoTep || 0) + " tệp · SHA-256 <code>" + E(String(m.Sha256 || "").slice(0, 16)) + "…</code>" + (m.SqlScripts && m.SqlScripts.length ? " · " + m.SqlScripts.length + " script SQL" : "") + "</span></div>";
                if (d.CaiDat) h += "<div class='cnht-bao canh'><span>Đang tự cài — theo dõi ở khung tiến trình.</span></div>";
                if (d.LoiTuCai) h += "<div class='cnht-bao loi'><b>Chưa tự cài được:</b> <span>" + E(d.LoiTuCai) + "</span></div>";
                if (!d.CaiDat && !d.LoiTuCai && Q.capNhat) h += "<div class='cnht-nut'><button type='button' class='btn cnht-b xanh' data-cai='" + E(b.Id) + "'><i class='fas fa-rocket'></i>Cài đặt ngay</button></div>";
                $tl.find("[data-k=kq]").html(h);
                st.tep = null; st.teps = []; $tl.find("[data-k=pb],[data-k=ghichu],[data-k=con]").val("");
                taiLichSu(); taiTT();
            }).fail(function (x) {
                $tl.find("[data-k=kq]").html("<div class='cnht-bao loi'><b>Tải lên lỗi.</b> <span>" + E(x && x.status === 403 ? x.responseText : x && x.status === 413 ? "Gói vượt dung lượng cho phép." : "Không kết nối được máy chủ (HTTP " + (x && x.status) + ").") + "</span></div>");
            }).always(function () { st.dangTai = false; $th.prop("hidden", true); veBadge(); });
        }
        $tl.on("click", "[data-cai]", function () { hoiCai(+$(this).data("cai"), ""); });

        // ───── tổng quan ─────
        function o1(nhan, gt, phu, cls) { return "<div><small>" + E(nhan) + "</small><b" + (cls ? " class='" + cls + "'" : "") + ">" + (gt === "" || gt == null ? "—" : gt) + "</b>" + (phu ? "<em>" + phu + "</em>" : "") + "</div>"; }
        function chipHealth(x) {
            if (!x) return "<span class='cnht-chip xam'>chưa chạy</span>";
            var ok = x.ConSong && x.Health && x.Health.trangThai === "ok";
            return "<span class='cnht-chip " + (ok ? "ok" : "loi") + "'>" + (ok ? "khoẻ" : (x.ConSong ? "lỗi /health" : "đã dừng")) + "</span>";
        }
        function tt1(x) { return x ? E(x.PhienBan) + " " + chipHealth(x) : "—"; }
        function veTongQuan(d) {
            var cong = d.CheDo === "CongDieuPhoi";
            var h = "<div class='cnht-dau'><h3><i class='fas fa-sync-alt'></i>Quản trị Cập nhật &amp; Phục hồi Hệ thống</h3><span class='cnht-chip " + (cong || d.TrongIIS ? "ok" : "canh") + "' title='" + E(d.TenCheDo) + "'>" + (cong ? "Cổng điều phối" : "Cài tại chỗ") + "</span>" +
                "<div class='cnht-nut'><button type='button' class='btn cnht-b' data-act='lam-moi'><i class='fas fa-sync-alt'></i>Làm mới</button>" + (Q.capNhat ? "<button type='button' class='btn cnht-b do' data-act='repair'" + (d.DangBan ? " disabled" : "") + " title='Kiểm SHA-256 tệp bản đang chạy, lấy lại tệp hỏng'><i class='fas fa-tools'></i>Sửa chữa (Repair)</button>" : "") + "</div></div>";
            if (!cong) h += "<p class='cnht-ghi'>" + E(d.TenCheDo) + "." + (d.TrongIIS ? "" : " <b>BE không chạy trong IIS</b> — gói có tệp BE (dll) cần khởi động lại BE thủ công; gói chỉ FE / wwwroot vẫn cài được.") + " Phần FE do tác tử FE tự làm; chưa kết nối tác tử thì giữ trang này mở trong lúc cài.</p>";
            if (d.Sql && !d.Sql.Dat) h += "<div class='cnht-bao loi'><b>SQL:</b> <span>" + E(d.Sql.Loi) + "</span></div>";
            var bt = d.BanHienTai;
            h += "<div class='cnht-o'>" +
                o1("Bản đang chạy", E(d.PhienBanBan || (bt && bt.Version) || ""), bt && bt.ReleaseNotes ? E(bt.ReleaseNotes).slice(0, 120) : "", "so") +
                o1("Phạm vi gần nhất", badgePV(d.PhamViGanNhat), d.CapNhatLuc ? "lúc " + E(NG(d.CapNhatLuc)) + (bt && bt.DeployedBy ? " · " + E(bt.DeployedBy) : "") : "") +
                o1("Backend (BE)", tt1(d.BE), d.BE ? "pid " + E(d.BE.Pid) + " · 127.0.0.1:" + E(d.BE.Cong) + " · từ " + E(NG(d.BE.BatDau)) : (cong ? "" : E(d.ThuMucUngDung || "do IIS chạy trực tiếp"))) +
                o1("Frontend (FE)", tt1(d.FE), d.FE ? "pid " + E(d.FE.Pid) + " · 127.0.0.1:" + E(d.FE.Cong) + " · từ " + E(NG(d.FE.BatDau)) : (cong ? "" : "do IIS chạy trực tiếp — FE tự chép tệp khi cài")) +
                o1("SQL Server", "<span class='cnht-chip " + (d.Sql && d.Sql.Dat ? "ok" : "loi") + "'>" + (d.Sql && d.Sql.Dat ? "kết nối đạt" : "lỗi") + "</span>", E(d.Sql && d.Sql.Csdl || "")) +
                o1("Giữ bản / chờ /health", E((d.CauHinh || {}).GiuSoBan) + " bản · " + E((d.CauHinh || {}).ChoHealthGiay) + " giây", "xả lệnh " + E((d.CauHinh || {}).XaLuongGiay) + " giây · gói tối đa " + E((d.CauHinh || {}).DungLuongGoiToiDaMB) + " MB") +
                "</div>";
            var loiTm = (d.ThuMuc || []).filter(function (x) { return !x.GhiDuoc; });
            h += "<details><summary class='cnht-ghi' style='cursor:pointer'>Thư mục App_Data (" + ((d.ThuMuc || []).length - loiTm.length) + "/" + (d.ThuMuc || []).length + " ghi được" + (loiTm.length ? " — <b style=\"color:var(--danger,#dc3545)\">" + loiTm.length + " lỗi quyền</b>" : "") + ")</summary><div class='cnht-o' style='margin-top:8px'>";
            (d.ThuMuc || []).forEach(function (x) { h += o1(x.Ten, "<span class='cnht-chip " + (x.GhiDuoc ? "ok" : "loi") + "'>" + (x.GhiDuoc ? "ghi được" : "không ghi được") + "</span>", E(x.DuongDan) + (x.ConTrongMB != null ? " · còn " + E((x.ConTrongMB / 1024).toFixed(1)) + " GB" : "") + (x.Loi ? " · " + E(x.Loi) : "")); });
            h += "</div></details>";
            $tq.html(h);
        }
        $tq.on("click", "[data-act=lam-moi]", function () { taiTT(); taiLichSu(); });
        $tq.on("click", "[data-act=repair]", function () {
            xacNhan("Sửa chữa bản đang chạy", "Kiểm SHA-256 từng tệp của bản đang chạy, lấy lại tệp hỏng/thiếu từ gói, tạo lại thư mục dùng chung và chạy lại tiến trình BE/FE không khoẻ (không gián đoạn). Tiếp tục?", "<i class='fas fa-tools'></i>Sửa chữa", "do", function () { lam("repair"); });
        });

        // ───── 12/12/2026: TỰ ĐỘNG TRIỂN KHAI (khoá triển khai + duyệt / hẹn giờ + tác tử FE) ─────
        var TT_LICH = { cho: ["Chờ đến giờ", "canh"], dang: ["Đang cài", "canh"], xong: ["Đã cài", "ok"], loi: ["Lỗi", "loi"], dung: ["Dừng", "loi"], huy: ["Đã huỷ", "xam"], "het-han": ["Quá hạn", "xam"] };
        function taiTK() {
            return $.when(api("trien-khai"), api("history")).then(function (d, ls) { d0CanDuyet = d.CanDuyet; veTK(d, ls); }, function (m) { $tk.html("<div class='cnht-dau'><h3><i class='fas fa-robot'></i>Tự động triển khai</h3></div><div class='cnht-bao canh'><span>" + E(m) + " (BE chưa có bản hỗ trợ tự động triển khai?)</span></div>"); });
        }
        function veTK(d, ls) {
            var lich = d.Lich || [], coLich = {};
            lich.forEach(function (x) { if (x.TrangThai === "cho" || x.TrangThai === "dang") coLich[x.ReleaseId] = 1; });
            var cho = (ls || []).filter(function (b) { return b.Status === "Uploaded" && b.CoGoi && !b.IsCurrent && !coLich[b.Id] && /^khoa:/.test(b.CreatedBy || ""); });
            var fe = d.FE, feOk = d.FEConSong;
            var h = "<div class='cnht-dau'><h3><i class='fas fa-robot'></i>Tự động triển khai</h3>" +
                "<span class='cnht-chip " + (feOk ? "ok" : "canh") + "' title='" + E(fe ? "Nhịp cuối " + NG(fe.Luc, "HH:mm:ss dd/MM") + " · " + (fe.PhienBan || "") + " · pid " + fe.Pid : "Tác tử FE chưa kết nối — gói có FE chỉ cài được khi trang này đang mở") + "'><i class='fas fa-heartbeat'></i>Tác tử FE " + (feOk ? "đang chạy" : (fe ? "mất nhịp" : "chưa kết nối")) + "</span>" +
                (Q.capNhat ? "<div class='cnht-nut'><button type='button' class='btn cnht-b nho' data-act='ket-noi-fe' title='FE tự nhận lệnh cài từ BE, không cần mở trang này'><i class='fas fa-plug'></i>" + (fe ? "Kết nối lại tác tử FE" : "Kết nối tác tử FE") + "</button><button type='button' class='btn cnht-b nho' data-act='tao-khoa'><i class='fas fa-key'></i>Tạo khoá triển khai</button><button type='button' class='btn cnht-b nho' data-act='tai-tk'><i class='fas fa-sync-alt'></i></button></div>" : "") + "</div>" +
                "<p class='cnht-ghi'>Máy build (Claude) tải gói đã ký lên bằng khoá triển khai → gói nằm ở «Chờ duyệt» → bạn bấm <b>Cài ngay</b> hoặc <b>Hẹn giờ</b> → máy chủ tự cài theo thứ tự tải lên (BE trước FE), một gói một lúc; gói trước lỗi thì dừng các gói sau. Kết quả báo qua chuông " + E((d.NguoiNhan || []).join(", ")) + "." + (d.CanDuyet ? "" : " <b style='color:var(--danger,#dc3545)'>Máy chủ này KHÔNG yêu cầu duyệt (CanDuyet=false) — chỉ dùng cho máy thử.</b>") + "</p>";
            // chờ duyệt
            h += "<div><span class='cnht-nhan'>Chờ duyệt (" + cho.length + ")</span>";
            if (!cho.length) h += "<div class='cnht-ghi'>Không có gói nào chờ duyệt.</div>";
            else {
                h += "<div class='cnht-bang' style='min-height:0'><table><thead><tr><th>Phiên bản</th><th>Phạm vi</th><th>Gói</th><th>Tải lên</th><th>Ghi chú</th><th>Thao tác</th></tr></thead><tbody>";
                cho.forEach(function (b) {
                    h += "<tr><td><b>" + E(b.Version) + "</b><small>#" + E(b.Id) + "</small></td><td>" + badgePV(b.UpdateScope) + "</td><td>" + E(KB(b.PackageSize)) + "<small>" + E((b.ChecksumSha256 || "").slice(0, 12)) + "…</small></td><td>" + E(NG(b.CreatedAt)) + "<small>" + E(b.CreatedBy) + "</small></td><td>" + E(b.ReleaseNotes || "") + "</td>" +
                        "<td class='tt'><div class='cnht-nut'>" + (Q.capNhat ? "<button type='button' class='btn cnht-b nho xanh' data-duyet='" + b.Id + "' data-pb='" + E(b.Version) + "'><i class='fas fa-check'></i>Cài ngay</button><button type='button' class='btn cnht-b nho' data-hen='" + b.Id + "' data-pb='" + E(b.Version) + "'><i class='far fa-clock'></i>Hẹn giờ</button>" : "") +
                        "<button type='button' class='btn cnht-b nho' data-log='" + b.Id + "' data-pb='" + E(b.Version) + "'><i class='fas fa-file-alt'></i>Log</button></div></td></tr>";
                });
                h += "</tbody></table></div>";
            }
            h += "</div>";
            // lịch
            var lichGan = lich.slice(0, 8);
            if (lichGan.length) {
                h += "<div><span class='cnht-nhan'>Lịch cài gần đây</span><div class='cnht-bang' style='min-height:0'><table><thead><tr><th>Phiên bản</th><th>Phạm vi</th><th>Giờ cài</th><th>Duyệt</th><th>Trạng thái</th><th>Kết quả</th><th></th></tr></thead><tbody>";
                lichGan.forEach(function (x) {
                    var t = TT_LICH[x.TrangThai] || [x.TrangThai, "xam"];
                    h += "<tr><td><b>" + E(x.PhienBan) + "</b><small>#" + E(x.ReleaseId) + "</small></td><td>" + badgePV(x.PhamVi) + "</td><td>" + E(NG(x.CaiLuc)) + "</td><td>" + E(x.DuyetBoi) + "<small>" + E(NG(x.DuyetLuc)) + "</small></td><td><span class='cnht-chip " + t[1] + "'>" + E(t[0]) + "</span></td><td>" + E(x.KetQua || "") + "</td>" +
                        "<td class='tt'>" + (x.TrangThai === "cho" && Q.capNhat ? "<button type='button' class='btn cnht-b nho do' data-huy-lich='" + x.ReleaseId + "'><i class='fas fa-times'></i>Huỷ</button>" : "") + "</td></tr>";
                });
                h += "</tbody></table></div></div>";
            }
            // khoá
            var ks = d.Khoa || [];
            h += "<details" + (ks.length ? "" : " open") + "><summary class='cnht-ghi' style='cursor:pointer'>Khoá đang có (" + ks.filter(function (k) { return k.ConHieuLuc; }).length + " còn hiệu lực)</summary>";
            if (!ks.length) h += "<div class='cnht-ghi' style='margin-top:6px'>Chưa có khoá. Bấm «Tạo khoá triển khai», dán khoá công khai từ máy build (lệnh <code>python3 trienkhai.py khoa-ky</code>).</div>";
            else {
                h += "<div class='cnht-bang' style='min-height:0;margin-top:6px'><table><thead><tr><th>Tên</th><th>Loại</th><th>Mã đầu</th><th>Tạo</th><th>Hạn</th><th>Dùng lần cuối</th><th>Trạng thái</th><th></th></tr></thead><tbody>";
                ks.forEach(function (k) {
                    h += "<tr><td><b>" + E(k.Ten) + "</b>" + (k.QuyenCai ? "<small>có quyền cài (chỉ khi máy chủ không yêu cầu duyệt)</small>" : "") + "</td><td>" + (k.Loai === "tactu" ? "Tác tử FE" : "Máy build") + "</td><td><code>" + E(k.DauKhoa) + "…</code></td><td>" + E(NG(k.TaoLuc)) + "<small>" + E(k.TaoBoi || "") + "</small></td><td>" + (k.HetHan ? E(NG(k.HetHan, "dd/MM/yyyy")) : "không hạn") + "</td>" +
                        "<td>" + E(NG(k.DungLanCuoi)) + "<small>" + E(k.IpCuoi || "") + (k.SoLanDung ? " · " + k.SoLanDung + " lần" : "") + "</small></td>" +
                        "<td>" + (k.ConHieuLuc ? "<span class='cnht-chip ok'>còn hiệu lực</span>" : "<span class='cnht-chip xam'>" + (k.ThuHoiLuc ? "đã thu hồi" : "hết hạn") + "</span>" + (k.ThuHoiBoi ? "<small>" + E(k.ThuHoiBoi) + "</small>" : "")) + "</td>" +
                        "<td class='tt'>" + (k.ConHieuLuc && Q.capNhat ? "<button type='button' class='btn cnht-b nho do' data-thu-hoi='" + E(k.Id) + "' data-ten='" + E(k.Ten) + "'><i class='fas fa-ban'></i>Thu hồi</button>" : "") + "</td></tr>";
                });
                h += "</tbody></table></div>";
            }
            h += "</details>";
            $tk.html(h);
        }
        function hoiHen(id, pb) {
            var homNay = new Date(), d2 = function (n) { return (n < 10 ? "0" : "") + n; };
            var ngay = homNay.getFullYear() + "-" + d2(homNay.getMonth() + 1) + "-" + d2(homNay.getDate());
            var $f = $("<div><p class='cnht-ghi'>Máy chủ tự cài <b>" + E(pb) + "</b> vào giờ chọn (giờ máy chủ), theo thứ tự tải lên; quá 4 giờ sau giờ hẹn mà chưa cài được thì bỏ, không cài muộn. Chọn giờ ít người dùng (BE / FE khởi động lại vài giây).</p>" +
                "<div class='cnht-nut' style='margin:8px 0'><button type='button' class='btn cnht-b nho' data-g='12:00'>12:00</button><button type='button' class='btn cnht-b nho' data-g='18:30'>18:30</button><button type='button' class='btn cnht-b nho' data-g='21:00'>21:00</button></div>" +
                "<label class='cnht-nhan'>Giờ cài</label><input type='datetime-local' class='form-control' data-no-vi data-k='luc' value='" + ngay + "T18:30'></div>");
            $f.on("click", "[data-g]", function () { var g = $(this).data("g"), t = new Date(ngay + "T" + g); if (t < new Date()) t.setDate(t.getDate() + 1); $f.find("[data-k=luc]").val(t.getFullYear() + "-" + d2(t.getMonth() + 1) + "-" + d2(t.getDate()) + "T" + g); });
            hop("Hẹn giờ cài " + pb, $f, [{ html: "Huỷ" }, { html: "<i class='far fa-clock'></i>Hẹn giờ", cls: "xanh", bam: function () {
                var v = $f.find("[data-k=luc]").val(); if (!v) { bao(false, "Chọn giờ cài."); return false; }
                apiJ(id + "/duyet", { CaiLuc: v }).then(function () { bao(true, "Đã hẹn cài " + pb + " lúc " + v.replace("T", " ")); taiTK(); }, function (m) { bao(false, m); });
            } }], true);
        }
        $r.on("click", "[data-hen]", function () { hoiHen($(this).data("hen"), $(this).data("pb")); });
        $tk.on("click", "[data-log]", function () {
            var id = $(this).data("log"), pb = $(this).data("pb");
            var $pre = $("<pre class='cnht-log' style='max-height:none;min-height:50vh'>Đang tải…</pre>");
            hop("Nhật ký " + pb + " (#" + id + ")", $pre);
            $.ajax({ url: API + id + "/logs", dataType: "text", global: false, cache: false }).done(function (t) { $pre.text(t || "Chưa có nhật ký."); }).fail(function (x) { $pre.text(x && x.responseText || "Không tải được nhật ký."); });
        });
        $tk.on("click", "[data-duyet]", function () {
            var id = $(this).data("duyet"), pb = $(this).data("pb");
            xacNhan("Cài ngay " + pb, "Máy chủ bắt đầu cài <b>" + E(pb) + "</b> trong vòng 15 giây: sao lưu, chép đè đúng các tệp trong gói, có dll mới thì BE / FE khởi động lại vài giây; lỗi thì tự trả lại tệp cũ. Bạn có thể đóng trang này.", "<i class='fas fa-check'></i>Cài ngay", "xanh", function () {
                apiJ(id + "/duyet", { CaiLuc: null }).then(function () { bao(true, "Đã duyệt — máy chủ sẽ cài trong giây lát."); taiTK(); setTimeout(taiTT, 16000); }, function (m) { bao(false, m); });
            });
        });
        $tk.on("click", "[data-huy-lich]", function () { var id = $(this).data("huy-lich"); apiJ(id + "/huy-lich", {}).then(function () { bao(true, "Đã huỷ lịch."); taiTK(); }, function (m) { bao(false, m); }); });
        $tk.on("click", "[data-thu-hoi]", function () {
            var id = $(this).data("thu-hoi"), ten = $(this).data("ten");
            xacNhan("Thu hồi khoá «" + ten + "»", "Khoá bị từ chối ngay. Máy build / tác tử dùng khoá này sẽ không gọi được nữa.", "<i class='fas fa-ban'></i>Thu hồi", "do", function () { apiJ("khoa/" + id + "/thu-hoi", {}).then(function () { bao(true, "Đã thu hồi."); taiTK(); }, function (m) { bao(false, m); }); });
        });
        $tk.on("click", "[data-act=tai-tk]", taiTK);
        $tk.on("click", "[data-act=ket-noi-fe]", function () {
            $.ajax({ url: "/CauHinhHeThong/CapNhatKetNoiTacTu", type: "POST", dataType: "json", global: false }).done(function (r) { bao(!!(r && r.IsSuccess), (r && r.Message) || ""); setTimeout(taiTK, 6000); }).fail(function (x) { bao(false, x && x.responseText || "Không kết nối được."); });
        });
        $tk.on("click", "[data-act=tao-khoa]", function () {
            var $f = $("<div><p class='cnht-ghi'>Khoá cho máy build tải gói lên (chỉ tải lên, không tự cài trên máy chủ yêu cầu duyệt). Gói phải ký bằng khoá riêng ứng với khoá công khai dán dưới đây.</p>" +
                "<label class='cnht-nhan'>Tên khoá</label><input class='form-control' data-k='ten' maxlength='100' value='Claude trên Mac'>" +
                "<label class='cnht-nhan' style='margin-top:8px'>Hiệu lực (ngày, 0 = không hạn)</label><input class='form-control' type='number' min='0' max='3650' data-k='ngay' value='180'>" +
                "<label class='cnht-nhan' style='margin-top:8px'>Khoá công khai ký gói (PEM — <code>python3 trienkhai.py khoa-ky</code>)</label><textarea class='form-control' rows='5' data-k='pem' placeholder='-----BEGIN PUBLIC KEY-----'></textarea>" +
                (d0CanDuyet === false ? "<label class='cnht-tick'><input type='checkbox' data-k='cai'>Cho khoá tự duyệt cài (máy chủ này không yêu cầu duyệt)</label>" : "") + "</div>");
            hop("Tạo khoá triển khai", $f, [{ html: "Huỷ" }, { html: "<i class='fas fa-key'></i>Tạo khoá", cls: "xanh", bam: function () {
                apiJ("khoa/tao", { Ten: $f.find("[data-k=ten]").val(), SoNgay: +$f.find("[data-k=ngay]").val() || null, KhoaCongKhai: $f.find("[data-k=pem]").val(), QuyenCai: $f.find("[data-k=cai]").is(":checked") }).then(function (k) {
                    var $h = $("<div><div class='cnht-bao canh'><b>Khoá chỉ hiện MỘT LẦN.</b> <span>Chép ngay vào máy build rồi đóng hộp này. Mất khoá thì thu hồi và tạo khoá mới.</span></div>" +
                        "<label class='cnht-nhan' style='margin-top:8px'>Khoá</label><input class='form-control' readonly data-k='k'>" +
                        "<p class='cnht-ghi' style='margin-top:8px'>Trên máy Mac, lưu vào Keychain (thay <code>prod</code> bằng tên môi trường):<br><code>security add-generic-password -U -s smartbee-trienkhai -a prod -w</code> rồi dán khoá khi được hỏi.</p>" +
                        "<div class='cnht-nut'><button type='button' class='btn cnht-b nho' data-k='chep'><i class='far fa-copy'></i>Chép khoá</button></div></div>");
                    $h.find("[data-k=k]").val(k.Khoa);
                    $h.on("click", "[data-k=chep]", function () { var i = $h.find("[data-k=k]")[0]; i.select(); try { navigator.clipboard.writeText(i.value); } catch (e) { document.execCommand("copy"); } bao(true, "Đã chép khoá."); });
                    hop("Khoá triển khai «" + k.Ten + "»", $h, [{ html: "Đã lưu khoá — đóng" }], true);
                    taiTK();
                }, function (m) { bao(false, m); });
            } }], true);
        });
        var d0CanDuyet = null;

        // ───── tiến trình ─────
        var ICON = { cho: "far fa-circle", dang: "fas fa-spinner fa-spin", xong: "fas fa-check-circle", loi: "fas fa-times-circle", boqua: "fas fa-minus-circle" };
        var TEN_HD = { deploy: "Cài đặt", rollback: "Rollback", repair: "Sửa chữa", "tu-phuc-hoi": "Tự phục hồi", "khoi-dong": "Khởi động cổng" };
        function veTienTrinh(t) {
            if (!t) { $tt.html("<div class='cnht-dau'><h3><i class='fas fa-tasks'></i>Tiến trình</h3></div><div class='cnht-rong'>Chưa có thao tác nào từ khi máy chủ khởi động.</div>"); st.log = []; st.maTT = null; return; }
            if (t.Ma !== st.maTT) { st.maTT = t.Ma; st.log = []; st.tuDong = 0; }
            st.log = st.log.concat(t.Log || []); st.tuDong = t.TongLog;
            var chip = t.DangChay ? "<span class='cnht-chip canh'><i class='fas fa-spinner fa-spin'></i>Đang chạy</span>" : t.ThanhCong ? "<span class='cnht-chip ok'>Thành công</span>" : "<span class='cnht-chip loi'>Thất bại</span>";
            var h = "<div class='cnht-dau'><h3><i class='fas fa-tasks'></i>" + E(TEN_HD[t.HanhDong] || t.HanhDong) + (t.PhienBan ? " · " + E(t.PhienBan) : "") + "</h3>" + badgePV(t.PhamVi) + chip + "</div>";
            if (t.ThongBao && !t.DangChay) h += "<div class='cnht-bao " + (t.ThanhCong ? "ok" : "loi") + "'><span>" + E(t.ThongBao) + "</span></div>";
            if (t.Buoc && t.Buoc.length) {
                h += "<ol class='cnht-buoc'>";
                t.Buoc.forEach(function (b) { h += "<li class='" + E(b.TrangThai) + "'><i class='" + (ICON[b.TrangThai] || ICON.cho) + "'></i><div>" + b.So + ". " + E(b.Ten) + (b.GhiChu ? "<small>" + E(b.GhiChu) + "</small>" : "") + "</div><time>" + (b.BatDau ? E(NG(b.BatDau, "HH:mm:ss")) : "") + "</time></li>"; });
                h += "</ol>";
            }
            h += "<pre class='cnht-log' aria-live='polite'></pre><p class='cnht-ghi'>" + E(t.NguoiLam || "") + " · bắt đầu " + E(NG(t.BatDau, "HH:mm:ss dd/MM/yyyy")) + (t.KetThuc ? " · xong " + E(NG(t.KetThuc, "HH:mm:ss")) : "") + "</p>";
            var $log = $tt.find(".cnht-log"), cuoi = !$log.length || ($log[0].scrollHeight - $log[0].scrollTop - $log[0].clientHeight < 40);
            $tt.html(h);
            $log = $tt.find(".cnht-log").text(st.log.join("\n"));
            if (cuoi) $log[0].scrollTop = $log[0].scrollHeight;
        }

        // ───── trạng thái (realtime: 1 giây khi đang chạy) ─────
        function taiTT() {
            clearTimeout(st.hen);
            return api("status?tu=" + (st.maTT ? st.tuDong : 0)).then(function (d) {
                st.cheDo = d.CheDo; st.matKetNoi = 0;
                veTongQuan(d);
                if (d.ChoFE) guiFE(d.ChoFE);
                var t = d.TienTrinh;
                if (t && t.Ma !== st.maTT && st.maTT) { st.tuDong = 0; return api("status?tu=0").then(function (d2) { veTienTrinh(d2.TienTrinh); hen(d2); }); }
                veTienTrinh(t);
                hen(d);
            }, function (m) {
                // đang cài tại chỗ: BE / FE tự khởi động lại vài giây → báo chờ, thử lại nhanh
                if (st.dangChay && ++st.matKetNoi <= 90) { $tq.find(".cnht-bao.kdl").remove(); $tq.prepend("<div class='cnht-bao canh kdl'><i class='fas fa-spinner fa-spin'></i> <span>Hệ thống đang khởi động lại để nạp tệp mới… (" + st.matKetNoi + ")</span></div>"); st.hen = setTimeout(taiTT, 2000); return; }
                $tq.html("<div class='cnht-bao loi'>" + E(m) + "</div>"); st.hen = setTimeout(taiTT, 15000);
            });
        }
        function guiFE(yc) {
            if (!Q.capNhat || !yc || !yc.Ma || st.feDaGui[yc.Ma]) return;
            st.feDaGui[yc.Ma] = 1;
            $.ajax({ url: "/CauHinhHeThong/CapNhatFE", type: "POST", contentType: "application/json", dataType: "json", global: false, timeout: 0,
                data: JSON.stringify({ Ma: yc.Ma, Lenh: yc.Lenh, Id: yc.Id, Ids: yc.Ids || [] }) })
                .fail(function (x) { if (x && x.status) { delete st.feDaGui[yc.Ma]; bao(false, "FE: " + (x.responseText || ("HTTP " + x.status))); } });
        }
        function hen(d) {
            var chay = !!(d.TienTrinh && d.TienTrinh.DangChay) || d.DangBan;
            if (st.dangChay && !chay) { taiLichSu(); taiTK(); }
            st.dangChay = chay;
            if (!st.huy) st.hen = setTimeout(taiTT, chay ? 1000 : 8000);
        }

        // ───── lịch sử ─────
        function taiLichSu() {
            return api("history").then(veLichSu, function (m) { $ls.html("<div class='cnht-rong'>" + E(m) + "</div>"); });
        }
        function veLichSu(ds) {
            if (!ds || !ds.length) { $ls.html("<div class='cnht-rong'>Không có dữ liệu</div>"); return; }
            var h = "<table><thead><tr><th>Phiên bản</th><th>Phạm vi</th><th>Trạng thái</th><th>Gói</th><th>Tải lên</th><th>Cài đặt</th><th>Ghi chú / lỗi</th><th>Thao tác</th></tr></thead><tbody>";
            ds.forEach(function (b) {
                var coCai = !b.IsCurrent && b.CoGoi && (b.Status === "Uploaded" || b.Status === "Failed" || b.Status === "RolledBack" || b.Status === "Active");
                var taiCho = st.cheDo && st.cheDo !== "CongDieuPhoi";
                var coRb = taiCho ? b.CoThuMuc && b.Status === "Active" : !b.IsCurrent && b.CoThuMuc && (b.Status === "Active" || b.Status === "RolledBack");
                h += "<tr class='" + (b.IsCurrent ? "hien" : "") + "'><td><b>" + E(b.Version) + "</b><small>#" + E(b.Id) + "</small></td>" +
                    "<td>" + badgePV(b.UpdateScope) + (b.LoaiGoi ? "<small>gói " + E(b.LoaiGoi) + "</small>" : "") + "</td>" +
                    "<td>" + chipTT(b) + "</td>" +
                    "<td>" + E(b.PackageFileName || "—") + "<small>" + E(KB(b.PackageSize)) + (b.ChecksumSha256 ? " · " + E(b.ChecksumSha256.slice(0, 12)) + "…" : "") + (b.PackageFileName && !b.CoGoi ? " · đã dọn" : "") + "</small></td>" +
                    "<td>" + E(NG(b.CreatedAt)) + "<small>" + E(b.CreatedBy || "") + "</small></td>" +
                    "<td>" + E(NG(b.DeployedAt)) + "<small>" + E(b.DeployedBy || "") + (b.RolledBackAt ? " · quay lui " + E(NG(b.RolledBackAt)) : "") + "</small></td>" +
                    "<td>" + E(b.ReleaseNotes || "") + (b.ErrorLog ? "<div class='loi-nho'>" + E(String(b.ErrorLog).split("\n")[0]) + "</div>" : "") + "</td>" +
                    "<td class='tt'><div class='cnht-nut'>" + (Q.capNhat ?
                    "<button type='button' class='btn cnht-b nho xanh' data-cai='" + b.Id + "' data-pb='" + E(b.Version) + "'" + (coCai ? "" : " disabled") + " title='Cài đặt bản này (không gián đoạn)'><i class='fas fa-rocket'></i>Cài đặt</button>" +
                    (b.Status === "Uploaded" && b.CoGoi && !b.IsCurrent ? "<button type='button' class='btn cnht-b nho' data-hen='" + b.Id + "' data-pb='" + E(b.Version) + "' title='Máy chủ tự cài vào giờ chọn (vd 12:00 / 18:30) — cần tác tử FE nếu gói có FE'><i class='far fa-clock'></i>Hẹn giờ</button>" : "") +
                    "<button type='button' class='btn cnht-b nho' data-rb='" + b.Id + "' data-pb='" + E(b.Version) + "'" + (taiCho && b.IsCurrent ? " data-ht='1'" : "") + (coRb ? "" : " disabled") + " title='" + (!b.CoThuMuc ? "Không có sao lưu / thư mục bản" : taiCho ? (b.IsCurrent ? "Hoàn tác lần cài này" : "Quay về bản này (hoàn tác các lần cài sau)") : "Quay về bản này") + "'><i class='fas fa-undo'></i>" + (taiCho && b.IsCurrent ? "Hoàn tác" : "Rollback") + "</button>" +
                    "<button type='button' class='btn cnht-b nho do' data-rp='" + b.Id + "' data-pb='" + E(b.Version) + "' title='Kiểm & sửa tệp bản này'><i class='fas fa-tools'></i>Repair</button>" : "") +
                    "<button type='button' class='btn cnht-b nho' data-log='" + b.Id + "' data-pb='" + E(b.Version) + "'><i class='fas fa-file-alt'></i>Xem log</button>" +
                    "</div></td></tr>";
            });
            $ls.html(h + "</tbody></table>");
        }
        function hoiCai(id, pb) {
            xacNhan("Cài đặt " + (pb || "#" + id), st.cheDo === "CongDieuPhoi"
                ? "Hệ thống sẽ dựng bản mới, kiểm SQL (nếu có BE), chạy bản mới song song ở cổng dự phòng, chỉ chuyển luồng khi /health đạt rồi tắt êm bản cũ. Lỗi ở bất kỳ bước nào → giữ nguyên bản đang chạy."
                : "Cài tại chỗ: chép đè ĐÚNG các tệp có trong gói vào thư mục BE / FE đang chạy (tệp khác giữ nguyên, cấu hình kết nối không bị ghi đè), sao lưu tệp cũ để hoàn tác. Có dll mới thì BE / FE tự khởi động lại vài giây. Lỗi → tự trả lại tệp cũ. Giữ trang này mở đến khi xong.", "<i class='fas fa-rocket'></i>Cài đặt", "xanh", function () { lam(id + "/deploy"); });
        }
        $ls.on("click", "[data-cai]", function () { hoiCai($(this).data("cai"), $(this).data("pb")); });
        $ls.on("click", "[data-rb]", function () { var id = $(this).data("rb"), pb = $(this).data("pb");
            if ($(this).data("ht")) { xacNhan("Hoàn tác lần cài " + pb, "Trả lại các tệp cũ từ sao lưu của lần cài <b>" + E(pb) + "</b>, xoá tệp và thư mục lần cài này thêm vào; có dll thì tự khởi động lại vài giây. Script SQL đã chạy KHÔNG bị đảo ngược. Tiếp tục?", "<i class='fas fa-undo'></i>Hoàn tác", "do", function () { lam(id + "/rollback"); }); return; }
            xacNhan("Rollback về " + pb, (st.cheDo === "CongDieuPhoi" ? "Chạy lại thành phần khác phiên bản của bản <b>" + E(pb) + "</b> rồi chuyển luồng (không gián đoạn)." : "Trả lại tệp cũ từ sao lưu của các lần cài sau bản <b>" + E(pb) + "</b> (hoặc của chính lần cài này nếu là bản đang chạy); có dll thì tự khởi động lại vài giây.") + " Script SQL đã chạy KHÔNG bị đảo ngược. Tiếp tục?", "<i class='fas fa-undo'></i>Rollback", "do", function () { lam(id + "/rollback"); }); });
        $ls.on("click", "[data-rp]", function () { var id = $(this).data("rp"), pb = $(this).data("pb"); xacNhan("Sửa chữa " + pb, "Kiểm gói .zip + SHA-256 từng tệp trong thư mục bản, lấy lại tệp hỏng; nếu là bản đang chạy thì chạy lại tiến trình không khoẻ. Bản lỗi có gói hợp lệ được đưa về «Đã tải lên» để cài lại.", "<i class='fas fa-tools'></i>Sửa chữa", "do", function () { lam(id + "/repair"); }); });
        $ls.on("click", "[data-log]", function () {
            var id = $(this).data("log"), pb = $(this).data("pb");
            var $pre = $("<pre class='cnht-log' style='max-height:none;min-height:50vh'>Đang tải…</pre>");
            hop("Nhật ký " + pb + " (#" + id + ")", $pre);
            $.ajax({ url: API + id + "/logs", dataType: "text", global: false, cache: false }).done(function (t) { $pre.text(t || "Chưa có nhật ký."); }).fail(function (x) { $pre.text(x && x.responseText || "Không tải được nhật ký."); });
        });
        $r.on("click", "[data-act=tai-ls]", taiLichSu);

        function lam(lenh) {
            api(lenh, true).then(function () { bao(true, "Đã bắt đầu — theo dõi ở khung tiến trình."); st.maTT = null; taiTT(); }, function (m) { bao(false, m); });
        }

        veTaiLen(); taiTT(); taiLichSu(); taiTK();
        $(w).on("beforeunload", function () { st.huy = true; clearTimeout(st.hen); });
        return { dung: function () { st.huy = true; clearTimeout(st.hen); } };
    }

    w.SBCapNhatHT = { mount: mount };
})(window, jQuery);
