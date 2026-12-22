/* ===== SmartBee Mindmap – dữ liệu & nối chức năng ===== */
(function (w) {
    "use strict";
    var BE = (w.SBMM_BE || "http://localhost:7301/api/"); // endpoint demo (đổi sang route FE khi có BE thật)

    /* ---------- 1) Cây chức năng toàn hệ thống ---------- */
    // work:true -> node có thể tạo công việc / lập kế hoạch phân công. url -> truy cập chức năng.
    var SYS = {
        id: "root", title: "SmartBee", sub: "Hệ thống quản trị doanh nghiệp", icon: "fas fa-cube", color: "#2d3b55",
        children: [
            {
                id: "ns", title: "Quản lý nhân sự", icon: "fas fa-users", color: "#2f80ed", url: "/ThongTinNhanSu/Index", children: [
                    { id: "ns-tt", title: "Thông tin nhân sự", icon: "fas fa-id-card", color: "#2f80ed", url: "/ThongTinNhanSu/Index" },
                    { id: "ns-cc", title: "Chấm công", icon: "fas fa-fingerprint", color: "#2f80ed", url: "/ThongKeSoGioCong/Index" },
                    {
                        id: "ns-l", title: "Tiền lương", icon: "fas fa-wallet", color: "#1f9d55", url: "/BangLuong/Index", children: [
                            { id: "l-bl", title: "Bảng lương", icon: "fas fa-table-list", color: "#1f9d55", url: "/BangLuong/Index" },
                            { id: "l-pl", title: "Phiếu lương", icon: "fas fa-receipt", color: "#1f9d55", url: "/PhieuInLuong/Index" },
                            { id: "l-bh", title: "BHXH", icon: "fas fa-shield-heart", color: "#1f9d55", url: "/Luong/BaoHiem" },
                            { id: "l-cb", title: "Lương CB / Hệ số", icon: "fas fa-coins", color: "#1f9d55", url: "/Luong/LuongCoBan" },
                            { id: "l-pc", title: "Phụ cấp kỳ", icon: "fas fa-plus-minus", color: "#1f9d55", url: "/PhuCapKy/Index" },
                            { id: "l-ctv", title: "Cộng tác viên", icon: "fas fa-user-clock", color: "#1f9d55", url: "/Luong/LuongKhoan" },
                            { id: "l-tu", title: "Tạm ứng", icon: "fas fa-hand-holding-dollar", color: "#1f9d55", url: "/Luong/TamUng" }
                        ]
                    },
                    { id: "ns-np", title: "Nghỉ phép", icon: "fas fa-plane-departure", color: "#2f80ed", url: "/NghiPhep/Index" },
                    { id: "ns-wfh", title: "Làm việc tại nhà", icon: "fas fa-house-laptop", color: "#2f80ed", url: "/LamViecTaiNha/Index" }
                ]
            },
            {
                id: "da", title: "Quản lý dự án", icon: "fas fa-diagram-project", color: "#b7791f", url: "/QuanLyDuAn/Index", children: [
                    { id: "da-ds", title: "Danh sách dự án", icon: "fas fa-folder-tree", color: "#b7791f", url: "/QuanLyDuAn/Index" },
                    { id: "da-cv", title: "Quản lý công việc", icon: "fas fa-list-check", color: "#e67e22", url: "/QuanLyCongViec/Index", work: true },
                    { id: "da-hs", title: "Cây hồ sơ dự án", icon: "fas fa-sitemap", color: "#b7791f", url: "/CayHoSoDuAn/Index" },
                    { id: "da-vb", title: "Văn bản & luân chuyển", icon: "fas fa-file-signature", color: "#b7791f", url: "/QuanLyVanBanDen/Index" },
                    {
                        id: "da-cp", title: "Chi phí dự án", icon: "fas fa-money-bill-trend-up", color: "#c0392b", url: "/ChiPhiDuAn/Index", children: [
                            { id: "cp-kh", title: "Kế hoạch chi phí", icon: "fas fa-clipboard-list", color: "#c0392b", url: "/KeHoachChiPhi/Index" },
                            { id: "cp-tt", title: "Ghi nhận chi phí thực tế", icon: "fas fa-receipt", color: "#c0392b", url: "/GhiNhanChiPhiThucTeDuAn/Index" },
                            { id: "cp-tc", title: "Chi phí tự chi", icon: "fas fa-wallet", color: "#c0392b", url: "/ChiPhiDuAn/Index" }
                        ]
                    }
                ]
            },
            {
                id: "tc", title: "Tài chính", icon: "fas fa-coins", color: "#16a085", url: "/QuanLyChi/Index", children: [
                    { id: "tc-thu", title: "Quản lý thu", icon: "fas fa-arrow-down-long", color: "#16a085", url: "/QuanLyThu/Index" },
                    { id: "tc-chi", title: "Quản lý chi", icon: "fas fa-arrow-up-long", color: "#16a085", url: "/QuanLyChi/Index" },
                    { id: "tc-tu", title: "Tạm ứng", icon: "fas fa-hand-holding-dollar", color: "#16a085", url: "/QuanLyTamUng/Index" },
                    { id: "tc-dn", title: "Đề nghị thanh toán", icon: "fas fa-file-invoice-dollar", color: "#16a085", url: "/QuanLyDeNghiThanhToan/Index" }
                ]
            },
            { id: "ts", title: "Tài sản", icon: "fas fa-boxes-stacked", color: "#8e44ad", url: "/ThongTinTaiSan/Index" },
            {
                id: "tk", title: "Thống kê", icon: "fas fa-chart-column", color: "#2c3e50", url: "/ThongKeSoGioCong/Index", children: [
                    { id: "tk-gc", title: "Số giờ công", icon: "fas fa-clock", color: "#2c3e50", url: "/ThongKeSoGioCong/Index" },
                    { id: "tk-cc", title: "Chấm công theo giờ", icon: "fas fa-business-time", color: "#2c3e50", url: "/BangChamCongTheoGio/Index" }
                ]
            },
            {
                id: "ht", title: "Hệ thống & danh mục", icon: "fas fa-gear", color: "#7f8c8d", url: "/TaiKhoan/Index", children: [
                    { id: "ht-tk", title: "Tài khoản", icon: "fas fa-user-gear", color: "#7f8c8d", url: "/TaiKhoan/Index" },
                    { id: "ht-pq", title: "Nhóm quyền", icon: "fas fa-user-shield", color: "#7f8c8d", url: "/NhomQuyen/Index" },
                    { id: "ht-tb", title: "Thông báo", icon: "fas fa-bell", color: "#7f8c8d", url: "/ThongBao/Index" },
                    { id: "ht-dm", title: "Đơn vị / Phòng ban / Chức vụ", icon: "fas fa-building", color: "#7f8c8d", url: "/PhongBan/Index" }
                ]
            }
        ]
    };

    function go(url) { if (url) w.location.href = url; }
    function post(path, body) {
        return fetch(BE + path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body || {}) }).then(function (r) { return r.json(); });
    }

    /* ---------- 2) Khởi tạo sơ đồ CHỨC NĂNG ---------- */
    var sysApi = null, chiApi = null, chiProjects = [], chiSel = "";
    function initSys(sel) {
        if (!w.SBMindmap) return;
        sysApi = w.SBMindmap.create(sel, {
            title: "Sơ đồ chức năng hệ thống", subtitle: "toàn bộ nghiệp vụ",
            data: SYS,
            actionsFor: function (n) {
                var a = [];
                if (n.url) a.push({ key: "open", label: "Truy cập chức năng", icon: "fas fa-arrow-up-right-from-square" });
                if (n.work) { a.push({ sep: 1 }); a.push({ key: "task", label: "Tạo công việc mới", icon: "fas fa-plus", cls: "sbmm-menu__i--work" }); a.push({ key: "plan", label: "Lập kế hoạch phân công", icon: "fas fa-sitemap", cls: "sbmm-menu__i--work" }); }
                return a;
            },
            onAction: function (key, n) {
                if (key === "open") go(n.url);
                else if (key === "task") go("/QuanLyCongViec/Index");
                else if (key === "plan") go("/QuanLyCongViec/Index");
            }
        });
    }

    /* ---------- 3) Khởi tạo sơ đồ CHI PHÍ CHI ---------- */
    function buildChiData() {
        var root = { id: "cproot", title: "Chi phí chi", sub: (chiSel ? "1 dự án" : chiProjects.length + " dự án"), icon: "fas fa-money-bill-trend-up", color: "#c0392b", url: "/ChiPhiDuAn/Index", children: [] };
        chiProjects.forEach(function (p) {
            var tongTu = (p.TuChi || []).reduce(function (s, x) { return s + (x.soTien || 0); }, 0);
            var tongPh = (p.PhieuChi || []).reduce(function (s, x) { return s + (x.soTien || 0); }, 0);
            var proj = {
                id: "p_" + p.Id, _duanId: p.Id, _kind: "project", title: p.Ten || p.Ma, sub: p.Ma, icon: "fas fa-folder", color: "#b7791f",
                amount: tongTu + tongPh, work: true, url: "/ChiPhiDuAn/Index", children: []
            };
            var gTu = { id: "gtu_" + p.Id, _duanId: p.Id, _kind: "group-tuchi", title: "Chi phí tự chi", sub: (p.TuChi || []).length + " khoản", icon: "fas fa-wallet", color: "#c0392b", amount: tongTu, url: "/ChiPhiDuAn/Index", children: [] };
            (p.TuChi || []).forEach(function (c) {
                gTu.children.push({ id: "c_" + c.Id, _chiId: c.Id, _duanId: p.Id, _kind: "chi", title: c.noiDung || "Khoản chi", sub: (c.ngay ? c.ngay.substring(0, 10) : ""), amount: c.soTien, icon: "fas fa-circle-dollar-to-slot", color: "#e67e22", _editable: true });
            });
            proj.children.push(gTu);
            if ((p.PhieuChi || []).length) {
                var gPh = { id: "gph_" + p.Id, _duanId: p.Id, _kind: "group-phieu", title: "Phiếu chi tài chính", sub: p.PhieuChi.length + " phiếu", icon: "fas fa-file-invoice-dollar", color: "#16a085", amount: tongPh, url: "/QuanLyChi/Index", children: [] };
                p.PhieuChi.forEach(function (c) { gPh.children.push({ id: "ph_" + c.Id, title: c.noiDung || "Phiếu chi", sub: (c.ngay ? c.ngay.substring(0, 10) : ""), amount: c.soTien, icon: "fas fa-file-invoice", color: "#16a085", url: "/QuanLyChi/Index" }); });
                proj.children.push(gPh);
            }
            root.children.push(proj);
        });
        return root;
    }
    function reloadChi() {
        post("chiphi-mindmap", chiSel ? { DuAnId: chiSel } : {}).then(function (res) {
            chiProjects = (res && res.Result && res.Result.Projects) || [];
            if (!chiSel) populateSelector();
            if (chiApi) chiApi.setData(buildChiData());
        }).catch(function () { });
    }
    function populateSelector() {
        var slot = document.querySelector("#sbmmChi #sbmmSlot"); if (!slot) return;
        var opts = "<option value=''>Tất cả dự án (có chi phí)</option>";
        chiProjects.forEach(function (p) { opts += "<option value='" + p.Id + "'>" + w.SBMindmap.esc((p.Ma ? p.Ma + " · " : "") + (p.Ten || "")) + "</option>"; });
        slot.innerHTML = "<select class='sbmm__sel' id='sbmmChiSel'>" + opts + "</select>";
        document.getElementById("sbmmChiSel").addEventListener("change", function () { chiSel = this.value; reloadChi(); });
    }
    function initChi(sel) {
        if (!w.SBMindmap) return;
        chiApi = w.SBMindmap.create(sel, {
            title: "Sơ đồ quản lý chi phí chi", subtitle: "dự án / tất cả", editable: true,
            toolbar: [{ key: "import", label: "Import đối chiếu", icon: "fas fa-file-import", primary: true }, { key: "reload", label: "Tải lại", icon: "fas fa-sync-alt" }],
            data: { id: "cproot", title: "Chi phí chi", icon: "fas fa-money-bill-trend-up", color: "#c0392b", children: [] },
            onToolbar: function (k, api) { if (k === "reload") reloadChi(); else if (k === "import") openImportChiPhi(api); },
            actionsFor: function (n) {
                var a = [];
                if (n.url) a.push({ key: "open", label: "Truy cập chức năng", icon: "fas fa-arrow-up-right-from-square" });
                if (n._kind === "project") {
                    a.push({ sep: 1 });
                    a.push({ key: "addchi", label: "Thêm khoản chi", icon: "fas fa-plus", cls: "sbmm-menu__i--work" });
                    a.push({ key: "task", label: "Tạo công việc cho dự án", icon: "fas fa-list-check", cls: "sbmm-menu__i--work" });
                    a.push({ key: "plan", label: "Lập kế hoạch phân công", icon: "fas fa-sitemap", cls: "sbmm-menu__i--work" });
                } else if (n._kind === "group-tuchi") {
                    a.push({ sep: 1 }); a.push({ key: "addchi", label: "Thêm khoản chi", icon: "fas fa-plus", cls: "sbmm-menu__i--work" });
                } else if (n._editable) {
                    a.push({ sep: 1 });
                    a.push({ key: "editchi", label: "Sửa khoản chi", icon: "fas fa-pen" });
                    a.push({ key: "delchi", label: "Xoá khoản chi", icon: "fas fa-trash", cls: "sbmm-menu__i--danger" });
                }
                return a;
            },
            onAction: function (key, n, api) {
                if (key === "open") return go(n.url);
                if (key === "task") return go("/QuanLyCongViec/Index");
                if (key === "plan") return go("/QuanLyCongViec/Index");
                if (key === "addchi") return editChi(api, n._duanId, null);
                if (key === "editchi") return editChi(api, n._duanId, n);
                if (key === "delchi") return delChi(n);
            }
        });
        reloadChi();
    }
    function editChi(api, duanId, node) {
        var isNew = !node;
        var body =
            "<div class='sbmm-field'><label>Nội dung chi</label><input id='cfNoiDung' value='" + (node ? w.SBMindmap.esc(node.title) : "") + "' placeholder='VD: Chi lương CTV số hóa...'></div>" +
            "<div class='sbmm-field'><label>Số tiền (đ)</label><input id='cfSoTien' inputmode='numeric' value='" + (node && node.amount != null ? Number(node.amount).toLocaleString('vi-VN') : "") + "'></div>" +
            "<div class='sbmm-field'><label>Hình thức</label><select id='cfHt'><option value='2'>Chuyển khoản</option><option value='1'>Tiền mặt</option></select></div>" +
            "<div class='sbmm-field'><label>Ghi chú</label><textarea id='cfGhiChu'></textarea></div>";
        api.openModal(isNew ? "Thêm khoản chi" : "Sửa khoản chi", body, function (mk) {
            var payload = {
                Id: node ? node._chiId : null, DuAnId: duanId,
                NoiDungChi: mk.querySelector("#cfNoiDung").value || "Chi phí",
                SoTien: Number((mk.querySelector("#cfSoTien").value || "").replace(/[^\d]/g, "")) || 0,
                HinhThucThanhToan: mk.querySelector("#cfHt").value,
                GhiChu: mk.querySelector("#cfGhiChu").value || ""
            };
            post("chiphi-node-save", payload).then(function (r) {
                api.closeModal();
                if (typeof showSuccessNotify === "function") showSuccessNotify(isNew ? "Đã thêm khoản chi." : "Đã cập nhật khoản chi.");
                reloadChi();
            });
        }, isNew ? "Thêm" : "Lưu");
    }
    function delChi(node) {
        var ok = function () { post("chiphi-node-delete", { Id: node._chiId }).then(function () { if (typeof showSuccessNotify === "function") showSuccessNotify("Đã xoá khoản chi."); reloadChi(); }); };
        if (typeof confirmDialogYesNo === "function") confirmDialogYesNo("Xoá khoản chi <b>" + w.SBMindmap.esc(node.title) + "</b>?", "Xoá khoản chi", ok, "Xoá", "Huỷ");
        else if (confirm("Xoá khoản chi?")) ok();
    }

    // ===== IMPORT ĐỐI CHIẾU chi phí (tải mẫu CSV → upload → đối chiếu → nhập dòng mới) =====
    function escf(s) { return w.SBMindmap.esc(s); }
    function moneyf(n) { return w.SBMindmap.money(n); }
    function openImportChiPhi(api) {
        var opts = chiProjects.map(function (p) { return "<option value='" + p.Id + "'>" + escf((p.Ma ? p.Ma + " · " : "") + (p.Ten || "")) + "</option>"; }).join("");
        var body =
            "<div class='sbmm-field'><label>Dự án nhận chi phí</label><select id='ipDuAn'>" + opts + "</select></div>" +
            "<div class='sbmm-field'><label>Tệp đối chiếu (CSV: NoiDungChi, SoTien, NgayChi)</label>" +
            "<div style='display:flex;gap:8px;align-items:center'><input type='file' id='ipFile' accept='.csv,.txt' style='flex:1'>" +
            "<a href='javascript:void(0)' id='ipTpl' class='sbmm__btn'><i class='fas fa-download'></i> Tải file mẫu</a></div></div>" +
            "<div id='ipResult' style='margin-top:4px'></div>";
        api.openModal("Import đối chiếu chi phí", body, null);
        var mk = document.getElementById("sbmmMask"); if (!mk) return;
        if (chiSel) { var sel = mk.querySelector("#ipDuAn"); if (sel) sel.value = chiSel; }
        mk.querySelector("#ipTpl").addEventListener("click", downloadTemplate);
        mk.querySelector("#ipFile").addEventListener("change", function () {
            var f = this.files && this.files[0]; if (!f) return;
            var rd = new FileReader();
            rd.onload = function () { previewImport(mk, parseCSV(String(rd.result || ""))); };
            rd.readAsText(f);
        });
    }
    function downloadTemplate() {
        var csv = "NoiDungChi,SoTien,NgayChi\nChi phi in an ho so,1500000,2026-11-05\nThue thiet bi so hoa,8200000,2026-11-10\n";
        var blob = new Blob(["﻿" + csv], { type: "text/csv;charset=utf-8" });
        var a = document.createElement("a"); a.href = URL.createObjectURL(blob); a.download = "mau-import-chi-phi.csv";
        document.body.appendChild(a); a.click(); a.remove();
    }
    function splitCsvLine(line) {
        var out = [], cur = "", q = false;
        for (var i = 0; i < line.length; i++) {
            var ch = line[i];
            if (ch === '"') { if (q && line[i + 1] === '"') { cur += '"'; i++; } else q = !q; }
            else if (ch === "," && !q) { out.push(cur); cur = ""; }
            else cur += ch;
        }
        out.push(cur); return out;
    }
    function parseCSV(text) {
        var lines = text.replace(/\r/g, "").split("\n").filter(function (l) { return l.trim(); });
        if (!lines.length) return [];
        var start = /noidung|sotien|nội dung|số tiền/i.test(lines[0]) ? 1 : 0;
        var rows = [];
        for (var i = start; i < lines.length; i++) {
            var c = splitCsvLine(lines[i]);
            if (!(c[0] || "").trim()) continue;
            rows.push({ noiDung: (c[0] || "").trim(), soTien: (c[1] || "").trim(), ngay: (c[2] || "").trim() || null });
        }
        return rows;
    }
    function previewImport(mk, rows) {
        var res = mk.querySelector("#ipResult");
        if (!rows.length) { res.innerHTML = "<div style='color:var(--color-danger-text, #c0392b);font-size:13px'>Không đọc được dòng dữ liệu nào trong tệp.</div>"; return; }
        var duAn = mk.querySelector("#ipDuAn").value;
        res.innerHTML = "<div style='color:#8a93a3;font-size:13px'>Đang đối chiếu " + rows.length + " dòng…</div>";
        post("chiphi-import-preview", { DuAnId: duAn, Rows: rows }).then(function (r) {
            var d2 = (r && r.Result) || {}, rr = d2.Rows || [], tg = d2.Tong || {};
            var badge = function (s) { return s === "moi" ? "<span style='color:var(--color-success-text, #1f9d55);font-weight:700'>Mới</span>" : s === "trung" ? "<span style='color:#8a93a3'>Trùng</span>" : "<span style='color:var(--color-warning-text, #e67e22);font-weight:700'>Khác</span>"; };
            var html = "<div style='margin:6px 0;font-size:13px'><b>" + (tg.tong || 0) + "</b> dòng · <span style='color:var(--color-success-text, #1f9d55)'>Mới " + (tg.moi || 0) + "</span> · Trùng " + (tg.trung || 0) + " · <span style='color:var(--color-warning-text, #e67e22)'>Khác " + (tg.khac || 0) + "</span></div>" +
                "<div style='max-height:34vh;overflow:auto;border:1px solid var(--border-color, #eef0f4);border-radius:8px'>";
            rr.forEach(function (x) {
                html += "<div style='display:flex;gap:8px;padding:6px 10px;border-bottom:1px solid #f4f6f9;font-size:13px'><span style='flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap'>" + escf(x.noiDung) + "</span><span style='min-width:96px;text-align:right'>" + moneyf(x.soTien) + " đ</span><span style='min-width:44px;text-align:right'>" + badge(x.status) + "</span></div>";
            });
            html += "</div><div style='margin-top:10px;text-align:right'><button class='sbmm__btn sbmm__btn--p' id='ipApply'" + ((tg.moi || 0) ? "" : " disabled style='opacity:.5'") + "><i class='fas fa-check'></i> Nhập " + (tg.moi || 0) + " dòng mới</button></div>";
            res.innerHTML = html;
            var ap = res.querySelector("#ipApply");
            if (ap && (tg.moi || 0)) ap.addEventListener("click", function () {
                ap.disabled = true; ap.innerHTML = "Đang nhập…";
                post("chiphi-import-apply", { DuAnId: duAn, Rows: rr }).then(function (r2) {
                    var ins = (r2 && r2.Result && r2.Result.Inserted) || 0;
                    if (typeof showSuccessNotify === "function") showSuccessNotify("Đã nhập " + ins + " dòng chi phí mới (đối chiếu).");
                    if (chiApi) chiApi.closeModal();
                    reloadChi();
                });
            });
        });
    }

    w.SBMindmapApp = {
        initSys: initSys, initChi: initChi,
        ensure: function () { // gọi khi mở tab, khởi tạo 1 lần
            if (!sysApi && document.querySelector("#sbmmSys")) initSys("#sbmmSys");
            if (!chiApi && document.querySelector("#sbmmChi")) initChi("#sbmmChi");
            if (sysApi) sysApi.fit(); if (chiApi) chiApi.fit();
        }
    };
})(window);
