/* =====================================================================================
   13/12/2026 — sb-nghilam.js · SBNghiLam: NGƯỜI LAO ĐỘNG NGHỈ → KHOÁ CHẤM CÔNG THEO DỰ ÁN, THEO NGÀY
   Chủ dự án: «Khi lao động thời vụ nghỉ thì người quản lý khoá lại trong các chức năng liên quan chấm công, khi cần thì mở lại;
   điểm danh và chấm công sản lượng ẩn người này. Thao tác nhanh nhất» + «bổ sung cho các chức năng liên quan trong nhóm
   Chấm công – Sản lượng, hiển thị thao tác dễ nhìn thấy nhất».
   - Nút «Nghỉ» (biểu tượng người gạch) tự gắn NGAY CẠNH mã QR thẻ riêng của từng người lao động ở mọi màn đang in QR theo dự án
     (Điểm danh, Nhập nhanh sản lượng, Nhân lực dự án, Dự án của tôi, Phân công…) + dòng «Theo tổ» / «Sản lượng theo tổ».
     MỘT CHẠM = nghỉ từ hôm nay → dòng ẩn ngay, thông báo «Hoàn tác · Đổi ngày / lý do». Không cần mở hộp nào.
   - Nút lớn «Người nghỉ (n)» cạnh tiêu đề / thanh chọn dự án các màn nhóm Chấm công – Sản lượng → hộp: chọn nhiều người khoá
     hàng loạt (ngày mặc định hôm nay, lý do tuỳ chọn, gợi ý người lâu không chấm), tab «Đã nghỉ» mở lại một chạm, «Lịch sử» hoàn tác theo lần.
   - Người đã nghỉ nhưng còn hiện (công trước ngày nghỉ, danh sách Nhân lực) → nhãn «Nghỉ từ dd/mm» + nút «Mở lại».
   Dữ liệu: POST /ChamCongNhanVien/NghiLamApi/{ds|ls|khoa|mo|hoantac} → dbo.sp_CL_NGHILAM (quyền chấm công dự án sẵn có, SQL kiểm thật).
   Ẩn ở SQL: fn_CL_CHAMNHANH_NhanLuc / KhoangNgay lọc theo ngày; QR thẻ riêng bị từ chối kèm lý do. Không quyền khoá → không hiện nút.
   ===================================================================================== */
