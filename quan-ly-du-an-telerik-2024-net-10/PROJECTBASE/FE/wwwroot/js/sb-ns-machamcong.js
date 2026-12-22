/* [11/12/2026] RÀ SOÁT MÃ NHÂN SỰ ↔ MÃ CHẤM CÔNG — tab «Mã NS ↔ chấm công» trang Thông tin nhân sự.
   Quy cách mã (chủ dự án 11/12): NS01_ trưởng phòng/BGĐ · NS01_NS_ cố định có lương, BHXH · NS02_CTV_ CTV thường xuyên ·
   NS04_ CTV không thường xuyên (thời vụ); đuôi = tên + chữ đầu họ + chữ đầu tên lót, không dấu (Trịnh Cao Sơn → sontc), trùng thêm số.
   Máy chấm công cố định mã → khi đổi mã, máy chủ (dbo.sp_HR_NhanSu_MaChamCong 'ap') tự giữ MaNV cũ + mã cũ ở CC_MAY_MA cho đúng
   tài khoản, đổi MaNhanSu + TAIKHOAN.MaNV cùng lúc (KHÔNG đổi tên đăng nhập), ghi HR_NHANSU_MACU để tra mã cũ + phục hồi theo lần.
   Mã máy có lượt nhưng chưa gắn người: gán bằng lệnh sẵn có ctytd-may-gan (quyền «Quản lý chấm công»).
   11/12 chiều: tên trên máy (ZKBIOTIME) + gợi ý người chọn sẵn, ＋ Mã máy / ✕ bỏ gán ngay trên dòng (ns-macc-may-bo), tìm theo tên trên máy.
   11/12 tối: «Ràng buộc mã» (ns-macc-rb → sp_HR_NhanSu_MaRangBuoc): kiểm vi phạm + việc đồng bộ chờ, bấm tên → lịch sử mã / nhóm / đuôi / mã máy
   theo thời gian + đổi đuôi (thêm số khi trùng), đổi nhóm (quản trị), mã máy theo khoảng / đóng mã cũ / huỷ gán nhầm.
   Cầu nối /ThongTinNhanSu/G3Api/ns-macc-{ds|ls|ap|phuchoi|may-bo|rb}. Dùng: SBNsMaChamCong.mount($khung, { sua: bool }). */
