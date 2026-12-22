/* 09/12/2026 — Báo cáo & Thống kê (nhóm Quản lý dự án).
   Trái: danh sách dự án theo thẩm quyền (tái dùng /QuanLyDuAn/DanhSach = get-list; BE đã lọc phạm vi + ẩn tài chính theo quyền).
   Phải: iframe tab «Báo cáo & Thống kê» của popup Xem dự án (tái dùng 100%); nút «Mở lớn» bật overlay toàn màn (có nút tắt / Esc).
   Chỉ XEM; muốn lập/gửi báo cáo thì thao tác trong khung báo cáo (quyền BE kiểm như cũ). */
(function () {
    "use strict";
    var DS = [], chon = null, da = false;

    function css() {
        if (document.getElementById("bctkCss")) return;
        var s = document.createElement("style"); s.id = "bctkCss";
        s.textContent =
            "#bctkWrap .bctk-dau{margin-bottom:10px}" +
            "#bctkWrap .bctk-bo{display:grid;grid-template-columns:minmax(260px,360px) 1fr;gap:12px;align-items:stretch}" +
            "#bctkWrap .bctk-trai{display:flex;flex-direction:column;min-width:0;border:1px solid var(--border-color, #e3e6ea);border-radius:var(--sb-bo-khung,10px);overflow:hidden;background:var(--bg-card, #fff)}" +
            "#bctkWrap .bctk-tim{display:flex;gap:8px;padding:8px;border-bottom:1px solid var(--border-color, #eef0f2);align-items:center;flex-wrap:wrap}" +
            "#bctkWrap .bctk-tim input[type=search]{flex:1 1 150px;min-height:41px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 10px}" +
            "#bctkWrap .bctk-chk{display:inline-flex;align-items:center;gap:6px;margin:0;white-space:nowrap;min-height:41px;font-size:13px}" +
            "#bctkWrap .bctk-ds{list-style:none;margin:0;padding:6px;overflow:auto;flex:1 1 auto}" +
            "#bctkWrap .bctk-ds li{padding:9px 10px;border-radius:var(--sb-bo-o,8px);cursor:pointer;border:1px solid transparent}" +
            "#bctkWrap .bctk-ds li:hover{background:var(--bg-body, #f4f6f8)}" +
            "#bctkWrap .bctk-ds li.chon{background:var(--primary-color,#2f6fed);color:#fff;border-color:var(--primary-color,#2f6fed)}" +
            "#bctkWrap .bctk-ds li.chon small{color:var(--primary-color-contrast,#fff);opacity:.85}" +
            "#bctkWrap .bctk-ds .ma{font-weight:600;font-size:13px}" +
            "#bctkWrap .bctk-ds .ten{display:block;font-size:13px}" +
            "#bctkWrap .bctk-ds small{display:block;color:var(--text-muted, #6b7280);font-size:12px;margin-top:2px}" +
            "#bctkWrap .bctk-trong{color:var(--text-muted,#64748b);text-align:center;padding:24px 10px}" +
            "#bctkWrap .bctk-phai{border:1px solid var(--border-color, #e3e6ea);border-radius:var(--sb-bo-khung,10px);overflow:hidden;background:var(--bg-card, #fff);display:flex;flex-direction:column;min-width:0}" +
            "#bctkWrap .bctk-rong{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;color:var(--text-muted,#64748b);text-align:center;padding:30px}" +
            "#bctkWrap .bctk-rong i{font-size:40px;opacity:.5}" +
            "#bctkWrap .bctk-khungbc{flex:1;display:flex;flex-direction:column;min-height:0}" +
            "#bctkWrap .bctk-thanh{display:flex;gap:10px;align-items:center;justify-content:space-between;padding:8px 10px;border-bottom:1px solid var(--border-color, #eef0f2)}" +
            "#bctkWrap .bctk-ten{font-size:14px;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}" +
            "#bctkWrap .bctk-cfg{display:flex;gap:10px;align-items:center;justify-content:space-between;flex-wrap:wrap;padding:7px 10px;background:var(--bg-body, #f7f9fb);border-bottom:1px solid var(--border-color, #eef0f2);font-size:13px}" +
            "#bctkWrap .bctk-cfg small{color:var(--text-muted, #6b7280)}" +
            "#bctkWrap .bctk-cfgform{padding:10px;border-bottom:1px solid var(--border-color, #eef0f2);background:var(--bg-card, #fff);display:flex;flex-direction:column;gap:8px}" +
            "#bctkWrap .bctk-cfgrow{display:flex;flex-direction:column;gap:4px}" +
            "#bctkWrap .bctk-cfgrow>label{font-size:12px;color:var(--text-muted, #6b7280)}" +
            "#bctkWrap .bctk-cfgform select,#bctkWrap .bctk-cfgform input[type=number]{min-height:38px;border:1px solid var(--border-color-second, #ced4da);border-radius:var(--sb-bo-o,8px);padding:0 8px;width:100%}" +
            "#bctkWrap .bctk-cfg2{display:grid;grid-template-columns:1fr 120px;gap:8px}" +
            "#bctkWrap .bctk-cfgnut{display:flex;gap:8px}" +
            "#bctkWrap .bctk-khungbc iframe{flex:1;width:100%;border:0;min-height:413px}" +
            "#bctkLonNen{position:fixed;inset:0;z-index:100001;background:rgba(15,23,42,.55);display:flex;flex-direction:column;padding:2vh 2vw}" +
            "#bctkLonNen .bctk-lonhop{flex:1;display:flex;flex-direction:column;background:var(--bg-card, #fff);border-radius:12px;overflow:hidden;min-height:0}" +
            "#bctkLonNen .bctk-lonthanh{display:flex;gap:10px;align-items:center;justify-content:space-between;padding:8px 12px;border-bottom:1px solid var(--border-color, #eef0f2)}" +
            "#bctkLonNen iframe{flex:1;width:100%;border:0}" +
            "@media(max-width:767.98px){#bctkWrap .bctk-bo{grid-template-columns:1fr}#bctkWrap .bctk-phai{min-height:70vh}}";
        document.head.appendChild(s);
    }

    function E(s) { return (s == null ? "" : String(s)).replace(/[&<>\"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function homNay() { var d = new Date(); d.setHours(0, 0, 0, 0); return d; }
    function dangLam(x) { if (!x.ThoiGianKetThuc) return true; var k = new Date(x.ThoiGianKetThuc); return isNaN(k) || k >= homNay(); }
    function url(id) { return "/QuanLyDuAn/Index?sbembed=1#sbxem=" + encodeURIComponent(id) + "&tab=baocao"; }

    function veDs() {
        var tim = (document.getElementById("bctkTim").value || "").trim().toLowerCase();
        var chiLam = document.getElementById("bctkDangLam").checked;
        var ds = DS.filter(function (x) {
            if (chiLam && !dangLam(x)) return false;
            if (!tim) return true;
            return [x.MaDuAn, x.TenDuAn, x.NguoiChuTri, x.ChuDauTu].some(function (v) { return sbCo((v || ""), tim); });
        });
        var ul = document.getElementById("bctkDs");
        if (!ds.length) { ul.innerHTML = "<li class='bctk-trong'>Không có dự án phù hợp.</li>"; return; }
        ul.innerHTML = ds.map(function (x) {
            var tl = x.TyLeHoanThanh != null ? Math.round(x.TyLeHoanThanh) + "%" : "";
            return "<li data-id='" + E(x.Id) + "' class='" + (chon === x.Id ? "chon" : "") + "'>" +
                "<span class='ma'>" + E(x.MaDuAn || "") + "</span><span class='ten'>" + E(x.TenDuAn || "") + "</span>" +
                "<small>" + E(x.NguoiChuTri || "Chưa phân công") + (tl ? " · " + tl : "") + (x.TinhThanh ? " · " + E(x.TinhThanh) : "") + "</small></li>";
        }).join("");
    }

    function chonDuAn(id) {
        chon = id; veDs();
        var x = DS.filter(function (d) { return d.Id === id; })[0] || {};
        document.getElementById("bctkRong").style.display = "none";
        document.getElementById("bctkKhung").style.display = "flex";
        document.getElementById("bctkTen").textContent = (x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "");
        document.getElementById("bctkFrame").src = url(id);
        napCauHinh(id);
    }

    // ---- Người báo cáo định kỳ (phân công) + lịch nhắc ----
    var THU = { "2": "Thứ Hai", "3": "Thứ Ba", "4": "Thứ Tư", "5": "Thứ Năm", "6": "Thứ Sáu", "7": "Thứ Bảy", "1": "Chủ nhật" };
    // giờ nhắc 0–23; ô trống / sai → 8 (giờ 0 hợp lệ, trước đây bị đổi thành 8)
    function gioNhac(v) { v = parseInt(v, 10); return isNaN(v) ? 8 : Math.max(0, Math.min(23, v)); }
    function cauHinh(thaoTac, json) {
        return fetch("/QuanLyDuAn/BaoCaoCauHinh", { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify({ ThaoTac: thaoTac, Json: JSON.stringify(json) }) })
            .then(function (r) { return r.json(); });
    }
    function napCauHinh(id) {
        var bar = document.getElementById("bctkCfg"); if (bar) bar.remove();
        cauHinh("DOC", { DuAnId: id }).then(function (j) {
            if (!j || !j.IsSuccess || !j.Data) return;
            veCauHinh(id, j.Data.CauHinh || {}, j.Data.UngVien || []);
        }).catch(function () { });
    }
    function veCauHinh(id, c, uv) {
        var khung = document.getElementById("bctkKhung");
        var nguon = { PHANCONG: "được phân công", CHAMCONG: "quản lý chấm công", CHUTRI: "chủ trì" }[c.Nguon] || "";
        var bar = document.createElement("div"); bar.id = "bctkCfg"; bar.className = "bctk-cfg";
        var ten = c.NguoiPhuTrachTen || "(chưa có người)";
        bar.innerHTML = "<span><i class='fas fa-user-edit mr-1' aria-hidden='true'></i>Người báo cáo định kỳ: <b>" + E(ten) + "</b>" +
            (nguon ? " <small>(" + nguon + ")</small>" : "") + " · nhắc <b>" + (THU[String(c.ThuNhac || 6)] || "Thứ Sáu") + " " + (c.GioNhac != null ? c.GioNhac : 8) + "h</b>" +
            (c.Bat === false || c.Bat === 0 ? " · <b style='color:var(--color-danger-text, #d9534f)'>đã tắt nhắc</b>" : "") + "</span>" +
            (c.CoSua ? "<button type='button' class='btn btn-sm btn-light border' data-sua><i class='fas fa-cog mr-1' aria-hidden='true'></i>Cấu hình</button>" : "");
        khung.insertBefore(bar, khung.querySelector("iframe"));
        var sua = bar.querySelector("[data-sua]");
        if (sua) sua.addEventListener("click", function () { formCauHinh(id, c, uv, bar); });
    }
    function formCauHinh(id, c, uv, bar) {
        var opt = "<option value=''>— Theo mặc định (quản lý chấm công → chủ trì) —</option>" +
            uv.map(function (u) { return "<option value='" + E(String(u.Id).toLowerCase()) + "'" + (c.NguoiBaoCaoId && String(c.NguoiBaoCaoId).toLowerCase() === String(u.Id).toLowerCase() ? " selected" : "") + ">" + E(u.Ten) + " — " + E(u.Vai) + "</option>"; }).join("");
        var thuOpt = Object.keys(THU).map(function (k) { return "<option value='" + k + "'" + (String(c.ThuNhac || 6) === k ? " selected" : "") + ">" + THU[k] + "</option>"; }).join("");
        var f = document.createElement("div"); f.className = "bctk-cfgform";
        f.innerHTML = "<div class='bctk-cfgrow'><label>Người báo cáo</label><select data-nguoi>" + opt + "</select></div>" +
            "<div class='bctk-cfgrow bctk-cfg2'><div><label>Ngày nhắc</label><select data-thu>" + thuOpt + "</select></div>" +
            "<div><label>Giờ</label><input type='number' min='0' max='23' data-gio value='" + (c.GioNhac != null ? c.GioNhac : 8) + "'></div></div>" +
            "<div class='bctk-cfgrow'><label class='bctk-chk'><input type='checkbox' data-bat " + (c.Bat === false || c.Bat === 0 ? "" : "checked") + "> Bật nhắc định kỳ hằng tuần</label></div>" +
            "<div class='bctk-cfgnut'><button type='button' class='btn btn-primary btn-sm' data-luu>Lưu</button><button type='button' class='btn btn-light border btn-sm' data-huy>Huỷ</button></div>";
        bar.after(f);
        f.querySelector("[data-huy]").addEventListener("click", function () { f.remove(); });
        f.querySelector("[data-luu]").addEventListener("click", function () {
            var body = { DuAnId: id, NguoiBaoCaoId: f.querySelector("[data-nguoi]").value || null, ThuNhac: +f.querySelector("[data-thu]").value || 6, GioNhac: gioNhac(f.querySelector("[data-gio]").value), Bat: f.querySelector("[data-bat]").checked ? 1 : 0 };
            var btn = f.querySelector("[data-luu]"); btn.disabled = true;
            cauHinh("LUU", body).then(function (j) {
                btn.disabled = false;
                if (!j || !j.IsSuccess) { alert((j && j.Message) || "Không lưu được cấu hình."); return; }
                f.remove(); napCauHinh(id);
            }).catch(function () { btn.disabled = false; alert("Lỗi lưu cấu hình."); });
        });
    }

    function moLon() {
        if (!chon) return;
        var nen = document.createElement("div"); nen.id = "bctkLonNen";
        var x = DS.filter(function (d) { return d.Id === chon; })[0] || {};
        nen.innerHTML = "<div class='bctk-lonhop'><div class='bctk-lonthanh'><b>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + (x.TenDuAn || "")) +
            "</b><button type='button' class='btn btn-light border' data-dong title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<iframe title='Báo cáo dự án' referrerpolicy='no-referrer'></iframe></div>";
        document.body.appendChild(nen);
        nen.querySelector("iframe").src = url(chon);
        function dong() { nen.remove(); document.removeEventListener("keydown", esc); }
        function esc(e) { if (e.key === "Escape") dong(); }
        nen.querySelector("[data-dong]").addEventListener("click", dong);
        nen.addEventListener("click", function (e) { if (e.target === nen) dong(); });
        document.addEventListener("keydown", esc);
    }

    var pDS = null;   // 11/12 — tab «Báo cáo» (sb-baocao-ds.js) dùng chung danh sách dự án theo thẩm quyền, không tải lại
    function nap() {
        var ul = document.getElementById("bctkDs");
        return pDS = fetch("/QuanLyDuAn/DanhSach?so=500", { method: "POST", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: "{}" })
            .then(function (r) { return r.json(); })
            .then(function (j) {
                if (!j || !j.IsSuccess) { ul.innerHTML = "<li class='bctk-trong'>" + E((j && j.Message) || "Không tải được danh sách dự án.") + "</li>"; return; }
                DS = (j.Data || []).map(function (x) { x.Id = String(x.Id).toLowerCase(); return x; });
                veDs();
                return DS;
            })
            .catch(function () { ul.innerHTML = "<li class='bctk-trong'>Lỗi tải danh sách dự án.</li>"; return []; });
    }
    window.SBBaoCaoTK = { cho: function () { if (!pDS) khoiTao(); return pDS || Promise.resolve([]); }, chon: function (id) { chonDuAn(String(id).toLowerCase()); } };

    /* 10/12 — widget dùng chung «Người báo cáo định kỳ» cho nơi khác (popup Phân công): SBBaoCaoCH.ve(host, duAnId, { thongBao })
       cùng lệnh DOC/LUU (/QuanLyDuAn/BaoCaoCauHinh — BE/SP tự kiểm chủ trì / ceo), không phụ thuộc màn Báo cáo & Thống kê. */
    function cssCH() {
        if (document.getElementById("sbbcCss")) return;
        var st = document.createElement("style"); st.id = "sbbcCss";
        st.textContent = ".sbbc{display:flex;flex-direction:column;gap:10px;font-size:13px}" +
            ".sbbc-tom{display:flex;gap:10px;align-items:center;justify-content:space-between;flex-wrap:wrap}" +
            ".sbbc-tom small,.sbbc-ghi{color:var(--font-color,#6b7280);font-size:12px}" +
            ".sbbc-nut{min-height:41px;min-width:max-content;padding:0 12px;border:1px solid var(--border-color,#e2e7ee);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--primary-color,#3166b3);font-size:13px}" +
            ".sbbc-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:var(--primary-color-contrast,#fff)}" +
            ".sbbc-nut:disabled{opacity:.6}" +
            ".sbbc-form{display:flex;flex-direction:column;gap:8px;padding-top:8px;border-top:1px dashed var(--border-color,#e2e7ee)}" +
            ".sbbc-form label{display:block;font-size:12px;color:var(--font-color,#6b7280);margin-bottom:4px}" +
            ".sbbc-form select,.sbbc-form input[type=number]{min-height:41px;width:100%;border:1px solid var(--border-color,#ced4da);border-radius:var(--sb-bo-o,8px);padding:0 8px}" +
            ".sbbc-2{display:grid;grid-template-columns:1fr 1fr;gap:8px}" +
            ".sbbc-chk{display:inline-flex !important;align-items:center;gap:6px;min-height:41px;margin:0}" +
            ".sbbc-hang{display:flex;gap:8px;flex-wrap:wrap}";
        document.head.appendChild(st);
    }
    function veCH(host, id, opt) {
        opt = opt || {}; cssCH();
        var bao = function (m, loi) { if (opt.thongBao) opt.thongBao(m, !!loi); else if (loi) alert(m); };
        host.innerHTML = "<div class='sbbc'><div class='sbbc-ghi'>Đang tải…</div></div>";
        cauHinh("DOC", { DuAnId: id }).then(function (j) {
            if (!j || !j.IsSuccess || !j.Data) { host.innerHTML = "<div class='sbbc'><div class='sbbc-ghi text-danger'>" + E((j && j.Message) || "Không tải được cấu hình báo cáo") + "</div></div>"; return; }
            var c = j.Data.CauHinh || {}, uv = j.Data.UngVien || [];
            var nguon = { PHANCONG: "được phân công", CHAMCONG: "quản lý chấm công", CHUTRI: "chủ trì" }[c.Nguon] || "";
            var tat = c.Bat === false || c.Bat === 0;
            host.innerHTML = "<div class='sbbc'><div class='sbbc-tom'><span><i class='fas fa-user-edit' aria-hidden='true'></i> <b>" + E(c.NguoiPhuTrachTen || "(chưa có người)") + "</b>" +
                (nguon ? " <small>(" + nguon + ")</small>" : "") + "<br><small>Nhắc " + (tat ? "<b style='color:var(--color-danger-text,#d9534f)'>đã tắt</b>" : (THU[String(c.ThuNhac || 6)] || "Thứ Sáu") + " " + (c.GioNhac != null ? c.GioNhac : 8) + "h hằng tuần, đến khi có báo cáo tuần") + "</small></span>" +
                (c.CoSua ? "<button type='button' class='sbbc-nut' data-bc-sua><i class='fas fa-cog' aria-hidden='true'></i> Cấu hình</button>" : "") + "</div>" +
                (c.CoSua ? "" : "<div class='sbbc-ghi'>Chỉ người chủ trì hoặc CEO đổi được người báo cáo.</div>") + "</div>";
            var sua = host.querySelector("[data-bc-sua]"); if (!sua) return;
            sua.addEventListener("click", function () {
                if (host.querySelector(".sbbc-form")) return;
                var o = "<option value=''>— Theo mặc định (quản lý chấm công → chủ trì) —</option>" +
                    uv.map(function (u) { var v = String(u.Id).toLowerCase(); return "<option value='" + E(v) + "'" + (c.NguoiBaoCaoId && String(c.NguoiBaoCaoId).toLowerCase() === v ? " selected" : "") + ">" + E(u.Ten) + " — " + E(u.Vai) + "</option>"; }).join("");
                var t = Object.keys(THU).map(function (k) { return "<option value='" + k + "'" + (String(c.ThuNhac || 6) === k ? " selected" : "") + ">" + THU[k] + "</option>"; }).join("");
                var f = document.createElement("div"); f.className = "sbbc-form";
                f.innerHTML = "<div><label>Người báo cáo</label><select data-nguoi>" + o + "</select></div>" +
                    "<div class='sbbc-2'><div><label>Ngày nhắc</label><select data-thu>" + t + "</select></div><div><label>Giờ</label><input type='number' min='0' max='23' data-gio value='" + (c.GioNhac != null ? c.GioNhac : 8) + "'></div></div>" +
                    "<label class='sbbc-chk'><input type='checkbox' data-bat" + (tat ? "" : " checked") + "> Bật nhắc định kỳ hằng tuần</label>" +
                    "<div class='sbbc-hang'><button type='button' class='sbbc-nut chinh' data-luu><i class='fas fa-save' aria-hidden='true'></i> Lưu</button><button type='button' class='sbbc-nut' data-huy>Huỷ</button></div>";
                host.querySelector(".sbbc").appendChild(f);
                f.querySelector("[data-huy]").addEventListener("click", function () { f.remove(); });
                f.addEventListener("keydown", function (e) { if (e.key === "Escape") { e.stopPropagation(); f.remove(); } });
                f.querySelector("[data-luu]").addEventListener("click", function () {
                    var b = this; b.disabled = true;
                    cauHinh("LUU", { DuAnId: id, NguoiBaoCaoId: f.querySelector("[data-nguoi]").value || null, ThuNhac: +f.querySelector("[data-thu]").value || 6,
                        GioNhac: gioNhac(f.querySelector("[data-gio]").value), Bat: f.querySelector("[data-bat]").checked ? 1 : 0 })
                        .then(function (r) {
                            b.disabled = false;
                            if (!r || !r.IsSuccess) { bao((r && r.Message) || "Không lưu được cấu hình.", true); return; }
                            bao("Đã lưu người báo cáo định kỳ"); veCH(host, id, opt); if (opt.sauLuu) opt.sauLuu();
                        }).catch(function () { b.disabled = false; bao("Lỗi kết nối khi lưu cấu hình.", true); });
                });
            });
        }).catch(function () { host.innerHTML = "<div class='sbbc'><div class='sbbc-ghi text-danger'>Lỗi kết nối khi tải cấu hình báo cáo</div></div>"; });
    }
    window.SBBaoCaoCH = { ve: veCH };

    function khoiTao() {
        if (da || !document.getElementById("bctkWrap")) return; da = true;
        css();
        document.getElementById("bctkTim").addEventListener("input", veDs);
        document.getElementById("bctkDangLam").addEventListener("change", veDs);
        document.getElementById("bctkDs").addEventListener("click", function (e) {
            var li = e.target.closest("li[data-id]"); if (li) chonDuAn(li.getAttribute("data-id"));
        });
        document.getElementById("bctkLon").addEventListener("click", moLon);
        nap();
    }

    if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", khoiTao); else khoiTao();
})();