(function (w, d) {
    "use strict";
    if (w.SBNghiLam) return;
    var API = "/ChamCongNhanVien/NghiLamApi/";
    var LYDO = ["Hết việc", "Tự nghỉ", "Chuyển dự án", "Nghỉ ốm / việc riêng"];
    var _ds = {};          // DuAnId (HOA) → promise { Quyen, HomNay, Ds, map }
    function hoa(x) { return String(x || "").toUpperCase(); }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function homNay() { var t = new Date(); return t.getFullYear() + "-" + ("0" + (t.getMonth() + 1)).slice(-2) + "-" + ("0" + t.getDate()).slice(-2); }
    function vn(iso) { return iso ? String(iso).slice(8, 10) + "/" + String(iso).slice(5, 7) + (String(iso).slice(0, 4) !== homNay().slice(0, 4) ? "/" + String(iso).slice(0, 4) : "") : ""; }
    function bo(s) { try { return String(s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); } catch (e) { return String(s || "").toLowerCase(); } }
    function soNgay(iso) { if (!iso) return null; var a = new Date(iso + "T00:00:00"), b = new Date(homNay() + "T00:00:00"); return Math.round((b - a) / 86400000); }

    function api(lenh, obj) {
        return new Promise(function (ok, loi) {
            var x = new XMLHttpRequest();
            x.open("POST", API + lenh, true);
            x.setRequestHeader("Content-Type", "application/json; charset=utf-8");
            x.onload = function () {
                var r = null; try { r = JSON.parse(x.responseText); } catch (e) { }
                if (x.status === 401 || x.status === 403) return loi("Phiên đăng nhập đã hết — đăng nhập lại.");
                if (!r) return loi("Không đọc được phản hồi máy chủ.");
                if (r.IsSuccess === false) return loi(r.Message || "Không thực hiện được.");
                ok(r.Data);
            };
            x.onerror = function () { loi("Mất kết nối — thử lại."); };
            x.send(JSON.stringify(obj || {}));
        });
    }
    function layDs(da, moi) {
        var k = hoa(da); if (!k) return Promise.reject("Chọn dự án trước.");
        if (moi || !_ds[k]) _ds[k] = api("ds", { DuAnId: da }).then(function (r) {
            r = r || {}; r.map = {}; (r.Ds || []).forEach(function (x) { r.map[hoa(x.NhanSuId)] = x; }); return r;
        }, function (m) { delete _ds[k]; throw m; });
        return _ds[k];
    }
    function coQuyenSua(r) { return r && (r.Quyen & 2) === 2; }

    /* ---------------- CSS ---------------- */
    function css() {
        if (d.getElementById("sbnl-css")) return;
        var t = d.createElement("style"); t.id = "sbnl-css";
        t.textContent = "" +
            ".sbnl-nut{display:inline-flex;align-items:center;justify-content:center;gap:5px;flex:0 0 auto;min-width:41px;height:41px;padding:0 9px;margin:0 2px;border:1px solid color-mix(in srgb,var(--danger-color,#c0392b) 45%,var(--border-color,#e2e7ee));border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--danger-color,#c0392b);cursor:pointer;font-size:13px;font-weight:600;line-height:1;vertical-align:middle;white-space:nowrap}" +
            ".sbnl-nut:hover,.sbnl-nut:focus-visible{background:color-mix(in srgb,var(--danger-color,#c0392b) 9%,var(--bg-card,#fff));outline:none;box-shadow:0 0 0 3px color-mix(in srgb,var(--danger-color,#c0392b) 16%,transparent)}" +
            ".sbnl-nut i{font-size:15px}.sbnl-nut.mo{color:var(--success-color,#15803d);border-color:color-mix(in srgb,var(--success-color,#15803d) 45%,var(--border-color,#e2e7ee))}" +
            ".sbnl-nut.chiico{width:41px;padding:0}.sbnl-nut[disabled]{opacity:.5;cursor:wait}" +
            ".sbnl-nhan{display:inline-flex;align-items:center;gap:4px;padding:2px 8px;border-radius:999px;font-size:12px;font-weight:600;background:color-mix(in srgb,var(--danger-color,#c0392b) 12%,var(--bg-card,#fff));color:var(--danger-color,#c0392b);white-space:nowrap;vertical-align:middle}" +
            ".sbnl-an{display:none!important}.sbnl-mo-dan{opacity:.55;transition:opacity .2s}" +
            /* nút lớn ở đầu màn */
            ".sbnl-lon{display:inline-flex;align-items:center;gap:8px;min-height:41px;padding:0 14px;margin:0 0 0 10px;border:1.5px solid var(--danger-color,#c0392b);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--danger-color,#c0392b);font-weight:700;font-size:14px;cursor:pointer;vertical-align:middle;white-space:nowrap;min-width:max-content}" +
            ".sbnl-lon i{font-size:16px}.sbnl-lon .so{display:inline-flex;align-items:center;justify-content:center;min-width:22px;height:22px;padding:0 6px;border-radius:999px;background:var(--danger-color,#c0392b);color:#fff;font-size:12px}" +
            ".sbnl-lon .so:empty{display:none}.sbnl-lon:hover,.sbnl-lon:focus-visible{background:color-mix(in srgb,var(--danger-color,#c0392b) 8%,var(--bg-card,#fff));outline:none}" +
            "h1 .sbnl-lon,.header-title .sbnl-lon{font-family:inherit;letter-spacing:0}" +
            /* hộp */
            ".sbnl-nen{position:fixed;inset:0;z-index:10060;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:10px}" +
            ".sbnl-hop{background:var(--bg-card,#fff);color:var(--text-color,#333);border-radius:var(--sb-bo-khung,10px);width:min(760px,100%);max-height:92vh;display:flex;flex-direction:column;box-shadow:0 20px 50px rgba(0,0,0,.25)}" +
            ".sbnl-dau{display:flex;align-items:center;gap:10px;min-height:62px;padding:0 8px 0 16px;border-bottom:1px solid var(--border-color,#e3e6ef)}" +
            ".sbnl-dau b{flex:1;font-size:16px;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sbnl-dau b i{color:var(--danger-color,#c0392b);margin-right:6px}" +
            ".sbnl-x{border:0;background:none;font-size:20px;width:41px;height:41px;cursor:pointer;color:var(--text-muted,#6b7280);border-radius:8px}.sbnl-x:hover{background:var(--card-hover-background,#f3f4f6)}" +
            ".sbnl-gat{display:flex;gap:4px;padding:10px 16px 0;overflow-x:auto}" +
            ".sbnl-gat button{flex:0 0 auto;min-height:41px;padding:0 14px;border:1px solid var(--border-color,#e3e6ef);border-radius:999px;background:var(--bg-card,#fff);color:var(--text-color,#333);cursor:pointer;font-size:13.5px;min-width:max-content}" +
            ".sbnl-gat button.on{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:var(--primary-color-contrast,#fff)}" +
            ".sbnl-than{padding:10px 16px;overflow:auto;flex:1;min-height:260px;display:flex;flex-direction:column;gap:8px}" +
            ".sbnl-tim{display:flex;gap:8px;flex-wrap:wrap;align-items:center}.sbnl-tim input[type=search]{flex:1 1 220px;min-height:41px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);padding:6px 12px;background:var(--bg-card,#fff);color:var(--text-color,#333)}" +
            ".sbnl-goiy{display:flex;align-items:center;gap:8px;flex-wrap:wrap;padding:8px 10px;border-radius:var(--sb-bo-o,8px);background:color-mix(in srgb,var(--warning-color,#d97706) 10%,var(--bg-card,#fff));font-size:13px}" +
            ".sbnl-goiy button{border:0;background:none;color:var(--primary-color,#3166b3);font-weight:700;cursor:pointer;min-height:32px}" +
            ".sbnl-ds{display:flex;flex-direction:column;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);overflow:auto;min-height:200px}" +
            ".sbnl-dong{display:flex;align-items:center;gap:10px;min-height:52px;padding:6px 10px;border-bottom:1px solid var(--border-color,#eef0f4);cursor:pointer}" +
            ".sbnl-dong:last-child{border-bottom:0}.sbnl-dong:hover{background:var(--card-hover-background,#f6f7f9)}.sbnl-dong.chon{background:color-mix(in srgb,var(--danger-color,#c0392b) 7%,transparent)}" +
            ".sbnl-dong input[type=checkbox]{width:20px;height:20px;flex:0 0 auto;cursor:pointer}" +
            ".sbnl-dong .t{flex:1;min-width:0}.sbnl-dong .t b{display:block;font-weight:600}.sbnl-dong .t small{display:block;color:var(--text-muted,#6b7280);font-size:12px}" +
            ".sbnl-dong .t small.canh{color:var(--warning-text,var(--danger-color,#b45309))}" +
            ".sbnl-rong{padding:50px 10px;text-align:center;color:var(--text-muted,#6b7280)}" +
            ".sbnl-chan{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:10px 16px;border-top:1px solid var(--border-color,#e3e6ef);background:var(--bg-card,#fff)}" +
            ".sbnl-chan label{display:inline-flex;align-items:center;gap:6px;font-size:13px;color:var(--text-muted,#6b7280)}" +
            ".sbnl-chan input[type=date],.sbnl-chan input[type=text]{min-height:41px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);padding:4px 10px;background:var(--bg-card,#fff);color:var(--text-color,#333)}" +
            ".sbnl-chan input[type=text]{flex:1 1 180px;min-width:140px}" +
            ".sbnl-chip{min-height:32px;padding:0 10px;border:1px solid var(--border-color,#e3e6ef);border-radius:999px;background:var(--bg-card,#fff);color:var(--text-color,#333);cursor:pointer;font-size:12.5px}" +
            ".sbnl-chip.on{border-color:var(--danger-color,#c0392b);color:var(--danger-color,#c0392b);font-weight:600}" +
            ".sbnl-chinh{margin-left:auto;display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:0 16px;border:0;border-radius:var(--sb-bo-o,8px);background:var(--danger-color,#c0392b);color:#fff;font-weight:700;cursor:pointer;min-width:max-content}" +
            ".sbnl-chinh.xanh{background:var(--success-color,#15803d)}.sbnl-chinh[disabled]{opacity:.5;cursor:not-allowed}" +
            ".sbnl-phu{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:0 12px;border:1px solid var(--border-color,#e3e6ef);border-radius:var(--sb-bo-o,8px);background:var(--bg-card,#fff);color:var(--text-color,#333);cursor:pointer;min-width:max-content}" +
            /* thông báo hoàn tác */
            ".sbnl-tb{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);z-index:10070;display:flex;align-items:center;gap:10px;flex-wrap:wrap;max-width:min(640px,calc(100vw - 20px));padding:10px 12px 10px 16px;border-radius:12px;background:#1f2937;color:#fff;box-shadow:0 12px 30px rgba(0,0,0,.3);font-size:14px}" +
            ".sbnl-tb span{flex:1 1 200px}.sbnl-tb button{min-height:41px;padding:0 12px;border:0;border-radius:8px;background:rgba(255,255,255,.12);color:#fff;font-weight:700;cursor:pointer;min-width:max-content}" +
            ".sbnl-tb button.ht{background:#fff;color:#1f2937}.sbnl-tb .x{background:none;width:41px;padding:0;font-size:18px}" +
            "@media (max-width:767.98px){.sbnl-nen{padding:0}.sbnl-hop{width:100%;height:100%;max-height:none;border-radius:0}.sbnl-chan{position:sticky;bottom:0}" +
            ".sbnl-lon{margin:6px 0 0;width:100%;justify-content:center}.sbnl-nut .ch{display:none}.sbnl-nut{width:41px;padding:0}.sbnl-tb{bottom:auto;top:10px}}";
        d.head.appendChild(t);
    }

    /* ---------------- thông báo + Hoàn tác ---------------- */
    var _tb = null, _tbHen = 0;
    function thongBao(chu, nut) {
        css();
        if (_tb) _tb.remove(); clearTimeout(_tbHen);
        _tb = d.createElement("div"); _tb.className = "sbnl-tb"; _tb.setAttribute("role", "status");
        _tb.innerHTML = "<span>" + chu + "</span>";
        (nut || []).forEach(function (n) {
            var b = d.createElement("button"); b.type = "button"; b.textContent = n.ten; if (n.ht) b.className = "ht";
            b.onclick = function () { dongTb(); n.lam(); }; _tb.appendChild(b);
        });
        var x = d.createElement("button"); x.type = "button"; x.className = "x"; x.setAttribute("aria-label", "Đóng"); x.innerHTML = "&times;"; x.onclick = dongTb; _tb.appendChild(x);
        d.body.appendChild(_tb);
        _tbHen = setTimeout(dongTb, 12000);
    }
    function dongTb() { clearTimeout(_tbHen); if (_tb) { _tb.remove(); _tb = null; } }
    function baoLoi(m) { if (w.showErrorNotify) w.showErrorNotify(String(m)); else thongBao("⚠ " + esc(m)); }

    /* ---------------- thao tác ---------------- */
    function sauDoi(da) {
        delete _ds[hoa(da)];
        try { d.dispatchEvent(new CustomEvent("sb:nghilam", { detail: { DuAnId: da } })); } catch (e) { }
        // lưới «Quản lý sản lượng» (Chấm công sản lượng) tải lại để bỏ dòng «chưa chấm» của người nghỉ
        try { var g = w.jQuery && w.jQuery("#gridChamCong").data("kendoGrid"); if (g && g.dataSource) g.dataSource.read(); } catch (e) { }
        setTimeout(quet, 50);
    }
    function khoa(da, ids, ngay, lyDo, ten) {
        return api("khoa", { DuAnId: da, NhanSuIds: ids, Ngay: ngay || homNay(), LyDo: lyDo || null }).then(function (r) {
            sauDoi(da);
            var so = (r && r.So) || 0, ai = ids.length === 1 && ten ? "<b>" + esc(ten) + "</b>" : "<b>" + so + " người</b>";
            var chu = so ? "Đã cho " + ai + " nghỉ từ " + vn(r.Ngay) + " — ẩn khỏi điểm danh, sản lượng, QR bị từ chối." : "Người được chọn đã nghỉ từ trước.";
            if (r && r.DaKhoa && so) chu += " (" + r.DaKhoa + " người đã nghỉ từ trước)";
            if (r && r.CongSau && r.CongSau.length) chu += "<br>⚠ Đã có công sau ngày nghỉ (giữ nguyên, kiểm lại): " + r.CongSau.map(function (x) { return esc(x.HoTen) + " " + x.SoNgay + " ngày"; }).join(", ");
            var nut = [];
            if (so) nut.push({ ten: "Hoàn tác", ht: 1, lam: function () { hoanTac(r.Lo, da); } });
            if (so && ids.length === 1) nut.push({ ten: "Đổi ngày / lý do", lam: function () { hoanTac(r.Lo, da, true).then(function () { mo(da, { tab: "lam", chon: ids }); }); } });
            thongBao(chu, nut);
            return r;
        });
    }
    function moLai(da, ids, ngay, ten) {
        return api("mo", { DuAnId: da, NhanSuIds: ids, Ngay: ngay || homNay() }).then(function (r) {
            sauDoi(da);
            var so = (r && r.So) || 0;
            thongBao(so ? "Đã mở lại chấm công cho " + (ids.length === 1 && ten ? "<b>" + esc(ten) + "</b>" : "<b>" + so + " người</b>") + " từ " + vn(r.Ngay) + "." : "Không có ai đang nghỉ trong số đã chọn.",
                so ? [{ ten: "Hoàn tác", ht: 1, lam: function () { hoanTac(r.Lo, da); } }] : []);
            return r;
        });
    }
    function hoanTac(lo, da, imLang) {
        return api("hoantac", { Lo: lo }).then(function (r) {
            sauDoi(da);
            if (!imLang) thongBao("Đã hoàn tác " + ((r && r.So) || 0) + " người.");
            // hiện lại các dòng vừa ẩn trên màn
            Array.prototype.forEach.call(d.querySelectorAll(".sbnl-an[data-sbnl-lo='" + lo + "']"), function (el) { el.classList.remove("sbnl-an"); el.removeAttribute("data-sbnl-lo"); });
            return r;
        }, function (m) { baoLoi(m); throw m; });
    }

    /* ---------------- nút trên từng dòng ---------------- */
    // nguồn dòng: QR thẻ riêng theo dự án (mọi màn in SBChamNhanh.qrNguoi(ns, da)) + dòng «Theo tổ» / «Sản lượng theo tổ» (sb-chamcong-to.js)
    function daTrang() { try { return w.sbclDuAnId ? w.sbclDuAnId() : ""; } catch (e) { return ""; } }
    var NGUON = [
        { sel: ".sbqr-ng[data-sbqr-nda]", ns: function (e) { return e.getAttribute("data-sbqr-ns"); }, da: function (e) { return e.getAttribute("data-sbqr-nda"); }, dat: function (e, b) { e.insertAdjacentElement("afterend", b); } },
        { sel: ".sct-dong[data-id]", ns: function (e) { return e.getAttribute("data-id"); }, da: daTrang, dat: function (e, b) { var t = e.querySelector(".ten") || e; t.appendChild(b); } },
        { sel: ".sct-sl-bang tr[data-n]", ns: function (e) { return e.getAttribute("data-n"); }, da: daTrang, dat: function (e, b) { var t = e.querySelector("td") || e; t.appendChild(b); } }
    ];
    function dongCua(el) { return el.closest("tr, .sct-dong, .cn-dong, .cn-the, li, .sln-ng, .snl-the") || null; }
    function laManQuanLyNguoi(el) { return !!el.closest(".snl, [data-sbnl-khongan]"); }   // Nhân lực dự án: không ẩn dòng, chỉ đổi nhãn
    function veNut(el, x, r, da, nsId) {
        (el._sbnlCon || []).forEach(function (n) { if (n.parentNode) n.parentNode.removeChild(n); });
        el._sbnlCon = [];
        if (!coQuyenSua(r)) return;
        var b = d.createElement("button"); b.type = "button";
        var ten = (x && x.HoTen) || "";
        var hn = homNay();
        var dangNghi = x && x.Nghi && x.NghiTu && x.NghiTu <= hn, sapNghi = x && x.Nghi && x.NghiTu > hn;
        if (dangNghi || sapNghi) {
            b.className = "sbnl-nut mo"; b.innerHTML = "<i class='fas fa-user-check' aria-hidden='true'></i><span class='ch'>Mở lại</span>";
            b.title = (sapNghi ? "Sẽ nghỉ từ " : "Đã nghỉ từ ") + vn(x.NghiTu) + (x.LyDo ? " (" + x.LyDo + ")" : "") + " — bấm để mở lại chấm công từ hôm nay";
            b.setAttribute("aria-label", "Mở lại chấm công cho " + ten);
            b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); b.disabled = true; moLai(da, [nsId], hn, ten).then(null, function (m) { b.disabled = false; baoLoi(m); }); };
            var nhan = d.createElement("span"); nhan.className = "sbnl-nhan"; nhan.textContent = (sapNghi ? "Nghỉ từ " : "Đã nghỉ ") + vn(x.NghiTu);
            NGUON_DAT(el, nhan);
        } else {
            b.className = "sbnl-nut"; b.innerHTML = "<i class='fas fa-user-slash' aria-hidden='true'></i><span class='ch'>Nghỉ</span>";
            b.title = "Cho " + (ten || "người này") + " nghỉ từ hôm nay — khoá điểm danh, sản lượng, QR ở dự án này (bấm xong có Hoàn tác)";
            b.setAttribute("aria-label", "Cho " + (ten || "người lao động") + " nghỉ, khoá chấm công");
            b.onclick = function (e) {
                e.preventDefault(); e.stopPropagation(); b.disabled = true;
                var dong = dongCua(el), giu = laManQuanLyNguoi(el);
                khoa(da, [nsId], hn, null, ten).then(function (kq) {
                    if (dong && !giu && kq && kq.So) { dong.classList.add("sbnl-an"); dong.setAttribute("data-sbnl-lo", kq.Lo); }
                }, function (m) { b.disabled = false; baoLoi(m); });
            };
        }
        NGUON_DAT(el, b);
    }
    function NGUON_DAT(el, node) { var n = el._sbnlNguon; (el._sbnlCon = el._sbnlCon || []).push(node); if (n) n.dat(el, node); else el.insertAdjacentElement("afterend", node); }
    var _quetHen = 0;
    function quet() {
        _quetHen = 0;
        var theoDa = {};
        NGUON.forEach(function (n) {
            Array.prototype.forEach.call(d.querySelectorAll(n.sel), function (el) {
                var ns = n.ns(el), da = n.da(el); if (!ns || !da) return;
                var dau = hoa(da) + "|" + hoa(ns);
                if (el.getAttribute("data-sbnl") === dau && !el._sbnlLai) return;
                el.setAttribute("data-sbnl", dau); el._sbnlNguon = n; el._sbnlLai = false;
                (theoDa[hoa(da)] = theoDa[hoa(da)] || { da: da, ds: [] }).ds.push({ el: el, ns: ns });
            });
        });
        Object.keys(theoDa).forEach(function (k) {
            var g = theoDa[k];
            layDs(g.da).then(function (r) {
                if (!coQuyenSua(r)) return;
                css();
                g.ds.forEach(function (o) { veNut(o.el, r.map[hoa(o.ns)], r, g.da, o.ns); });
            }, function () { g.ds.forEach(function (o) { o.el.removeAttribute("data-sbnl"); }); });
        });
        ganNutLon();
    }
    function hen() { if (!_quetHen) _quetHen = setTimeout(quet, 250); }
    d.addEventListener("sb:nghilam", function () { Array.prototype.forEach.call(d.querySelectorAll("[data-sbnl]"), function (el) { el._sbnlLai = true; }); });

    /* ---------------- nút lớn «Người nghỉ (n)» ở đầu các màn ---------------- */
    // host: chỗ đặt nút · da(): dự án đang chọn của màn đó
    var HOST = [
        { sel: "#sbclTieuDe", da: daTrang, dat: "append" },                                                     // Chấm công sản lượng (/ChamCongNhanSuDuAn)
        { sel: ".snl .snl-dau", da: function (h) { var q = h.closest(".snl").querySelector("[data-sbqr-nda]"); return (q && q.getAttribute("data-sbqr-nda")) || (w.SBNghiLam._daNhanLuc || ""); }, dat: "append" },   // Nhân lực dự án
        { sel: ".sln-thanh", da: function () { var s = d.getElementById("slnDuAn"); return s ? s.value : ""; }, dat: "prepend" },   // Nhập nhanh sản lượng
        { sel: ".cn .cn-loc", da: function (h) { var s = h.querySelector("select.da"); return s ? s.value : ""; }, dat: "append" },   // Chấm công nhanh / Điểm danh / Dự án của tôi
        { sel: "[data-sbnl-thanh]", da: function (h) { return h.getAttribute("data-sbnl-da") || (h.getAttribute("data-sbnl-da-chon") && (d.querySelector(h.getAttribute("data-sbnl-da-chon")) || {}).value) || daTrang(); }, dat: "append" }   // màn khác tự khai báo
    ];
    function ganNutLon() {
        HOST.forEach(function (hc) {
            Array.prototype.forEach.call(d.querySelectorAll(hc.sel), function (h) {
                if (h.getAttribute("data-sbnl-lon") === "1") { capNhatSo(h, hc); return; }
                h.setAttribute("data-sbnl-lon", "1");
                var b = d.createElement("button"); b.type = "button"; b.className = "sbnl-lon"; b.hidden = true;
                b.innerHTML = "<i class='fas fa-user-slash' aria-hidden='true'></i><span>Người nghỉ</span><span class='so'></span>";
                b.title = "Cho người lao động nghỉ (khoá chấm công) — chọn nhiều người, xem người đã nghỉ, mở lại";
                b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); var da = hc.da(h); if (!da) return baoLoi("Chọn một dự án trước."); mo(da); };
                if (hc.dat === "prepend") h.insertBefore(b, h.firstChild); else if (hc.dat === "after") h.insertAdjacentElement("afterend", b); else h.appendChild(b);
                h._sbnlNut = b;
                capNhatSo(h, hc);
            });
        });
    }
    function capNhatSo(h, hc) {
        var b = h._sbnlNut; if (!b) return;
        var da = hc.da(h);
        if (!da) { b.hidden = true; return; }
        if (b._da === hoa(da) && !b._lai) return;
        b._da = hoa(da); b._lai = false;
        layDs(da).then(function (r) {
            if (b._da !== hoa(da)) return;
            css();
            b.hidden = !coQuyenSua(r);
            var n = (r.Ds || []).filter(function (x) { return x.Nghi; }).length;
            b.querySelector(".so").textContent = n ? String(n) : "";
        }, function () { b.hidden = true; });
    }
    d.addEventListener("sb:nghilam", function () { Array.prototype.forEach.call(d.querySelectorAll(".sbnl-lon"), function (b) { b._lai = true; }); });
    d.addEventListener("change", function (e) { if (e.target && (e.target.id === "slnDuAn" || (e.target.matches && e.target.matches(".cn select.da")))) hen(); }, true);

    /* ---------------- hộp quản lý ---------------- */
    var _hop = null;
    function dong() { if (_hop) { _hop.remove(); _hop = null; d.removeEventListener("keydown", phimEsc, true); } }
    function phimEsc(e) { if (e.key === "Escape" && _hop) { e.stopPropagation(); dong(); } }
    function mo(da, o) {
        o = o || {}; css(); dong();
        var st = { da: da, tab: o.tab || "lam", chon: {}, tim: "", ngay: homNay(), lyDo: "", r: null, ls: null };
        (o.chon || []).forEach(function (i) { st.chon[hoa(i)] = 1; });
        _hop = d.createElement("div"); _hop.className = "sbnl-nen";
        _hop.innerHTML = "<div class='sbnl-hop' role='dialog' aria-modal='true' aria-label='Người lao động nghỉ'>" +
            "<div class='sbnl-dau'><b><i class='fas fa-user-slash' aria-hidden='true'></i>Người lao động nghỉ · khoá chấm công</b><button type='button' class='sbnl-x' aria-label='Đóng'>&times;</button></div>" +
            "<div class='sbnl-gat' role='tablist'></div><div class='sbnl-than'></div><div class='sbnl-chan'></div></div>";
        d.body.appendChild(_hop);
        d.addEventListener("keydown", phimEsc, true);
        _hop.addEventListener("click", function (e) { if (e.target === _hop) dong(); });
        _hop.querySelector(".sbnl-x").onclick = dong;
        var than = _hop.querySelector(".sbnl-than"), chan = _hop.querySelector(".sbnl-chan"), gat = _hop.querySelector(".sbnl-gat");
        function nap(moi) {
            than.innerHTML = "<div class='sbnl-rong'>Đang tải…</div>"; chan.innerHTML = "";
            return layDs(da, moi).then(function (r) { st.r = r; ve(); }, function (m) { than.innerHTML = "<div class='sbnl-rong'>" + esc(m) + "</div>"; });
        }
        function dsLam() { return (st.r.Ds || []).filter(function (x) { return !x.Nghi; }); }
        function dsNghi() { return (st.r.Ds || []).filter(function (x) { return x.Nghi; }); }
        function loc(ds) { var q = bo(st.tim); return !q ? ds : ds.filter(function (x) { return bo(x.HoTen + " " + (x.MaNhanSu || "") + " " + (x.CCCD4 || "") + " " + (x.TenTo || "")).indexOf(q) >= 0; }); }
        function ve() {
            var nL = dsLam().length, nN = dsNghi().length;
            gat.innerHTML = [["lam", "Đang làm (" + nL + ")"], ["nghi", "Đã nghỉ (" + nN + ")"], ["ls", "Lịch sử"]].map(function (t) {
                return "<button type='button' role='tab' data-t='" + t[0] + "' class='" + (st.tab === t[0] ? "on" : "") + "' aria-selected='" + (st.tab === t[0]) + "'>" + t[1] + "</button>";
            }).join("");
            Array.prototype.forEach.call(gat.querySelectorAll("button"), function (b) { b.onclick = function () { st.tab = b.getAttribute("data-t"); st.chon = {}; ve(); }; });
            if (!coQuyenSua(st.r)) chan.innerHTML = "<span style='color:var(--text-muted,#6b7280)'>Bạn chỉ xem được — khoá / mở cần quyền chấm hộ ở dự án này.</span>";
            if (st.tab === "ls") return veLs();
            var laLam = st.tab === "lam", ds = loc(laLam ? dsLam() : dsNghi());
            var h = "<div class='sbnl-tim'><input type='search' placeholder='Tìm tên, mã, 4 số CCCD, tổ…' value='" + esc(st.tim) + "' aria-label='Tìm người'>" +
                "<button type='button' class='sbnl-phu' data-tatca>" + (ds.length && ds.every(function (x) { return st.chon[hoa(x.NhanSuId)]; }) ? "Bỏ chọn" : "Chọn tất cả (" + ds.length + ")") + "</button></div>";
            if (laLam) {
                var lau = dsLam().filter(function (x) { var n = soNgay(x.LanCuoi); return n == null || n >= 7; });
                if (lau.length) h += "<div class='sbnl-goiy'><i class='fas fa-lightbulb' aria-hidden='true'></i><span><b>" + lau.length + "</b> người không chấm công từ 7 ngày trở lên (hoặc chưa từng chấm).</span><button type='button' data-goiy>Chọn những người này</button></div>";
            }
            h += "<div class='sbnl-ds'>" + (ds.length ? ds.map(function (x) {
                var k = hoa(x.NhanSuId), n = soNgay(x.LanCuoi);
                var phu = [x.MaNhanSu, x.CCCD4 ? "CCCD …" + x.CCCD4 : "", x.TenTo].filter(Boolean).join(" · ");
                var dong2 = laLam ? (x.LanCuoi ? "Chấm lần cuối " + vn(x.LanCuoi) + (n ? " (" + n + " ngày trước)" : " (hôm nay)") : "Chưa chấm công ở dự án này")
                    : (x.Nghi === 2 ? "Sẽ nghỉ từ " : "Nghỉ từ ") + vn(x.NghiTu) + (x.LyDo ? " · " + esc(x.LyDo) : "") + " · " + esc(x.NguoiKhoa || "") + " khoá " + vn(String(x.NgayKhoa || "").slice(0, 10));
                return "<label class='sbnl-dong" + (st.chon[k] ? " chon" : "") + "' data-k='" + k + "'><input type='checkbox'" + (st.chon[k] ? " checked" : "") + (coQuyenSua(st.r) ? "" : " disabled") + ">" +
                    "<span class='t'><b>" + esc(x.HoTen) + "</b><small>" + esc(phu) + "</small><small" + (laLam && (n == null || n >= 7) ? " class='canh'" : "") + ">" + dong2 + "</small>" +
                    (!laLam && x.CongSau ? "<small class='canh'>⚠ Có " + x.CongSau + " ngày công từ ngày nghỉ — dữ liệu giữ nguyên, kiểm lại</small>" : "") + "</span>" +
                    (!laLam && coQuyenSua(st.r) ? "<button type='button' class='sbnl-nut mo' data-mo1='" + k + "' title='Mở lại chấm công từ hôm nay'><i class='fas fa-user-check' aria-hidden='true'></i><span class='ch'>Mở lại</span></button>" : "") + "</label>";
            }).join("") : "<div class='sbnl-rong'>" + (st.tim ? "Không ai khớp tìm kiếm." : laLam ? "Không còn người lao động đang làm." : "Chưa có ai nghỉ ở dự án này.") + "</div>") + "</div>";
            than.innerHTML = h;
            var o = than.querySelector("input[type=search]");
            o.oninput = function () { st.tim = o.value; var p = o.selectionStart; ve(); var o2 = than.querySelector("input[type=search]"); o2.focus(); try { o2.setSelectionRange(p, p); } catch (e) { } };
            than.querySelector("[data-tatca]").onclick = function () { var het = ds.length && ds.every(function (x) { return st.chon[hoa(x.NhanSuId)]; }); ds.forEach(function (x) { if (het) delete st.chon[hoa(x.NhanSuId)]; else st.chon[hoa(x.NhanSuId)] = 1; }); ve(); };
            var gy = than.querySelector("[data-goiy]"); if (gy) gy.onclick = function () { dsLam().forEach(function (x) { var n = soNgay(x.LanCuoi); if (n == null || n >= 7) st.chon[hoa(x.NhanSuId)] = 1; }); ve(); };
            Array.prototype.forEach.call(than.querySelectorAll(".sbnl-dong input"), function (c) {
                c.onchange = function () { var k = c.closest(".sbnl-dong").getAttribute("data-k"); if (c.checked) st.chon[k] = 1; else delete st.chon[k]; veChan(); c.closest(".sbnl-dong").classList.toggle("chon", c.checked); };
            });
            Array.prototype.forEach.call(than.querySelectorAll("[data-mo1]"), function (b) {
                b.onclick = function (e) { e.preventDefault(); e.stopPropagation(); var k = b.getAttribute("data-mo1"), x = st.r.map[k]; b.disabled = true; moLai(da, [x.NhanSuId], homNay(), x.HoTen).then(function () { nap(true); }, function (m) { b.disabled = false; baoLoi(m); }); };
            });
            veChan();
        }
        function veChan() {
            if (!coQuyenSua(st.r)) return;
            var n = Object.keys(st.chon).length;
            if (st.tab === "lam") {
                chan.innerHTML = "<label>Nghỉ từ <input type='date' data-ngay value='" + st.ngay + "'></label>" +
                    LYDO.map(function (l) { return "<button type='button' class='sbnl-chip" + (st.lyDo === l ? " on" : "") + "' data-ly='" + esc(l) + "'>" + esc(l) + "</button>"; }).join("") +
                    "<input type='text' data-lydo placeholder='Lý do (tuỳ chọn)' value='" + esc(st.lyDo) + "' maxlength='300'>" +
                    "<button type='button' class='sbnl-chinh' data-lam" + (n ? "" : " disabled") + "><i class='fas fa-user-slash' aria-hidden='true'></i>Cho nghỉ " + (n ? n + " người" : "") + "</button>";
                chan.querySelector("[data-ngay]").onchange = function () { st.ngay = this.value || homNay(); };
                chan.querySelector("[data-lydo]").oninput = function () { st.lyDo = this.value; Array.prototype.forEach.call(chan.querySelectorAll("[data-ly]"), function (c) { c.classList.toggle("on", c.getAttribute("data-ly") === st.lyDo); }); };
                Array.prototype.forEach.call(chan.querySelectorAll("[data-ly]"), function (c) { c.onclick = function () { st.lyDo = st.lyDo === c.getAttribute("data-ly") ? "" : c.getAttribute("data-ly"); veChan(); }; });
                chan.querySelector("[data-lam]").onclick = function () {
                    var ids = Object.keys(st.chon).map(function (k) { return st.r.map[k].NhanSuId; }); if (!ids.length) return;
                    var b = this; b.disabled = true;
                    var ngay = (chan.querySelector("[data-ngay]") || {}).value || st.ngay;
                    khoa(da, ids, ngay, st.lyDo, ids.length === 1 ? st.r.map[hoa(ids[0])].HoTen : null).then(function () { st.chon = {}; quet(); nap(true); }, function (m) { b.disabled = false; baoLoi(m); });
                };
            } else if (st.tab === "nghi") {
                chan.innerHTML = "<label>Mở lại từ <input type='date' data-ngay value='" + homNay() + "'></label><span style='font-size:12px;color:var(--text-muted,#6b7280)'>Mở từ ngày ≤ ngày nghỉ = huỷ khoá (khoá nhầm)</span>" +
                    "<button type='button' class='sbnl-chinh xanh' data-lam" + (n ? "" : " disabled") + "><i class='fas fa-user-check' aria-hidden='true'></i>Mở lại " + (n ? n + " người" : "") + "</button>";
                chan.querySelector("[data-lam]").onclick = function () {
                    var ids = Object.keys(st.chon).map(function (k) { return st.r.map[k].NhanSuId; }); if (!ids.length) return;
                    var b = this; b.disabled = true;
                    moLai(da, ids, chan.querySelector("[data-ngay]").value || homNay(), ids.length === 1 ? st.r.map[hoa(ids[0])].HoTen : null).then(function () { st.chon = {}; quet(); nap(true); }, function (m) { b.disabled = false; baoLoi(m); });
                };
            }
        }
        function veLs() {
            chan.innerHTML = "";
            than.innerHTML = "<div class='sbnl-rong'>Đang tải…</div>";
            api("ls", { DuAnId: da }).then(function (r) {
                var ds = (r && r.Ds) || [], daLo = {};
                than.innerHTML = "<div class='sbnl-ds'>" + (ds.length ? ds.map(function (x) {
                    var nutHt = "";
                    if ((x.HanhDong === "KHOA" || x.HanhDong === "MO") && !x.DaHoanTac && !daLo[x.Lo] && coQuyenSua(st.r)) { daLo[x.Lo] = 1; nutHt = "<button type='button' class='sbnl-phu' data-ht='" + esc(x.Lo) + "'>Hoàn tác lần này</button>"; }
                    var ten = x.HanhDong === "KHOA" ? "Nghỉ từ " + vn(x.Ngay) : x.HanhDong === "MO" ? (x.MoTa || "Mở lại") + " từ " + vn(x.Ngay) : (x.MoTa || "Hoàn tác");
                    return "<div class='sbnl-dong' style='cursor:default'><span class='t'><b>" + esc(x.HoTen || "") + "</b><small>" + esc(ten) + (x.LyDo ? " · " + esc(x.LyDo) : "") + "</small><small>" +
                        esc(x.Nguoi || "") + " · " + esc(String(x.ThoiGian || "").replace("T", " ").slice(0, 16)) + (x.DaHoanTac ? " · đã hoàn tác" : "") + "</small></span>" + nutHt + "</div>";
                }).join("") : "<div class='sbnl-rong'>Chưa có thao tác nào.</div>") + "</div>";
                Array.prototype.forEach.call(than.querySelectorAll("[data-ht]"), function (b) {
                    b.onclick = function () { b.disabled = true; hoanTac(b.getAttribute("data-ht"), da).then(function () { nap(true).then(function () { st.tab = "ls"; ve(); }); }, function () { b.disabled = false; }); };
                });
            }, function (m) { than.innerHTML = "<div class='sbnl-rong'>" + esc(m) + "</div>"; });
        }
        nap(false);
    }

    w.SBNghiLam = { mo: mo, khoa: khoa, moLai: moLai, hoanTac: hoanTac, quet: hen, ds: layDs };
    function batDau() {
        if (!w.MutationObserver) return;
        new MutationObserver(function (ms) { for (var i = 0; i < ms.length; i++) if (ms[i].addedNodes.length) { hen(); return; } }).observe(d.body, { childList: true, subtree: true });
        hen();
    }
    if (d.body) batDau(); else d.addEventListener("DOMContentLoaded", batDau);
})(window, document);