(function ($, w) {
    "use strict";
    var QUY_CACH = {
        lanhDao: /trưởng phòng|giám đốc/i,                    // chức vụ → NS01_
        theoLoai: { 1: "NS01_NS_", 2: "NS01_NS_", 3: "NS02_CTV_", 8: "NS02_CTV_", 7: "NS04_", 9: "NS04_", 4: "NS02_CTV_", 5: "NS02_CTV_", 6: "NS02_CTV_" },
        chuaChot: { 4: 1, 5: 1, 6: 1 },                        // tập sự / thực tập / không lương: nhóm chưa chốt → đánh dấu để xem lại
        dung: /^(NS01_NS_|NS02_CTV_|NS01_|NS04_)([a-z0-9]+)$/
    };
    var TEN_LOAI = { 1: "Chính thức", 2: "Thử việc", 3: "CTV", 4: "Tập sự", 5: "Thực tập", 6: "Không lương", 7: "Theo ngày", 8: "Khoán tháng", 9: "Thời vụ" };
    var NHOM = [["NS01_", "Trưởng phòng / BGĐ"], ["NS01_NS_", "Cố định (lương, BHXH)"], ["NS02_CTV_", "CTV thường xuyên"], ["NS04_", "Thời vụ"]];

    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loi) { if (loi) { if (w.showErrorNotify) w.showErrorNotify(m); else alert(m); } else if (w.showSuccessNotify) w.showSuccessNotify(m); }
    function boDau(s) { s = String(s || ""); if (w.sbBoDau) return w.sbBoDau(s).toLowerCase(); return s.normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    function goi(lenh, ts) {
        return $.ajax({ url: "/ThongTinNhanSu/G3Api/ns-macc-" + lenh, type: "POST", contentType: "application/json", dataType: "json", global: false, data: JSON.stringify({ ThamSoJson: JSON.stringify(ts || {}) }) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được."); }, function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function ganMay(ma, tk) {
        return $.ajax({ url: "/ChamCongNhanVien/ChamNhanhApi/ctytd-may-gan", type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify({ MaMay: ma, TkId: tk }) })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không gán được."); }, function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function boMay(ma) { return goi("may-bo", { MaMay: ma }); }   // 11/12 chiều: bỏ gán mã máy (quyền «Quản lý chấm công» kiểm ở SP)
    /* 11/12 chiều: gợi ý người cho mã máy theo tên trong phần mềm máy chấm công (ZKBIOTIME) — chỉ gợi ý, người dùng vẫn chọn/bấm Gán */
    function goiY(tenMay, ds) {
        var k = boDau(tenMay).replace(/[^a-z0-9]/g, ""), k2 = k.replace(/cl$/, "");
        if (!k || k.length < 3) return [];
        var kq = [];
        ds.forEach(function (x) {
            if (!x.TkId) return;
            var p = String(x.HoTen || "").trim().split(/\s+/), h = boDau(x.HoTen).replace(/[^a-z0-9]/g, ""), u = boDau(x.UserName).replace(/[^a-z0-9]/g, "");
            var d = 0, cuoi2 = p.length >= 2 ? boDau(p.slice(-2).join("")) : "", cuoi3 = p.length >= 3 ? boDau(p.slice(-3).join("")) : "", ten = boDau(p[p.length - 1] || "");
            if (h === k) d = 4; else if (u === k || cuoi2 === k || cuoi3 === k || cuoi2 === k2 || cuoi3 === k2) d = 3; else if (ten && (ten === k || ten === k2)) d = 1;
            if (d) kq.push({ x: x, d: d + (x.DangLam ? 0.5 : 0) });
        });
        return kq.sort(function (a, b) { return b.d - a.d; }).map(function (z) { return z.x; });
    }
    function gio(t) { return t ? String(t).slice(11, 16) + " " + String(t).slice(8, 10) + "/" + String(t).slice(5, 7) + "/" + String(t).slice(0, 4) : ""; }

    /* đuôi mã: tên + chữ đầu họ + chữ đầu tên lót (giống GenerateMaNhanSu ở máy chủ) */
    function duoi(hoTen) {
        var p = boDau(hoTen).replace(/[^a-z0-9\s]/g, " ").split(/\s+/).filter(Boolean);
        if (!p.length) return "user";
        return p[p.length - 1] + p.slice(0, -1).map(function (x) { return x.charAt(0); }).join("");
    }
    function tienTo(x) {
        if (QUY_CACH.lanhDao.test(x.ChucVu || "")) return "NS01_";
        return QUY_CACH.theoLoai[x.Loai] || "";
    }
    /* đề xuất cho cả danh sách: giữ đuôi của mã đã đúng quy cách; đuôi duy nhất toàn hệ thống; người tạo trước giữ số gốc */
    function deXuat(ds, maGiu) {
        var dung = {}, giu = {};
        (maGiu || []).forEach(function (m) { if (m && m.Ma) giu[String(m.Ma).toLowerCase()] = 1; });
        ds.forEach(function (x) { var m = QUY_CACH.dung.exec(x.Ma || ""); if (m) dung[m[2]] = x.Id; });
        ds.forEach(function (x) {
            // 11/12 (demo PROD): đã có nhóm cố định (HR_NHANSU_DINHDANH) → máy chủ trả MaQC cùng công thức ràng buộc; không đoán lại theo loại NV
            if (x.MaQC) {
                var mq = QUY_CACH.dung.exec(x.MaQC);
                x.Nhom = mq ? mq[1] : tienTo(x); x.ChuaChot = false; x.Duoi = mq ? mq[2] : ""; x.DeXuat = x.MaQC;
                return;
            }
            var tt = tienTo(x), m = QUY_CACH.dung.exec(x.Ma || ""), d;
            x.Nhom = tt; x.ChuaChot = !tt || (tt !== "NS01_" && !!QUY_CACH.chuaChot[x.Loai]);
            if (m) d = m[2];
            else {
                var g = duoi(x.HoTen), i = 1; d = g;
                while ((dung[d] && dung[d] !== x.Id) || NHOM.some(function (n) { return giu[(n[0] + d).toLowerCase()]; })) { i++; d = g + i; }
                dung[d] = x.Id;
            }
            x.Duoi = d; x.DeXuat = tt ? tt + d : "";
        });
    }
    function trangThai(x) {
        var r = [];
        if (!x.DeXuat) r.push(["xau", "Chưa xếp nhóm"]);
        else if (x.Ma !== x.DeXuat || (x.TkId && x.MaNV !== x.DeXuat)) r.push(["canh", "Cần đổi mã"]);
        else r.push(["tot", "Đúng quy cách"]);
        if (x.ChuaChot && x.DeXuat) r.push(["canh", "Nhóm chưa chốt (" + (TEN_LOAI[x.Loai] || "loại trống") + ")"]);
        if (x.TkId && x.DangLam && !x.KhongDungMay && !x.MaNV && !x.MaMay && !/^\d+$/.test(x.Ma || "")) r.push(["xau", "Chưa có mã máy"]);
        return r;
    }
    /* các mã máy chấm công sẽ nhận ra người này (thứ tự như sp_CC_May_GhiLuot) */
    function maMayNhan(x) {
        if (!x.TkId) return [];
        var a = [];
        String(x.MaMay || "").split(/,\s*/).forEach(function (m) { if (m) a.push([m, "gán tay"]); });
        if (x.MaNV) a.push([x.MaNV, "mã NV"]);
        if (x.Ma && x.Ma !== x.MaNV && x.Ma !== "-") a.push([x.Ma, "mã NS"]);
        return a;
    }

    var CSS = ".nmc-than .nmc-tl tr.is-huy{display:none}.nmc-than.nmc-hienhuy .nmc-tl tr.is-huy{display:table-row}" +
        ".nmc-hienhuy-nut{display:inline-flex;align-items:center;gap:6px;font-size:12px;color:var(--text-muted,#64748b);margin:0 0 6px;cursor:pointer}" +
        ".nmc-nhan{display:flex;flex-direction:column;gap:4px;margin:0;font-size:12px;color:var(--text-muted,#64748b);min-width:0}.nmc-nhan>span:first-child{font-weight:600}.nmc-nhan textarea.form-control{width:100%;height:auto;min-height:84px}" +
        ".nmc{display:flex;flex-direction:column;gap:12px;padding:12px 12px 26px}" +
        ".nmc-qc{border:1px solid var(--border-color,#e3e7ee);border-radius:10px;padding:10px 12px;font-size:13px;line-height:1.55;background:var(--bg-color-white,#fff)}" +
        ".nmc-qc b{color:var(--primary-color,#3166b3)}.nmc-qc code{font-size:12.5px;color:var(--text-color,#334155);background:var(--primary-color-soft-2,#eef2ff);padding:1px 6px;border-radius:6px}" +
        ".nmc-the{display:flex;gap:8px;overflow-x:auto;padding-bottom:2px}" +
        ".nmc-the button{flex:0 0 auto;display:flex;flex-direction:column;align-items:flex-start;gap:2px;min-width:max-content;min-height:56px;padding:8px 14px;border:1px solid var(--border-color,#e3e7ee);border-radius:10px;background:var(--bg-color-white,#fff);color:var(--text-color,#334155);font-size:12px;cursor:pointer}" +
        ".nmc-the button b{font-size:18px;line-height:1.1}.nmc-the button.is-on{border-color:var(--primary-color,#3166b3);box-shadow:inset 0 -2px 0 var(--primary-color,#3166b3)}" +
        ".nmc-the .is-canh b{color:var(--color-warning-text,#b45309)}.nmc-the .is-xau b{color:var(--color-danger-text,#b42318)}.nmc-the .is-tot b{color:var(--color-success,#1e7e34)}" +
        ".nmc-loc{display:flex;flex-wrap:wrap;gap:8px;align-items:center}.nmc-loc .form-control{height:41px;min-height:41px;font-size:13px;border-radius:8px}.nmc-loc .nmc-tim{flex:1 1 220px;min-width:180px}.nmc-loc select{flex:0 1 220px}" +
        ".nmc-nut{display:inline-flex;align-items:center;justify-content:center;gap:6px;min-height:41px;min-width:max-content;padding:0 14px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;background:var(--bg-color-white,#fff);color:var(--primary-color,#3166b3);font-size:13px;white-space:nowrap;cursor:pointer}" +
        ".nmc-nut:hover{border-color:var(--primary-color,#3166b3)}.nmc-nut:disabled{opacity:.5;cursor:default}.nmc-nut--nho{min-height:34px;padding:0 10px;font-size:12.5px}" +
        ".nmc-chk{display:inline-flex;align-items:center;gap:6px;font-size:13px;margin:0;cursor:pointer;white-space:nowrap}" +
        ".nmc-bang{border:1px solid var(--border-color,#e3e7ee);border-radius:10px;overflow:auto;min-height:443px;max-height:calc(100vh - 300px);background:var(--bg-color-white,#fff)}" +
        ".nmc-bang table{width:100%;border-collapse:separate;border-spacing:0;font-size:13px;min-width:1100px}" +
        ".nmc-bang th{position:sticky;top:0;z-index:1;background:var(--bg-color-light,#f6f8fb);text-align:left;font-weight:600;padding:9px 10px;border-bottom:1px solid var(--border-color,#e3e7ee);white-space:nowrap}" +
        ".nmc-bang td{padding:8px 10px;border-bottom:1px solid var(--border-color,#eef1f5);vertical-align:top}.nmc-bang tr:hover td{background:var(--primary-color-soft,#f5f8ff)}" +
        ".nmc-bang small{display:block;color:var(--text-muted,#6b7785);font-size:12px}.nmc-ma{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:12.5px}" +
        ".nmc-o{width:190px;height:34px;min-height:34px;font-family:ui-monospace,Menlo,Consolas,monospace;font-size:12.5px;border:1px solid var(--border-color,#dfe3ea);border-radius:8px;padding:0 8px}" +
        ".nmc-o.is-sai{border-color:var(--danger-color,#b42318)}" +
        ".nmc-tag{display:inline-block;margin:0 4px 3px 0;padding:1px 8px;border-radius:999px;font-size:11.5px;white-space:nowrap;background:var(--primary-color-soft-2,#eef2ff);color:var(--primary-color,#3166b3)}" +
        ".nmc-tag.is-canh{background:color-mix(in srgb,var(--color-warning,#f59e0b) 16%,transparent);color:var(--color-warning-text,#92400e)}.nmc-tag.is-xau{background:color-mix(in srgb,var(--color-danger,#ef4444) 14%,transparent);color:var(--color-danger-text,#b42318)}.nmc-tag.is-tot{background:color-mix(in srgb,var(--color-success,#22c55e) 14%,transparent);color:var(--color-success,#1e7e34)}" +
        ".nmc-may{display:inline-flex;align-items:center;gap:4px;margin:0 6px 3px 0;padding:1px 8px;border:1px solid var(--border-color,#dfe3ea);border-radius:6px;font-size:12px}.nmc-may i{font-style:normal;color:var(--text-muted,#6b7785);font-size:11px}" +
        ".nmc-maybo{border:0;background:none;color:var(--text-muted,#6b7785);font-size:12px;min-width:24px;min-height:24px;padding:0;border-radius:6px;cursor:pointer}.nmc-maybo:hover{color:var(--color-danger-text,#b42318);background:color-mix(in srgb,var(--color-danger,#ef4444) 12%,transparent)}" +
        ".nmc-maythem{display:inline-flex;align-items:center;gap:4px;min-height:28px;padding:0 8px;border:1px dashed var(--border-color,#cfd6e0);border-radius:6px;background:none;color:var(--primary-color,#3166b3);font-size:12px;cursor:pointer;white-space:nowrap}.nmc-maythem:hover{border-color:var(--primary-color,#3166b3)}" +
        "@media(max-width:767.98px){.nmc-maybo,.nmc-maythem{min-height:40px;min-width:40px}}" +
        ".nmc-ten{border:0;background:none;padding:0;font-weight:600;color:inherit;text-align:left;cursor:pointer;min-height:24px}.nmc-ten:hover{color:var(--primary-color,#3166b3);text-decoration:underline}" +
        ".nmc-tl{width:100%;border-collapse:collapse;font-size:12.5px;margin:4px 0 10px}.nmc-tl th,.nmc-tl td{padding:5px 8px;border-bottom:1px solid var(--border-color,#eef1f5);text-align:left;vertical-align:top}.nmc-tl tr.is-huy td{color:var(--text-muted,#6b7785);text-decoration:line-through}" +
        ".nmc-h4{font-weight:600;margin:10px 0 4px}.nmc-form{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin:6px 0}.nmc-form .form-control{height:41px;font-size:13px;border-radius:8px}.nmc-form .nmc-ca{grid-column:1/-1}" +
        "@media(max-width:767.98px){.nmc-form{grid-template-columns:1fr}.nmc-ten{min-height:40px}}" +
        ".nmc-rong{display:flex;align-items:center;justify-content:center;min-height:413px;color:var(--text-muted,#6b7785)}" +
        ".nmc-phu{position:fixed;inset:0;z-index:10050;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
        ".nmc-hop{background:var(--bg-color-white,#fff);border-radius:12px;width:min(760px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
        ".nmc-hop header{display:flex;align-items:center;gap:8px;padding:12px 14px;border-bottom:1px solid var(--border-color,#e3e7ee)}.nmc-hop header b{flex:1;font-size:15px}" +
        ".nmc-x{width:41px;height:41px;border:0;background:none;border-radius:8px;font-size:18px;color:var(--text-muted,#6b7785);cursor:pointer}.nmc-x:hover{background:var(--primary-color-soft,#f1f5ff)}" +
        ".nmc-hop .nmc-than{padding:12px 14px;overflow:auto;font-size:13px;line-height:1.55}.nmc-hop footer{display:flex;justify-content:flex-end;gap:8px;padding:10px 14px;border-top:1px solid var(--border-color,#e3e7ee)}" +
        ".nmc-dong{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:8px 0;border-bottom:1px solid var(--border-color,#eef1f5)}.nmc-dong>div{flex:1 1 220px;min-width:0}.nmc-dong>.nmc-nut{flex:0 0 auto}" +
        "@media(max-width:767.98px){.nmc{padding:10px 10px 26px}.nmc-hop{width:100%;height:100%;max-height:none;border-radius:0}.nmc-phu{padding:0}.nmc-bang{max-height:none}}";

    var hopSo = 0;
    function hop(tieuDe, than, nut) {
        var $o = $("<div class='nmc-phu' role='dialog' aria-modal='true'><div class='nmc-hop'><header><b></b><button type='button' class='nmc-x' title='Đóng (Esc)' aria-label='Đóng'>✕</button></header><div class='nmc-than'></div><footer></footer></div></div>");
        $o.find("header b").text(tieuDe); $o.find(".nmc-than").html(than);
        // hộp lồng nhau (hộp lý do trên hộp lịch sử): mỗi hộp một namespace, Esc chỉ đóng hộp trên cùng
        var ns = "keydown.nmc" + (++hopSo), dong = function () { $(document).off(ns); $o.remove(); };
        $o.on("click", function (e) { if (e.target === $o[0] || $(e.target).closest(".nmc-x").length) dong(); });
        $(document).on(ns, function (e) { if (e.key === "Escape" && $(".nmc-phu").last()[0] === $o[0]) { e.stopImmediatePropagation(); dong(); } });
        (nut || [["Đóng", null]]).forEach(function (n) { $("<button type='button' class='nmc-nut'></button>").text(n[0]).on("click", function () { if (!n[1] || n[1]($o, dong) !== false) dong(); }).appendTo($o.find("footer")); });
        $("body").append($o); return $o;
    }

    function mount($k, opt) {
        opt = opt || {};
        if (!document.getElementById("nmcCss")) { var s = document.createElement("style"); s.id = "nmcCss"; s.textContent = CSS; document.head.appendChild(s); }
        var st = { ds: [], loc: "can", tim: "", nhom: "", dangLam: true, chon: {}, sua: {}, d: null };
        $k.html("<div class='nmc'><div class='nmc-rong'>Đang tải…</div></div>");
        var $r = $k.find(".nmc");

        function tai() {
            return goi("ds", {}).then(function (d) {
                st.d = d || {}; st.ds = (d && d.Ds) || []; deXuat(st.ds, d && d.MaGiu); st.chon = {}; st.sua = {};
                ve();
                // 11/12: mở từ chuông «mã máy chưa gắn người» (#machamcong-chuagan) → tự mở hộp gán một lần
                if (!st.moCg && /chuagan/.test(location.hash || "") && (st.d.MayChuaGan || []).length) { st.moCg = 1; chuaGan(); }
            }, function (m) { $r.html("<div class='nmc-rong'>" + E(m) + "</div>"); });
        }
        function maDich(x) { return st.sua[x.Id] != null ? st.sua[x.Id] : x.DeXuat; }
        function canDoi(x) { var m = maDich(x); return !!m && (x.Ma !== m || (x.TkId && x.MaNV !== m)); }
        function dem() {
            var c = { tat: 0, can: 0, dung: 0, chuaChot: 0, chuaMay: 0, coMay: 0 };
            st.ds.forEach(function (x) {
                if (st.dangLam && !x.DangLam) return;
                c.tat++; if (canDoi(x)) c.can++; else if (maDich(x)) c.dung++;
                if (x.ChuaChot) c.chuaChot++;
                if (trangThai(x).some(function (t) { return t[1] === "Chưa có mã máy"; })) c.chuaMay++;
                if (x.Luot35) c.coMay++;
            });
            return c;
        }
        function loc() {
            var t = boDau(st.tim).trim();
            return st.ds.filter(function (x) {
                if (st.dangLam && !x.DangLam) return false;
                if (st.nhom && x.Nhom !== st.nhom) return false;
                if (st.loc === "can" && !canDoi(x)) return false;
                if (st.loc === "dung" && (canDoi(x) || !maDich(x))) return false;
                if (st.loc === "chuaChot" && !x.ChuaChot) return false;
                if (st.loc === "chuaMay" && !trangThai(x).some(function (z) { return z[1] === "Chưa có mã máy"; })) return false;
                if (st.loc === "coMay" && !x.Luot35) return false;
                if (t && boDau([x.HoTen, x.Ma, x.DeXuat, x.UserName, x.MaNV, x.MaMay, x.MaCu, x.PhongBan, tenMayCua(x).join(" ")].join(" ")).indexOf(t) < 0) return false;
                return true;
            });
        }
        function ve() {
            var c = dem(), d = st.d || {}, chuaGan = (d.MayChuaGan || []).length, sua = !!(opt.sua && d.Sua);
            var the = [["tat", "Tất cả", c.tat, ""], ["can", "Cần đổi mã", c.can, "is-canh"], ["dung", "Đúng quy cách", c.dung, "is-tot"], ["chuaChot", "Nhóm chưa chốt", c.chuaChot, "is-canh"],
                ["chuaMay", "Có tài khoản, chưa có mã máy", c.chuaMay, "is-xau"], ["coMay", "Có lượt máy 35 ngày", c.coMay, ""]];
            var h = "<div class='nmc-qc'><b>Quy cách mã:</b> <code>NS01_</code> trưởng phòng, BGĐ · <code>NS01_NS_</code> cố định có lương, BHXH · <code>NS02_CTV_</code> CTV thường xuyên · <code>NS04_</code> thời vụ (CTV không thường xuyên). " +
                "Đuôi = tên + chữ đầu họ + chữ đầu tên lót, không dấu (Trịnh Cao Sơn → <code>sontc</code>), trùng thêm số.<br>" +
                "<b>Máy chấm công:</b> đổi mã thì mã cũ (MaNV + mã nhân sự cũ) được <b>giữ làm mã máy</b> cho đúng người — máy không phải khai lại, lượt chấm không mất. Tên đăng nhập giữ nguyên; mỗi lần đổi đều phục hồi được.</div>";
            h += "<div class='nmc-the' role='tablist'>" + the.map(function (t) { return "<button type='button' class='" + t[3] + (st.loc === t[0] ? " is-on" : "") + "' data-loc='" + t[0] + "'><b>" + t[2] + "</b>" + E(t[1]) + "</button>"; }).join("") +
                (chuaGan ? "<button type='button' class='is-xau' data-act='chuagan'><b>" + chuaGan + "</b>Mã máy chưa gắn người</button>" : "") + "</div>";
            h += "<div class='nmc-loc'><input type='search' class='form-control nmc-tim' placeholder='Tìm tên, mã, tên đăng nhập, mã máy…' value='" + E(st.tim) + "'>" +
                "<select class='form-control nmc-nhom'><option value=''>Mọi nhóm mã</option>" + NHOM.map(function (n) { return "<option value='" + n[0] + "'" + (st.nhom === n[0] ? " selected" : "") + ">" + n[0] + " — " + E(n[1]) + "</option>"; }).join("") + "</select>" +
                "<label class='nmc-chk'><input type='checkbox' class='nmc-danglam'" + (st.dangLam ? " checked" : "") + "> Chỉ người đang làm</label>" +
                (sua ? "<button type='button' class='nmc-nut' data-act='ap'><i class='fas fa-check-double' aria-hidden='true'></i>Áp mã cho đã chọn (<span class='nmc-sochon'>0</span>)</button>" : "") +
                "<button type='button' class='nmc-nut' data-act='ls'><i class='fas fa-history' aria-hidden='true'></i>Lịch sử &amp; phục hồi</button>" +
                "<button type='button' class='nmc-nut' data-act='rb' title='Kiểm nhóm NS cố định, đuôi mã, tiền tố theo chức danh, mã máy theo thời gian'><i class='fas fa-shield-check' aria-hidden='true'></i>Ràng buộc mã</button>" +
                "<button type='button' class='nmc-nut' data-act='csv'><i class='fas fa-file-excel' aria-hidden='true'></i>Xuất bảng đối chiếu</button>" +
                "<button type='button' class='nmc-nut' data-act='tai' title='Tải lại' aria-label='Tải lại'><i class='fas fa-sync-alt' aria-hidden='true'></i></button></div>";
            h += "<div class='nmc-bang'></div>";
            $r.html(h); veBang();
        }
        function veBang() {
            var ds = loc(), sua = !!(opt.sua && st.d && st.d.Sua), qMay = !!(st.d && st.d.QuyenMay), $b = $r.find(".nmc-bang");
            if (!ds.length) { $b.html("<div class='nmc-rong'>Không có dữ liệu</div>"); demChon(); return; }
            var h = "<table><thead><tr>" + (sua ? "<th><input type='checkbox' class='nmc-tatca' aria-label='Chọn tất cả cần đổi'></th>" : "") +
                "<th>Họ tên</th><th>Loại · chức vụ · phòng ban</th><th>Mã hiện tại</th><th>Mã theo quy cách</th><th>Tài khoản</th><th>Mã máy chấm công nhận</th><th>Tình trạng</th></tr></thead><tbody>";
            h += ds.map(function (x) {
                var m = maDich(x), may = maMayNhan(x), can = canDoi(x);
                return "<tr data-id='" + E(x.Id) + "'>" + (sua ? "<td><input type='checkbox' class='nmc-c'" + (st.chon[x.Id] ? " checked" : "") + (can ? "" : " disabled") + " aria-label='Chọn'></td>" : "") +
                    "<td><button type='button' class='nmc-ten' data-lsng='" + E(x.Id) + "' title='Lịch sử mã, nhóm NS, mã máy theo thời gian'>" + E(x.HoTen) + "</button>" + (x.DangLam ? "" : "<small>Đã nghỉ</small>") + "</td>" +
                    "<td>" + E(TEN_LOAI[x.Loai] || "(loại trống)") + "<small>" + E([x.ChucVu, x.PhongBan].filter(Boolean).join(" · ")) + "</small></td>" +
                    "<td><span class='nmc-ma'>" + E(x.Ma || "(trống)") + "</span>" + (x.MaCu ? "<small>Mã cũ: " + E(x.MaCu) + "</small>" : "") + "</td>" +
                    "<td>" + (sua ? "<input class='nmc-o' value='" + E(m) + "' spellcheck='false' aria-label='Mã theo quy cách'>" : "<span class='nmc-ma'>" + E(m || "—") + "</span>") + "</td>" +
                    "<td>" + (x.TkId ? E(x.UserName) + "<small>MaNV: " + E(x.MaNV || "(trống)") + (x.TkHoatDong ? "" : " · khoá") + "</small>" : "<small>Không có tài khoản</small>") + "</td>" +
                    "<td>" + (may.length ? may.map(function (a) { return "<span class='nmc-may'>" + E(a[0]) + " <i>" + E(a[1]) + "</i>" + (qMay && a[1] === "gán tay" ? "<button type='button' class='nmc-maybo' data-bo='" + E(a[0]) + "' title='Bỏ gán mã " + E(a[0]) + "' aria-label='Bỏ gán mã " + E(a[0]) + "'>✕</button>" : "") + "</span>"; }).join("") : (x.TkId ? "<small>—</small>" : "")) +
                    (qMay && x.TkId ? "<button type='button' class='nmc-maythem' data-them='" + E(x.Id) + "' title='Gán thêm mã máy chấm công cho người này'><i class='fas fa-plus' aria-hidden='true'></i>Mã máy</button>" : "") +
                    (tenMayCua(x).length ? "<small>Tên trên máy: " + E(tenMayCua(x).join(" · ")) + "</small>" : "") +
                    (x.KhongDungMay ? "<small>Đánh dấu không dùng máy</small>" : "") + (x.LuotCuoi ? "<small>Lượt cuối " + E(gio(x.LuotCuoi)) + " · " + (x.Luot35 || 0) + " lượt/35 ngày</small>" : "") + "</td>" +
                    "<td>" + trangThai(Object.assign({}, x, { DeXuat: m })).map(function (t) { return "<span class='nmc-tag is-" + t[0] + "'>" + E(t[1]) + "</span>"; }).join("") + "</td></tr>";
            }).join("") + "</tbody></table>";
            $b.html(h); demChon();
        }
        function tenMayCua(x) {
            return ((st.d && st.d.MaMayDs) || []).filter(function (m) { return m.TkId === x.TkId && m.TenMay; }).map(function (m) { return m.MaMay + " = " + m.TenMay; });
        }
        /* ＋ Mã máy trên dòng: chọn mã đang chưa gắn (kèm tên trên máy) hoặc gõ mã */
        function themMay(id) {
            var x = st.ds.filter(function (z) { return z.Id === id; })[0]; if (!x) return;
            var may = (st.d && st.d.MayChuaGan) || [], kx = boDau(x.HoTen).replace(/[^a-z0-9]/g, "");
            var xep = may.slice().sort(function (a, b) { var ga = goiY(a.TenMay, [x]).length, gb = goiY(b.TenMay, [x]).length; return gb - ga || b.SoLuot - a.SoLuot; });
            var than = "<p>Gán mã máy chấm công cho <b>" + E(x.HoTen) + "</b> (" + E(x.UserName) + "). Lượt máy chưa gắn của mã này vào bảng công ngay; mã gán thêm có lịch sử, bỏ gán được.</p>" +
                "<label style='display:block;margin:0 0 4px;font-weight:600'>Mã máy chấm công</label>" +
                "<input class='form-control nmc-mayo' list='nmcMayDl' style='width:100%;height:41px' placeholder='Chọn hoặc gõ mã máy…' spellcheck='false'>" +
                "<datalist id='nmcMayDl'>" + xep.map(function (m) { return "<option value='" + E(m.MaMay) + "'>" + E((m.TenMay || "(không tên)") + " · " + m.SoLuot + " lượt") + "</option>"; }).join("") + "</datalist>" +
                (xep.length && goiY(xep[0].TenMay, [x]).length ? "<p style='margin-top:8px'>Gợi ý theo tên trên máy: <button type='button' class='nmc-nut nmc-nut--nho' data-goiy='" + E(xep[0].MaMay) + "'>" + E(xep[0].MaMay + " — " + xep[0].TenMay + " (" + xep[0].SoLuot + " lượt)") + "</button></p>" : "");
            var $o = hop("Gán mã máy chấm công", than, [["Huỷ", null], ["Gán", function ($o, dong) {
                var ma = $.trim($o.find(".nmc-mayo").val()), $n = $o.find("footer .nmc-nut").last();
                if (!ma) { bao("Nhập mã máy chấm công.", true); return false; }
                $n.prop("disabled", true).text("Đang gán…");
                ganMay(ma, x.TkId).then(function (g) { dong(); bao("Đã gán mã " + ma + " cho " + x.HoTen + (g && g.SoLuot ? " — " + g.SoLuot + " lượt vào bảng công." : ".")); tai(); },
                    function (m) { $n.prop("disabled", false).text("Gán"); bao(m, true); });
                return false;
            }]]);
            $o.on("click", "[data-goiy]", function () { $o.find(".nmc-mayo").val($(this).data("goiy")); });
            setTimeout(function () { $o.find(".nmc-mayo").trigger("focus"); }, 50);
        }
        function boGan(ma) {
            if (!confirm("Bỏ gán mã máy " + ma + "? Lượt đã vào bảng công giữ nguyên; lượt mới của mã này sẽ thành «chưa gắn người» đến khi gán lại.")) return;
            boMay(ma).then(function () { bao("Đã bỏ gán mã " + ma + "."); tai(); }, function (m) { bao(m, true); });
        }
        function demChon() { $r.find(".nmc-sochon").text(Object.keys(st.chon).length); }
        function apDung() {
            var ds = st.ds.filter(function (x) { return st.chon[x.Id] && canDoi(x); });
            if (!ds.length) { bao("Chọn người cần đổi mã (ô đầu dòng).", true); return; }
            var sai = ds.filter(function (x) { return !QUY_CACH.dung.test(maDich(x)); });
            if (sai.length) { bao("Mã «" + maDich(sai[0]) + "» (" + sai[0].HoTen + ") sai quy cách.", true); return; }
            var coTk = ds.filter(function (x) { return x.TkId; }).length;
            var than = "<p>Đổi mã cho <b>" + ds.length + "</b> người (" + coTk + " người có tài khoản):</p><ul style='padding-left:18px;margin:0 0 8px'>" +
                ds.slice(0, 12).map(function (x) { return "<li>" + E(x.HoTen) + ": <span class='nmc-ma'>" + E(x.Ma || "(trống)") + "</span> → <b class='nmc-ma'>" + E(maDich(x)) + "</b></li>"; }).join("") +
                (ds.length > 12 ? "<li>… và " + (ds.length - 12) + " người khác</li>" : "") + "</ul>" +
                "<p style='margin:0'>• Mã cũ (MaNV + mã nhân sự cũ) được giữ làm <b>mã máy chấm công</b> cho đúng tài khoản.<br>• Mã nhân viên tài khoản đổi theo; <b>tên đăng nhập giữ nguyên</b>.<br>• Lương, chấm công lưu theo người nên số liệu không đổi; phục hồi được ở «Lịch sử &amp; phục hồi».</p>" +
                "<label style='display:block;margin-top:10px'>Lý do<input class='form-control nmc-lydo' style='height:41px;margin-top:4px' value='Đổi mã theo quy cách 11/12/2026'></label>";
            hop("Đổi mã nhân sự theo quy cách", than, [["Huỷ", null], ["Đổi mã", function ($o, dong) {
                var $n = $o.find("footer button").last().prop("disabled", true).text("Đang đổi…");
                goi("ap", { Ds: ds.map(function (x) { return { Id: x.Id, MaMoi: maDich(x) }; }), LyDo: $o.find(".nmc-lydo").val() }).then(function (k) {
                    dong(); bao("Đã đổi " + (k && k.SoDoi || 0) + " mã · giữ " + (k && k.SoMaMay || 0) + " mã cũ cho máy chấm công."); tai();
                }, function (m) { $n.prop("disabled", false).text("Đổi mã"); bao(m, true); });
                return false;
            }]]);
        }
        function lichSu() {
            var $o = hop("Lịch sử đổi mã nhân sự", "<div class='nmc-rong' style='min-height:120px'>Đang tải…</div>");
            var veLs = function () {
                goi("ls", {}).then(function (ls) {
                    ls = ls || [];
                    var sua = !!(opt.sua && st.d && st.d.Sua);
                    $o.find(".nmc-than").html(!ls.length ? "<div class='nmc-rong' style='min-height:120px'>Không có dữ liệu</div>" : ls.map(function (l) {
                        return "<div class='nmc-dong'><div><b>" + E(gio(l.Ngay)) + "</b> · " + E(l.Nguoi) + " · " + l.SoNguoi + " người · " + (l.SoMaMay || 0) + " mã máy giữ lại" +
                            "<small style='display:block;color:var(--text-muted,#6b7785)'>" + E(l.LyDo || "") + (l.ViDu ? " — " + E(l.ViDu) : "") + "</small>" +
                            (l.PhucHoiLuc ? "<small style='display:block;color:var(--text-muted,#6b7785)'>Đã phục hồi " + E(gio(l.PhucHoiLuc)) + " · " + E(l.PhucHoiNguoi || "") + "</small>" : "") + "</div>" +
                            (sua && !l.PhucHoiLuc ? "<button type='button' class='nmc-nut nmc-nut--nho' data-lan='" + E(l.LanId) + "'><i class='fas fa-undo' aria-hidden='true'></i>Phục hồi lần này</button>" : "") + "</div>";
                    }).join(""));
                }, function (m) { $o.find(".nmc-than").html("<div class='nmc-rong' style='min-height:120px'>" + E(m) + "</div>"); });
            };
            $o.on("click", "[data-lan]", function () {
                var $b = $(this); if (!confirm("Trả lại mã cũ cho những người trong lần đổi này (người đã bị đổi tiếp sẽ bỏ qua)?")) return;
                $b.prop("disabled", true);
                goi("phuchoi", { LanId: $b.data("lan") }).then(function (k) { bao("Đã phục hồi " + (k && k.SoPhucHoi || 0) + " người" + (k && k.SoBoQua ? ", bỏ qua " + k.SoBoQua + " (đã đổi tiếp / mã cũ đã có người dùng)" : "") + "."); veLs(); tai(); },
                    function (m) { $b.prop("disabled", false); bao(m, true); });
            });
            veLs();
        }
        function chuaGan() {
            var d = st.d || {}, may = d.MayChuaGan || [], coQ = !!d.QuyenMay;
            var nguoi = st.ds.filter(function (x) { return x.TkId; }).sort(function (a, b) { return (b.DangLam - a.DangLam) || String(a.HoTen).localeCompare(String(b.HoTen), "vi"); });
            var opt2 = function (chon) {
                return "<option value=''>— Chọn người —</option>" + nguoi.map(function (x) { return "<option value='" + E(x.TkId) + "'" + (chon === x.TkId ? " selected" : "") + ">" + E(x.HoTen + " · " + x.UserName + (x.DangLam ? "" : " · đã nghỉ")) + "</option>"; }).join("");
            };
            var than = (coQ ? "" : "<p>Cần quyền Sửa / Duyệt «Quản lý chấm công» để gán mã máy.</p>") +
                "<p>Tên lấy từ phần mềm máy chấm công; <b>người gợi ý</b> chọn sẵn theo tên — kiểm lại rồi bấm Gán. Người chưa có tài khoản phải tạo tài khoản trước thì lượt mới vào bảng công.</p>" +
                "<input type='search' class='form-control nmc-cgtim' style='width:100%;height:41px;margin-bottom:6px' placeholder='Tìm mã / tên trên máy…'>" +
                (may.length ? may.map(function (m, i) {
                    var g = goiY(m.TenMay, st.ds);
                    var khongTk = m.TenMay ? st.ds.filter(function (x) { return !x.TkId && goiY(m.TenMay, [Object.assign({}, x, { TkId: "x" })]).length; }) : [];
                    // chỉ chọn sẵn khi khớp đúng MỘT người có tài khoản và không có hồ sơ trùng tên khác — trùng thì để trống, toàn vẹn thắng
                    var chon = g.length === 1 && !khongTk.length ? g[0].TkId : "";
                    var ungVien = g.map(function (x) { return x.HoTen + (x.DangLam ? "" : " (đã nghỉ)"); }).concat(khongTk.map(function (x) { return x.HoTen + " (" + x.Ma + ", chưa có tài khoản)"; }));
                    return "<div class='nmc-dong' data-tim='" + E(boDau(m.MaMay + " " + (m.TenMay || ""))) + "'><div><b class='nmc-ma'>" + E(m.MaMay) + "</b> · " + E(m.TenMay || "(máy không có tên)") +
                        "<small style='display:block;color:var(--text-muted,#6b7785)'>" + m.SoLuot + " lượt · " + E(gio(m.LuotDau)) + " → " + E(gio(m.LuotCuoi)) + "</small>" +
                        (!chon && ungVien.length ? "<small style='display:block;color:var(--color-warning-text,#92400e)'>" + (ungVien.length > 1 ? ungVien.length + " người trùng tên, chọn đúng người: " : "Khớp: ") + E(ungVien.slice(0, 4).join(", ")) + (ungVien.length > 4 ? "…" : "") + "</small>" : "") + "</div>" +
                        (coQ ? "<select class='form-control' style='flex:1 1 200px;min-width:0;width:auto;max-width:100%;height:41px' data-i='" + i + "'>" + opt2(chon) + "</select><button type='button' class='nmc-nut' data-gan='" + i + "'>Gán</button>" : "") + "</div>";
                }).join("") : "<div class='nmc-rong' style='min-height:120px'>Không có dữ liệu</div>");
            var $o = hop("Mã máy chấm công có lượt nhưng chưa gắn người (" + may.length + ")", than);
            $o.on("input", ".nmc-cgtim", function () { var t = boDau(this.value); $o.find(".nmc-dong[data-tim]").each(function () { this.style.display = !t || this.getAttribute("data-tim").indexOf(t) >= 0 ? "" : "none"; }); });
            $o.on("click", "[data-gan]", function () {
                var i = +$(this).data("gan"), tk = $o.find("select[data-i='" + i + "']").val(), $b = $(this);
                if (!tk) { bao("Chọn người cho mã " + may[i].MaMay + ".", true); return; }
                $b.prop("disabled", true).text("Đang gán…");
                ganMay(may[i].MaMay, tk).then(function (g) { bao("Đã gán mã " + may[i].MaMay + (g && g.SoLuot ? " — " + g.SoLuot + " lượt vào bảng công." : ".")); $b.closest(".nmc-dong").remove(); tai(); },
                    function (m) { $b.prop("disabled", false).text("Gán"); bao(m, true); });
            });
        }
        function xuat() {
            var dong = [["Họ tên", "Loại", "Chức vụ", "Phòng ban", "Đang làm", "Mã hiện tại", "Mã theo quy cách", "Tên đăng nhập", "MaNV", "Mã máy nhận", "Mã cũ", "Tình trạng"]];
            loc().forEach(function (x) {
                var m = maDich(x);
                dong.push([x.HoTen, TEN_LOAI[x.Loai] || "", x.ChucVu || "", x.PhongBan || "", x.DangLam ? "Có" : "Không", x.Ma || "", m, x.UserName || "", x.MaNV || "",
                    maMayNhan(x).map(function (a) { return a[0]; }).join(", "), x.MaCu || "", trangThai(Object.assign({}, x, { DeXuat: m })).map(function (t) { return t[1]; }).join("; ")]);
            });
            var csv = "﻿" + dong.map(function (r) { return r.map(function (v) { v = String(v == null ? "" : v); return /[",;\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; }).join(","); }).join("\r\n");
            var a = document.createElement("a"); a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" })); a.download = "DoiChieu_MaNhanSu_MaChamCong.csv"; document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
        }

        /* ---- 11/12 tối: ràng buộc mã (sp_HR_NhanSu_MaRangBuoc qua ns-macc-rb) ---- */
        function rb(lenh, ts) { return goi("rb", $.extend({ Lenh: lenh }, ts || {})); }
        var TEN_LOI = { TRUNG_MA: "Mã trùng", MANV_LECH: "MaNV tài khoản lệch mã hồ sơ", SAI_QUYCACH: "Sai quy cách", CHUA_DINHDANH: "Chưa ghi nhóm / đuôi cố định",
            LECH_NHOM: "Lệch nhóm NS (chờ quản trị xác nhận)", CHO_DOI_MA: "Chờ tự đổi mã theo chức danh", GIU_MA: "Giữ mã sau hoàn tác", DOI_NGOAI_LUONG: "Sửa mã ngoài luồng",
            MA_NGUOI_KHAC: "Mã thuộc người khác", MAY_CHONG: "Mã máy chồng khoảng", MAY_KHONG_KHOP: "Mã máy thiếu khoảng hiệu lực", LUOT_MOCOI: "Lượt máy mồ côi", LUOT_LECH_HIEULUC: "Lượt máy lệch người giữ mã" };
        var TEN_VIEC = { GHINHAN: "Ghi nhận mã sửa trên hồ sơ", CHUCDANH: "Đổi theo chức danh", NHOM: "Chuyển nhóm", LECHNHOM: "Lệch nhóm — chờ quản trị", NGOAILUONG: "Sửa ngoài luồng — cần xử lý", CHOHIEULUC: "Chờ ngày hiệu lực", KETMA: "Mã đích đã thuộc người khác" };
        function rangBuoc() {
            var $o = hop("Ràng buộc mã nhân sự ↔ chấm công", "<div class='nmc-rong' style='min-height:120px'>Đang kiểm…</div>", [["Đóng", null]]);
            var ve2 = function () {
                $.when(rb("kiem"), rb("dongbo", { ThuKhong: 1 })).then(function (k, db) {
                    k = k || {}; var ds = k.Ds || [], cho = ((db || {}).Ds || []);
                    var h = "<div class='nmc-qc'><b>Nguyên tắc:</b> nhóm NS (NS01 / NS02 / NS04) và <b>đuôi mã</b> cố định theo người; chức danh chỉ đổi <code>NS01_</code> ↔ <code>NS01_NS_</code> và mã <b>tự đổi</b> theo ngày hiệu lực chức vụ (mỗi 30 phút). " +
                        "Mã trùng: được <b>thêm / đổi số sau đuôi</b> (sontc → sontc2). Đổi nhóm, đổi chữ của đuôi: chỉ quản trị, có lý do. Mỗi mã chỉ của một người mãi mãi; mã cũ giữ làm mã máy cho tới khi «Đóng mã cũ». Mã máy theo khoảng thời gian, không chồng.</div>";
                    h += "<div class='nmc-h4'>Vi phạm / cần xử lý</div>" + (ds.length ? "<table class='nmc-tl'><thead><tr><th>Loại</th><th>Người · mã</th><th>Chi tiết</th><th></th></tr></thead><tbody>" + ds.map(function (x) {
                        return "<tr><td>" + E(TEN_LOI[x.Loai] || x.Loai) + "</td><td>" + E(x.HoTen || "") + " <span class='nmc-ma'>" + E(x.Ma || "") + "</span></td><td>" + E(x.ChiTiet || "") + "</td><td>" +
                            (x.NhanSuId ? "<button type='button' class='nmc-nut nmc-nut--nho' data-rbls='" + E(x.NhanSuId) + "'>Xem</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<p>Không có vi phạm.</p>");
                    h += "<div class='nmc-h4'>Đồng bộ lần tới sẽ làm</div>" + (cho.length ? "<table class='nmc-tl'><tbody>" + cho.map(function (x) {
                        return "<tr><td>" + E(TEN_VIEC[x.Viec] || x.Viec) + "</td><td>" + E(x.HoTen) + "</td><td><span class='nmc-ma'>" + E(x.MaHS) + (x.MaDung ? " → " + E(x.MaDung) : "") + "</span></td><td>" + E(x.KetQua || x.LyDo || "") + (x.TuNgay ? " · từ " + E(x.TuNgay) : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<p>Không có việc chờ.</p>") +
                        (cho.some(function (x) { return x.Viec === "CHUCDANH" || x.Viec === "NHOM" || x.Viec === "GHINHAN"; }) && st.d && st.d.Sua ? "<button type='button' class='nmc-nut' data-rbchay='1'><i class='fas fa-play' aria-hidden='true'></i>Đồng bộ ngay</button>" : "");
                    $o.find(".nmc-than").html(h);
                }, function (m) { $o.find(".nmc-than").html("<div class='nmc-rong' style='min-height:120px'>" + E(m) + "</div>"); });
            };
            $o.on("click", "[data-rbls]", function () { lsNguoi(String($(this).data("rbls"))); })
              .on("click", "[data-rbchay]", function () {
                  var $b = $(this).prop("disabled", true);
                  rb("dongbo").then(function (r) { var n = ((r || {}).Ds || []).filter(function (x) { return /^Đã đổi/.test(x.KetQua || ""); }).length; bao("Đã đồng bộ " + n + " người."); ve2(); tai(); }, function (m) { $b.prop("disabled", false); bao(m, 1); });
              });
            ve2();
        }
        function lsNguoi(id) {
            var $o = hop("Lịch sử mã nhân sự", "<div class='nmc-rong' style='min-height:120px'>Đang tải…</div>", [["Đóng", null]]);
            var nap = function () {
                rb("ls-nguoi", { NhanSuId: id }).then(function (d) {
                    d = d || {};
                    var h = "<p><b>" + E(d.HoTen) + "</b> · mã <span class='nmc-ma'>" + E(d.Ma || "(trống)") + "</span> · nhóm cố định <b>" + E(d.Nhom || "—") + "</b> · đuôi <span class='nmc-ma'>" + E(d.Duoi || "—") + "</span>" +
                        (d.ChucVu ? " · " + E(d.ChucVu) : "") + (d.MaDung && d.MaDung !== d.Ma ? "<br><span class='nmc-tag is-canh'>Theo chức danh phải là " + E(d.MaDung) + (d.GiuMa ? " — đang giữ mã sau hoàn tác" : "") + "</span>" : "") +
                        (d.NhomHoSo && d.Nhom && d.NhomHoSo !== d.Nhom ? "<br><span class='nmc-tag is-xau'>Loại / chức vụ hiện tại thuộc nhóm " + E(d.NhomHoSo) + "</span>" : "") + "</p>";
                    h += "<div class='nmc-h4'>Mã theo thời gian</div><table class='nmc-tl'><thead><tr><th>Mã</th><th>Từ ngày</th><th>Đến ngày</th><th>Nguồn</th></tr></thead><tbody>" + (d.HieuLuc || []).map(function (x) {
                        return "<tr" + (x.Huy ? " class='is-huy' title='Đã huỷ (hoàn tác / thay trong ngày)'" : "") + "><td class='nmc-ma'>" + E(x.Ma) + "</td><td>" + E(x.TuNgay) + "</td><td>" + E(x.DenNgay || "nay") + "</td><td>" + E(x.Nguon || "") + "</td></tr>";
                    }).join("") + "</tbody></table>";
                    if ((d.DinhDanhLs || []).length) h += "<div class='nmc-h4'>Đổi nhóm / đuôi</div><table class='nmc-tl'><tbody>" + d.DinhDanhLs.map(function (x) {
                        return "<tr" + (x.PhucHoi ? " class='is-huy'" : "") + "><td>" + (x.Truong === "Nhom" ? "Nhóm" : "Đuôi") + "</td><td>" + E(x.GiaTriCu) + " → " + E(x.GiaTriMoi) + "</td><td>" + E(x.LyDo) + "</td><td>" + E(x.Nguoi) + " · " + E(gio(x.Ngay)) + "</td></tr>";
                    }).join("") + "</tbody></table>";
                    if ((d.MaCu || []).length) h += "<p><small>Mã cũ của người này (không cấp cho ai khác): " + E(d.MaCu.map(function (m) { return m.Ma; }).join(", ")) + "</small></p>";
                    h += "<div class='nmc-h4'>Mã máy chấm công theo thời gian</div>" + ((d.May || []).length ? "<table class='nmc-tl'><thead><tr><th>Mã máy</th><th>Từ</th><th>Đến</th><th>Lượt</th><th>Ghi chú</th><th></th></tr></thead><tbody>" + d.May.map(function (x) {
                        var tu = String(x.TuLuc || "").slice(0, 4) === "1900" ? "từ đầu" : gio(x.TuLuc);
                        return "<tr" + (x.Huy ? " class='is-huy'" : "") + "><td class='nmc-ma'>" + E(x.MaMay) + "</td><td>" + E(tu) + "</td><td>" + E(x.DenLuc ? gio(x.DenLuc) : "nay") + "</td><td>" + (x.SoLuot || 0) + "</td><td>" + E([x.Nguon, x.LyDo].filter(Boolean).join(" · ")) + "</td><td>" +
                            (d.QuyenMay && !x.Huy && !x.DenLuc ? "<button type='button' class='nmc-nut nmc-nut--nho' data-mdong='" + E(x.MaMay) + "' title='Máy đã cập nhật mã mới: lượt sau thời điểm này của mã cũ sẽ không vào người này'>Đóng mã</button>" : "") +
                            (d.QuyenMay && !x.Huy && !x.SoLuot ? "<button type='button' class='nmc-nut nmc-nut--nho' data-mhuy='" + x.Id + "' title='Huỷ khoảng gán nhầm (chưa có lượt vào bảng công)'>Huỷ</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<p><small>Chưa có mã máy.</small></p>");
                    // thao tác
                    h += "<div class='nmc-h4'>Thao tác</div><div class='nmc-form'>";
                    if (d.Duoi && st.d && st.d.Sua) h += "<input class='form-control nmc-duoi' value='" + E(d.Duoi) + "' spellcheck='false' aria-label='Đuôi mã' title='Mã trùng: thêm / đổi số sau đuôi; đổi chữ chỉ quản trị'><button type='button' class='nmc-nut' data-duoi='1'>Đổi đuôi (thêm số khi trùng)</button>";
                    if (d.Nhom && d.QuanTri) h += "<select class='form-control nmc-nhomdoi' aria-label='Nhóm NS'>" + ["NS01", "NS02", "NS04"].map(function (n) { return "<option" + (n === (d.NhomHoSo || d.Nhom) ? " selected" : "") + ">" + n + "</option>"; }).join("") + "</select>" +
                        "<button type='button' class='nmc-nut' data-nhom='1'>Đổi nhóm NS (quản trị)</button><label class='nmc-nhan'><span>Hiệu lực từ ngày (trống = hôm nay)</span><input type='date' class='form-control nmc-nhomtu' aria-label='Hiệu lực từ ngày' title='Hiệu lực từ ngày (trống = hôm nay)'></label>";
                    if (d.QuyenMay && d.TkId) h += "<label class='nmc-nhan'><span>Mã máy</span><input class='form-control nmc-mma' placeholder='Mã máy' aria-label='Mã máy'></label><label class='nmc-nhan'><span>Từ lúc</span><input type='datetime-local' class='form-control nmc-mtu' aria-label='Từ lúc'></label>" +
                        "<label class='nmc-nhan'><span>Đến lúc (trống = đến nay)</span><input type='datetime-local' class='form-control nmc-mden' aria-label='Đến lúc (trống = đến nay)'></label><button type='button' class='nmc-nut' data-mgan='1'>Gán mã máy theo khoảng</button>";
                    h += "</div>";
                    // 11/12 (demo PROD): dòng đã huỷ / đã phục hồi ẩn mặc định cho gọn — bật xem khi cần đối chiếu
                    var soHuy = (d.HieuLuc || []).concat(d.May || []).filter(function (x) { return x.Huy; }).length + (d.DinhDanhLs || []).filter(function (x) { return x.PhucHoi; }).length;
                    if (soHuy) h = "<label class='nmc-hienhuy-nut'><input type='checkbox' data-hienhuy> Hiện dòng đã huỷ / đã phục hồi (" + soHuy + ")</label>" + h;
                    $o.find(".nmc-than").html(h).removeClass("nmc-hienhuy");
                    $o.data("d", d);
                }, function (m) { $o.find(".nmc-than").html("<div class='nmc-rong' style='min-height:120px'>" + E(m) + "</div>"); });
            };
            // 11/12 (demo PROD): hộp nhập lý do trong màn thay window.prompt; Esc / ✕ / Huỷ = không làm. Gọi: lyDo(goiY, function (l) { … })
            var lyDo = function (goiY, lam) {
                var $h = hop("Lý do (bắt buộc, lưu lịch sử)", "<label class='nmc-nhan'><span>Lý do</span><textarea class='form-control nmc-lydo' rows='3' maxlength='500'></textarea></label>",
                    [["Huỷ", null], ["Đồng ý", function ($x) {
                        var l = $.trim($x.find(".nmc-lydo").val()); if (!l) { $x.find(".nmc-lydo").addClass("is-invalid").focus(); return false; }
                        setTimeout(function () { lam(l); }, 0);
                    }]]);
                $h.find(".nmc-lydo").val(goiY || "").trigger("focus").on("keydown", function (e) { if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) $h.find(".nmc-nut").last().trigger("click"); });
            };
            var xong = function (m) { bao(m); nap(); tai(); }, hong = function (m) { bao(m, 1); };
            $o.on("change", "[data-hienhuy]", function () { $o.find(".nmc-than").toggleClass("nmc-hienhuy", this.checked); });
            $o.on("click", "[data-duoi]", function () {
                var v = $.trim($o.find(".nmc-duoi").val()).toLowerCase();
                lyDo("Trùng mã — thêm số sau đuôi", function (l) { rb("duoi-doi", { NhanSuId: id, Duoi: v, LyDo: l }).then(function (r) { xong("Đã đổi mã → " + ((r || {}).MaMoi || "")); }, hong); });
            }).on("click", "[data-nhom]", function () {
                var nh = $o.find(".nmc-nhomdoi").val(), tu = $o.find(".nmc-nhomtu").val() || null;
                lyDo("", function (l) { rb("nhom-doi", { NhanSuId: id, Nhom: nh, TuNgay: tu, LyDo: l }).then(function (r) { xong("Đã đổi nhóm, mã → " + ((r || {}).MaMoi || "")); }, hong); });
            }).on("click", "[data-mgan]", function () {
                var d = $o.data("d") || {};
                // ô datetime-local trả «yyyy-MM-ddTHH:mm» (không giây) — SQL style 126 cần giây → thêm «:00» (demo PROD 11/12)
                var gio126 = function (v) { v = $.trim(v || ""); return !v ? null : (v.length === 16 ? v + ":00" : v); };
                var j = { MaMay: $.trim($o.find(".nmc-mma").val()), TaiKhoanId: d.TkId, TuLuc: gio126($o.find(".nmc-mtu").val()), DenLuc: gio126($o.find(".nmc-mden").val()) };
                if (!j.MaMay || !j.TuLuc) { bao("Nhập mã máy và «Từ lúc».", 1); return; }
                lyDo("", function (l) { j.LyDo = l; rb("may-gan-hl", j).then(function (r) { xong("Đã gán mã máy" + (r && r.SoLuotGhi ? " — " + r.SoLuotGhi + " lượt vào bảng công." : ".")); }, hong); });
            }).on("click", "[data-mdong]", function () {
                var mm = String($(this).data("mdong"));
                lyDo("Máy đã cập nhật mã mới", function (l) { rb("may-dong", { MaMay: mm, LyDo: l }).then(function () { xong("Đã đóng mã máy cũ."); }, hong); });
            }).on("click", "[data-mhuy]", function () {
                var hid = $(this).data("mhuy");
                lyDo("Gán nhầm", function (l) { rb("may-huy", { Id: hid, LyDo: l }).then(function () { xong("Đã huỷ khoảng gán."); }, hong); });
            });
            nap();
        }

        $r.on("click", "[data-loc]", function () { st.loc = $(this).data("loc"); ve(); })
            .on("click", "[data-act]", function () {
                var a = $(this).data("act");
                if (a === "ap") apDung(); else if (a === "ls") lichSu(); else if (a === "rb") rangBuoc(); else if (a === "csv") xuat(); else if (a === "tai") tai(); else if (a === "chuagan") chuaGan();
            })
            .on("click", "[data-them]", function () { themMay($(this).data("them")); })
            .on("click", "[data-lsng]", function () { lsNguoi(String($(this).data("lsng"))); })
            .on("click", "[data-bo]", function () { boGan(String($(this).data("bo"))); })
            .on("input", ".nmc-tim", function () { st.tim = this.value; clearTimeout(st.hen); st.hen = setTimeout(veBang, 200); })
            .on("change", ".nmc-nhom", function () { st.nhom = this.value; veBang(); })
            .on("change", ".nmc-danglam", function () { st.dangLam = this.checked; ve(); })
            .on("change", ".nmc-tatca", function () { var on = this.checked; $r.find(".nmc-c:not(:disabled)").each(function () { var id = $(this).closest("tr").data("id"); this.checked = on; if (on) st.chon[id] = 1; else delete st.chon[id]; }); demChon(); })
            .on("change", ".nmc-c", function () { var id = $(this).closest("tr").data("id"); if (this.checked) st.chon[id] = 1; else delete st.chon[id]; demChon(); })
            .on("change", ".nmc-o", function () {
                var $i = $(this), id = $i.closest("tr").data("id"), x = st.ds.filter(function (z) { return z.Id === id; })[0], v = $.trim($i.val());
                if (!x) return;
                st.sua[id] = v === x.DeXuat ? null : v; if (st.sua[id] == null) delete st.sua[id];
                $i.toggleClass("is-sai", !!v && !QUY_CACH.dung.test(v));
                var c = $i.closest("tr").find(".nmc-c"); c.prop("disabled", !canDoi(x)); if (canDoi(x)) { c.prop("checked", true); st.chon[id] = 1; } else { c.prop("checked", false); delete st.chon[id]; }
                demChon();
            });
        tai();
    }
    w.SBNsMaChamCong = { mount: mount, duoi: duoi, deXuat: deXuat, trangThai: trangThai };
})(jQuery, window);
