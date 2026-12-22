/* =====================================================================================================================
   06/12/2026 — Cấu hình hệ thống › tab «Sơ đồ phân quyền»: sơ đồ tư duy phân quyền chức năng toàn bộ người dùng.
   Vai trò → tài khoản → chức năng (SYS_MENU) → quyền Xem/Thêm/Sửa/Xoá/Duyệt/Thống kê (PHANQUYEN)
   + quyền phân hệ dùng chung (MODELS.COMMON.PhanHeQuyen, header X-SB-PH) + uỷ quyền «làm thay» (HT_UYQUYEN*) + cờ ADMIN_LA_CEO (fn_HT_LaCeo).
   Dữ liệu: POST /CauHinhHeThong/SoDoQuyen → BE api/cauhinhhethong/sodo-quyen → dbo.sp_HT_PhanQuyen_SoDo (chỉ đọc).
   Dùng engine SBMindmap (sb-mindmap.js/.css). Lọc: góc nhìn · vai trò · người · phân hệ. Bấm node → menu mở màn phân quyền tương ứng.
   06/12/2026 khuya (chủ dự án «cho hiện node những ai trong các quyền, cho phép cập nhật bổ sung người vào hoặc bỏ ra»):
   tên người hiện ngay trên ô quyền / vai trò; người có Cập nhật trang Vai trò (SuaVaiTro) thêm / bỏ người — quyền gắn theo vai trò nên
   thêm = gán vai trò, bỏ = chuyển sang vai trò khác (POST /VaiTro/TraCuu/ganvaitro → dbo.sp_HT_PhanQuyen_GanVaiTro, nhật ký chép quyền,
   phục hồi theo lô bằng /VaiTro/TraCuu/chepquyen-phuchoi).
   07/12/2026 (chủ dự án «phân quyền cho từng cá nhân: thao tác chỉ được phép những quyền nào dù đã có trong nhóm quyền»; «chỉ có admin
   hoặc ceo mặc định được thực hiện thao tác phân quyền này»): QUYỀN RIÊNG (THU HẸP) — bấm ô người › «Quyền riêng (thu hẹp)…» (chỉ ceo/admin,
   SuaQuyenRieng) → bỏ tick thao tác theo từng chức năng + lý do + lịch sử/phục hồi theo lần. Ô chức năng bị thu hẹp tô đỏ «thu hẹp».
   POST /VaiTro/TraCuu/quyenrieng | quyenrieng-luu | quyenrieng-phuchoi → dbo.sp_HT_QuyenRieng_* (DOCUMENTS/HeThong/quyen_rieng_canhan_07-12.sql).
   ===================================================================================================================== */
(function (w, $) {
    "use strict";
    if (!$) return;
    var E = function (v) { return (w.kendo ? kendo.htmlEncode : String)(v == null ? "" : String(v)); };
    var chuan = function (t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d"); };
    var QUYEN = [[1, "Xem", "X"], [2, "Thêm", "T"], [4, "Sửa", "S"], [8, "Xoá", "Xo"], [16, "Duyệt", "D"], [32, "Thống kê", "TK"]];
    var TEN_PH = { ketoan: "Kế toán", luong: "Lương", taisan: "Tài sản", nhansu: "Nhân sự", chamcong: "Chấm công", congviec: "Công việc", duan: "Dự án" };
    var ICON_PH = { ketoan: "fas fa-calculator", luong: "fas fa-money-check-alt", taisan: "fas fa-boxes", nhansu: "fas fa-users", chamcong: "fas fa-user-clock", congviec: "fas fa-tasks", duan: "fas fa-project-diagram" };
    var MAU = ["#2563eb", "#b7791f", "#0f766e", "#7c3aed", "#c2410c", "#be185d", "#15803d", "#4b5563", "#0369a1", "#a16207"];
    function nhan(ma) { return QUYEN.filter(function (q) { return ma & q[0]; }).map(function (q) { return q[2]; }).join(" ") || "—"; }
    function nhanDai(ma) { return QUYEN.filter(function (q) { return ma & q[0]; }).map(function (q) { return q[1]; }).join(", ") || "không có thao tác"; }
    // 07/12: ceo / admin (luôn) + tài khoản như CEO = toàn quyền mặc định, không thu hẹp (như dbo.fn_HT_QuyenRieng_MienTru)
    // 07/12 lượt 4: chỉ admin toàn quyền (ceo theo vai trò «Điều hành (CEO)» ± riêng) — LaCeo từ SP = fn_HT_QuyenRieng_MienTru
    function mienTru(t) { return !!t && (t.LaCeo == 1 || /^admin$/i.test(String(t.UserName || "").trim())); }
    // ô thao tác: đủ 6 thao tác; vai trò không cho → mờ; khoa = chỉ xem
    function oThaoTac(i, vt, moi, khoa) {
        return QUYEN.map(function (q) {
            var co = vt & q[0], dc = co && !(moi & q[0]), tat = khoa || !co || (q[0] !== 1 && (moi & 1));
            return "<label class='sdq-qr__o" + (co ? "" : " sdq-qr__o--khong") + "' title='" + E(q[1] + (co ? "" : " — vai trò không cho")) + "'><input type='checkbox' data-i='" + i + "' data-b='" + q[0] + "'" + (dc || (khoa && co) ? " checked" : "") + (tat ? " disabled" : "") + "><span>" + q[2] + "</span></label>";
        }).join("");
    }
    function ngay(v) { if (!v) return ""; var d = w.kendo ? kendo.parseDate(v) : new Date(v); return d ? (w.kendo ? kendo.toString(d, "dd/MM/yyyy") : d.toLocaleDateString("vi-VN")) : ""; }
    function napThuVien(xong) {
        if (!document.querySelector("link[href*='sb-mindmap.css']")) $("<link rel='stylesheet' href='/css/sb-mindmap.css?v=0712rs'>").appendTo("head");
        if (w.SBMindmap) return xong();
        $.ajax({ url: "/js/sb-mindmap.js?v=0612keo3", dataType: "script", cache: true }).done(function () { xong(); }).fail(function () { xong("Không nạp được thư viện sơ đồ tư duy."); });
    }

    function mount($o) {
        var D = null, mm = null, sua = false, suaQr = false, truoc = null, loc = { goc: "vaitro", vt: "", tk: "", ph: "" };
        try { var luu = JSON.parse(localStorage.getItem("sdq:loc") || "null"); if (luu && luu.goc) loc.goc = luu.goc; } catch (e) { }
        $o.html(
            "<div class='sdq'>" +
            "<div class='sdq-dau'>" +
            "<div class='sdq-loc'>" +
            "<label><span>Góc nhìn</span><select class='form-control' data-l='goc'><option value='vaitro'>Theo vai trò</option><option value='nguoi'>Theo người</option><option value='chucnang'>Theo chức năng</option></select></label>" +
            "<label><span>Vai trò</span><select class='form-control' data-l='vt'><option value=''>Tất cả vai trò</option></select></label>" +
            "<label><span>Người</span><select class='form-control' data-l='tk'><option value=''>Tất cả người dùng</option></select></label>" +
            "<label><span>Phân hệ</span><select class='form-control' data-l='ph'><option value=''>Tất cả phân hệ</option></select></label>" +
            "</div>" +
            "<div class='sdq-nut'>" +
            "<a class='btn btn-light border' href='/VaiTro' title='Mở màn Vai trò & phân quyền'><i class='fas fa-user-shield mr-1' aria-hidden='true'></i>Vai trò</a>" +
            "<a class='btn btn-light border' href='/VaiTro#theo-bang' title='Bảng quyền theo người'><i class='fas fa-table mr-1' aria-hidden='true'></i>Bảng quyền</a>" +
            "<a class='btn btn-light border' href='/TaiKhoan/UyQuyen' title='Uỷ quyền tài khoản'><i class='fas fa-people-arrows mr-1' aria-hidden='true'></i>Uỷ quyền</a>" +
            "<button type='button' class='btn btn-light border' data-v='rasoat' title='Phát hiện vai trò trùng lắp, dòng quyền lỗi — sửa + phục hồi'><i class='fas fa-clone mr-1' aria-hidden='true'></i>Rà soát vai trò</button>" +
            "<button type='button' class='btn btn-light border' data-v='tai' title='Tải lại dữ liệu phân quyền'><i class='fas fa-sync-alt mr-1' aria-hidden='true'></i>Tải lại</button>" +
            "</div></div>" +
            "<div class='sdq-tom' data-k='tom'></div>" +
            "<div class='sdq-mm' data-k='mm' data-fit-fill><p class='ln-trong'>Đang đọc phân quyền...</p></div>" +
            "</div>");
        var el = function (k) { return $o.find("[data-k='" + k + "']"); }, sel = function (k) { return $o.find("[data-l='" + k + "']"); };
        sel("goc").val(loc.goc);

        function tai() {
            el("mm").html("<p class='ln-trong'>Đang đọc phân quyền...</p>");
            $.ajax({ url: "/CauHinhHeThong/SoDoQuyen", type: "POST", dataType: "json", global: false }).done(function (r) {
                if (!r || !r.IsSuccess || !r.Data) { el("mm").html("<p class='ln-trong'>" + E((r && r.Message) || "Không đọc được phân quyền.") + "</p>"); return; }
                sua = !!r.SuaVaiTro; suaQr = !!r.SuaQuyenRieng; chuanBi(r.Data); veLoc(); ve();
            }).fail(function () { el("mm").html("<p class='ln-trong'>Không kết nối được máy chủ.</p>"); });
        }
        function taiLai() {   // sau khi thêm/bỏ người: đọc lại, giữ sơ đồ đang mở (vị trí, nhánh đang mở do engine giữ theo id)
            $.ajax({ url: "/CauHinhHeThong/SoDoQuyen", type: "POST", dataType: "json", global: false }).done(function (r) {
                if (r && r.IsSuccess && r.Data) { sua = !!r.SuaVaiTro; suaQr = !!r.SuaQuyenRieng; chuanBi(r.Data); veLoc(); ve(true); }
            });
        }

        /* ---------- chuẩn hoá dữ liệu ---------- */
        function chuanBi(d) {
            var s = d.SoDo || {}; D = { tong: s.Tong || {}, vt: s.VaiTro || [], tk: s.TaiKhoan || [], q: s.Quyen || [], cn: s.ChucNang || [], uq: s.UyQuyen || [], ph: d.PhanHe || [] };
            D.vtId = {}; D.vt.forEach(function (v, i) { v.mau = MAU[i % MAU.length]; D.vtId[String(v.Id).toLowerCase()] = v; });
            D.tkId = {}; D.tk.forEach(function (t) { D.tkId[String(t.Id).toLowerCase()] = t; t.vtKey = t.VaiTroId ? String(t.VaiTroId).toLowerCase() : ""; });
            D.cnTen = {}; D.cn.forEach(function (c) { D.cnTen[String(c.ControllerName).toLowerCase()] = c; });
            // 07/12: quyền riêng (thu hẹp) theo người: D.qr[tk][controller] = bit bị bỏ
            D.qr = {}; (s.QuyenRieng || []).forEach(function (x) { var k = String(x.TaiKhoanId).toLowerCase(); (D.qr[k] = D.qr[k] || {})[String(x.ControllerName).toLowerCase()] = x.MaBo; });
            D.qrSo = function (tkId) { return Object.keys(D.qr[String(tkId || "").toLowerCase()] || {}).length; };
            D.qVt = {}; D.q.forEach(function (q) { var k = String(q.VaiTroId).toLowerCase(); (D.qVt[k] = D.qVt[k] || []).push({ cn: String(q.ControllerName).toLowerCase(), ma: q.Ma }); });
            // phân hệ của từng controller (như MODELS.COMMON.PhanHeQuyen.ControllerXetQuyen)
            D.phCua = function (cn) {
                var ten = cn.replace(/controller$/, ""); return D.ph.filter(function (p) { return (p.Ten || []).indexOf(ten) >= 0 || (p.TienTo || []).some(function (t) { return ten.indexOf(t) === 0; }) || String(p.Goc).toLowerCase() === cn; }).map(function (p) { return p.Ma; });
            };
        }
        function tenCn(cn) { var c = D.cnTen[cn]; return c ? c.TenGoi : cn.replace(/controller$/, ""); }
        function nhomCn(cn) { var c = D.cnTen[cn]; return c ? (c.NhomCha ? c.NhomCha + " › " : "") + (c.NhomQuyen || "Khác") : "(ngoài menu)"; }
        function urlCn(cn) { var c = D.cnTen[cn]; return c && c.Controller && !/controller$/.test(c.Controller) ? "/" + c.Controller + "/" + (c.Action || "index") : ""; }
        function hopPh(cn) { return !loc.ph || (loc.ph === "_ngoai" ? !D.phCua(cn).length : D.phCua(cn).indexOf(loc.ph) >= 0); }
        function tenNguoi(id) { var t = D.tkId[String(id || "").toLowerCase()]; return t ? (t.HoTen || t.UserName) + " (" + t.UserName + ")" : "(tài khoản không còn hoạt động)"; }

        function veLoc() {
            sel("vt").html("<option value=''>Tất cả vai trò (" + D.vt.length + ")</option>" + D.vt.map(function (v) { return "<option value='" + String(v.Id).toLowerCase() + "'>" + E(v.TenGoi) + " · " + v.SoTaiKhoan + " người</option>"; }).join(""));
            sel("tk").html("<option value=''>Tất cả người dùng (" + D.tk.length + ")</option>" + D.tk.map(function (t) { return "<option value='" + String(t.Id).toLowerCase() + "'>" + E((t.HoTen || t.UserName) + " — " + t.UserName) + "</option>"; }).join(""));
            sel("ph").html("<option value=''>Tất cả phân hệ</option>" + D.ph.map(function (p) { return "<option value='" + E(p.Ma) + "'>" + E(TEN_PH[p.Ma] || p.Ma) + "</option>"; }).join("") + "<option value='_ngoai'>Ngoài phân hệ</option>");
            sel("vt").val(loc.vt); sel("tk").val(loc.tk); sel("ph").val(loc.ph);
            var t = D.tong, bat = t.AdminLaCeo == 1;
            el("tom").html([
                ["fas fa-user-tag", (t.SoVaiTro || 0) + " vai trò"], ["fas fa-users", (t.SoTaiKhoan || 0) + " tài khoản" + (t.ChuaCoVaiTro ? " · " + t.ChuaCoVaiTro + " chưa có vai trò" : "")],
                ["fas fa-th-list", (t.SoChucNang || 0) + " chức năng"], ["fas fa-people-arrows", (t.SoUyQuyen || 0) + " uỷ quyền hiệu lực"],
                ["fas fa-crown", "admin như CEO: " + (bat ? "BẬT" : "TẮT"), bat ? "warn" : ""]
            ].map(function (x) { return "<span class='sdq-chip' data-t='" + (x[2] || "") + "'><i class='" + x[0] + "' aria-hidden='true'></i>" + E(x[1]) + "</span>"; }).join("") +
                "<span class='sdq-chu'>" + QUYEN.map(function (q) { return "<b>" + q[2] + "</b> " + q[1]; }).join(" · ") + "</span>");
        }

        /* ---------- dựng cây ---------- */
        // 06/12/2026 (chủ dự án «gắn thêm người có trong quyền đó»): người có quyền = tài khoản hoạt động mang vai trò đó (lọc «Người» nếu có)
        function tenNgan(l) { var n = l.slice(0, 3).map(function (x) { return x.title; }).join(", "); return n + (l.length > 3 ? " +" + (l.length - 3) : ""); }
        function nguoiVt(vtKey, idTien) { return D.tk.filter(function (t) { return t.vtKey === vtKey && (!loc.tk || String(t.Id).toLowerCase() === loc.tk); }).map(function (t) { return nodeNguoi(t, idTien); }); }
        function nodeCn(cn, ma, idTien, vtKey, bo) {
            var ph = D.phCua(cn), ng = vtKey ? nguoiVt(vtKey, idTien + "_" + cn) : null;
            var n = { id: idTien + "_" + cn, title: tenCn(cn), badge: nhan(ma), sub: (ph.length ? "Phân hệ " + ph.map(function (p) { return TEN_PH[p] || p; }).join(", ") : nhomCn(cn)) + (ng ? " · " + (ng.length ? ng.length + " người: " + tenNgan(ng) : "chưa ai") : ""), icon: "fas fa-key", color: "#64748b", _k: "cn", _cn: cn, _ma: ma, _vtThem: vtKey || "" };
            if (bo & ma) {   // 07/12: thu hẹp riêng của người đang xem
                var con = (bo & 1) ? 0 : (ma & ~bo);
                n.badge = "thu hẹp · " + (con ? nhan(con) : "không"); n.color = "#dc2626"; n.icon = "fas fa-user-lock";
                 n.sub = "Hạn chế riêng — đè quyền nhóm: vai trò cho " + nhan(ma) + " · bỏ " + nhanDai((bo & 1) ? ma : (bo & ma)) + " · " + n.sub;
            }
            if (ng && ng.length) n.children = ng;
            return n;
        }
        function nhomTheo(list, idTien, vtKey) {   // chức năng → nhánh theo nhóm quyền (vtKey: gắn người có quyền dưới từng chức năng)
            var g = {}, thu = [];
            list.forEach(function (x) { var n = nhomCn(x.cn); if (!g[n]) { g[n] = []; thu.push(n); } g[n].push(x); });
            if (thu.length === 1) return g[thu[0]].map(function (x) { return nodeCn(x.cn, x.ma, idTien, vtKey, x.bo); });
            return thu.map(function (n, i) { var hep = g[n].filter(function (x) { return x.bo & x.ma; }).length; return { id: idTien + "_g" + i, title: n, sub: g[n].length + " chức năng" + (hep ? " · " + hep + " thu hẹp riêng" : ""), icon: "fas fa-folder", color: hep ? "#dc2626" : "#94a3b8", _k: "nhom", children: g[n].map(function (x) { return nodeCn(x.cn, x.ma, idTien + "_g" + i, vtKey, x.bo); }) }; });
        }
        function quyenVt(vtKey) { return (D.qVt[vtKey] || []).filter(function (x) { return hopPh(x.cn); }).sort(function (a, b) { return chuan(tenCn(a.cn)) < chuan(tenCn(b.cn)) ? -1 : 1; }); }
        function nodeNguoi(t, idTien) {
            var hep = mienTru(t) ? 0 : D.qrSo(t.Id);
            return { id: idTien + "_u" + t.Id, title: t.HoTen || t.UserName, sub: t.UserName + (t.PhongBan ? " · " + t.PhongBan : "") + (hep ? " · thu hẹp riêng " + hep + " chức năng" : ""), badge: t.LaCeo == 1 ? "như CEO" : hep ? "thu hẹp " + hep : "", icon: t.LaCeo == 1 ? "fas fa-crown" : "fas fa-user", color: t.LaCeo == 1 ? "#b7791f" : "#475569", _k: "tk", _tk: t };
        }
        function nhanhUyQuyen(loai, idTk) {
            var l = D.uq.filter(function (u) { return !idTk || String(loai === "nhan" ? u.NguoiNhanId : u.NguoiUyQuyenId).toLowerCase() === idTk; });
            if (!l.length) return null;
            return l.map(function (u) {
                var pv = u.ToanBo ? "Toàn bộ quyền" + (u.ChoLamThay ? " · được làm thay" : "") : (u.SoPhamVi || 0) + " màn: " + String(u.PhamVi || "").split(",").filter(Boolean).slice(0, 4).map(function (c) { return tenCn(c.toLowerCase()); }).join(", ") + ((u.SoPhamVi || 0) > 4 ? "…" : "");
                var tieuDe = !idTk ? tenNguoi(u.NguoiUyQuyenId) + " → " + tenNguoi(u.NguoiNhanId) : loai === "nhan" ? "Từ " + tenNguoi(u.NguoiUyQuyenId) : "Cho " + tenNguoi(u.NguoiNhanId);
                return { id: "uq_" + loai + u.Id, title: tieuDe, sub: pv + " · " + ngay(u.TuNgay) + " → " + (u.DenNgay ? ngay(u.DenNgay) : "không thời hạn"), badge: u.ChoLamThay ? "làm thay" : "", icon: "fas fa-people-arrows", color: "#7c3aed", _k: "uq" };
            });
        }
        function nhanhPhanHe(idTien, chiPh) {
            return D.ph.filter(function (p) { return (!loc.ph || loc.ph === p.Ma) && (!chiPh || chiPh.indexOf(p.Ma) >= 0); }).map(function (p) {
                var goc = String(p.Goc).toLowerCase(), thanh = (p.Ten || []).map(function (t) { return t + "controller"; }).filter(function (c) { return c !== goc; });
                var nguoi = D.vt.filter(function (v) { return (D.qVt[String(v.Id).toLowerCase()] || []).some(function (x) { return x.cn === goc && (x.ma & 1); }); });
                return {
                    id: idTien + "_ph" + p.Ma, title: "Phân hệ " + (TEN_PH[p.Ma] || p.Ma), sub: "Xét quyền theo «" + tenCn(goc) + "» · X-SB-PH: " + p.Ma, icon: ICON_PH[p.Ma] || "fas fa-th-large", color: "#0f766e", _k: "ph", _ph: p.Ma, _cn: goc,
                    children: [
                        { id: idTien + "_ph" + p.Ma + "_vt", title: "Vai trò & người có quyền gốc", sub: nguoi.length ? nguoi.map(function (v) { return v.TenGoi; }).join(", ") : "chưa vai trò nào", icon: "fas fa-user-tag", color: "#0f766e", _k: "nhom",
                          children: nguoi.map(function (v) { var vk = String(v.Id).toLowerCase(), ng = nguoiVt(vk, idTien + "_ph" + p.Ma + "_" + vk); return { id: idTien + "_ph" + p.Ma + "_v" + vk, title: v.TenGoi, sub: ng.length ? ng.length + " người: " + tenNgan(ng) : "chưa ai", icon: "fas fa-user-tag", color: v.mau, _k: "vt", _vt: v, children: ng }; }) },
                        { id: idTien + "_ph" + p.Ma + "_cn", title: "Chức năng bên trong", sub: thanh.length + " màn" + ((p.TienTo || []).length ? " + tiền tố " + p.TienTo.join(", ") : ""), icon: "fas fa-layer-group", color: "#0f766e", _k: "nhom",
                          children: thanh.map(function (c) { return { id: idTien + "_ph" + p.Ma + "_" + c, title: tenCn(c), sub: D.cnTen[c] ? nhomCn(c) : c, icon: "fas fa-angle-right", color: "#5eead4", _k: "cn", _cn: c, _ma: 0 }; }) }
                    ]
                };
            });
        }
        function nhanhDacQuyen(chiTk) {
            var bat = D.tong.AdminLaCeo == 1, ceo = D.tk.filter(function (t) { return t.LaCeo == 1 && (!chiTk || t === chiTk); });
            return {
                id: "dq", title: "Đặc quyền CEO", sub: "dbo.fn_HT_LaCeo · cờ ADMIN_LA_CEO " + (bat ? "BẬT" : "TẮT"), icon: "fas fa-crown", color: "#b7791f", _k: "dq",
                children: [
                    { id: "dq_ceo", title: "ceo: luôn toàn quyền trong SP", sub: "duyệt cuối, mở khoá, xem mọi dữ liệu", icon: "fas fa-user-tie", color: "#b7791f", _k: "dq" },
                    { id: "dq_admin", title: "admin: " + (bat ? "như CEO (cờ đang bật)" : "tách khỏi CEO (cờ đang tắt)"), sub: "Sửa ở Cấu hình chung › ADMIN_LA_CEO", icon: "fas fa-user-cog", color: bat ? "#c2410c" : "#64748b", _k: "dq" }
                ].concat(ceo.map(function (t) { return nodeNguoi(t, "dq"); }))
            };
        }

        function cayVaiTro() {
            var vtList = D.vt.filter(function (v) { return !loc.vt || String(v.Id).toLowerCase() === loc.vt; });
            var tkLoc = function (t) { return !loc.tk || String(t.Id).toLowerCase() === loc.tk; };
            var con = vtList.map(function (v) {
                var k = String(v.Id).toLowerCase(), tk = D.tk.filter(function (t) { return t.vtKey === k && tkLoc(t); }), q = quyenVt(k), nTk = tk.map(function (t) { return { title: t.HoTen || t.UserName }; });
                if (loc.tk && !tk.length) return null;
                return {
                    id: "vt_" + k, title: v.TenGoi, sub: (tk.length ? tk.length + " người: " + tenNgan(nTk) : "chưa ai") + " · " + q.length + " chức năng", badge: v.IsActived ? "" : "ngừng dùng", icon: "fas fa-user-tag", color: v.mau, _k: "vt", _vt: v,
                    children: [
                        { id: "vt_" + k + "_tk", title: "Người dùng", sub: tk.length ? tk.length + " tài khoản: " + tenNgan(nTk) : "chưa ai", icon: "fas fa-users", color: v.mau, _k: "nhom", _vtThem: k, children: tk.map(function (t) { return nodeNguoi(t, "vt_" + k); }) },
                        { id: "vt_" + k + "_cn", title: "Chức năng & quyền", sub: q.length + " chức năng", icon: "fas fa-key", color: v.mau, _k: "nhom", children: nhomTheo(q, "vt_" + k, k) }
                    ]
                };
            }).filter(Boolean);
            var mo = D.tk.filter(function (t) { return (!t.vtKey || !D.vtId[t.vtKey]) && tkLoc(t); });
            if (mo.length && !loc.vt) con.push({ id: "vt_khong", title: "Chưa có / vai trò đã xoá", sub: mo.length + " tài khoản — không có quyền menu", icon: "fas fa-user-slash", color: "#dc2626", _k: "nhom", children: mo.map(function (t) { return nodeNguoi(t, "vt_khong"); }) });
            var goc = { id: "root", title: "Phân quyền SmartBee", sub: vtList.length + " vai trò · " + D.tk.filter(tkLoc).length + " người", icon: "fas fa-shield-alt", color: "#2d3b55", _k: "root",
                children: [{ id: "n_vt", title: "Vai trò → người → chức năng", sub: "PHANQUYEN theo vai trò", icon: "fas fa-sitemap", color: "#2563eb", _k: "nhom", children: con }] };
            if (!loc.vt && !loc.tk) {
                goc.children.push({ id: "n_ph", title: "Quyền phân hệ dùng chung", sub: "PhanHeQuyen · header X-SB-PH", icon: "fas fa-th-large", color: "#0f766e", _k: "nhom", children: nhanhPhanHe("n") });
                goc.children.push({ id: "n_uq", title: "Uỷ quyền «làm thay»", sub: D.uq.length + " uỷ quyền đang hiệu lực", icon: "fas fa-people-arrows", color: "#7c3aed", _k: "uqgoc", children: nhanhUyQuyen("", "") || [{ id: "uq_0", title: "Chưa có uỷ quyền đang hiệu lực", sub: "Tạo ở Hệ thống › Uỷ quyền", icon: "fas fa-info-circle", color: "#94a3b8", _k: "uqgoc" }] });
                goc.children.push(nhanhDacQuyen());
            }
            return goc;
        }
        function cayNguoi() {
            var t = D.tkId[loc.tk];
            if (!t) return { id: "root", title: "Chọn một người ở ô «Người»", sub: "để xem toàn bộ quyền của người đó", icon: "fas fa-user", color: "#2d3b55", _k: "root", children: D.tk.filter(function (x) { return !loc.vt || x.vtKey === loc.vt; }).slice(0, 400).map(function (x) { return nodeNguoi(x, "ds"); }) };
            var qrT = mienTru(t) ? {} : (D.qr[String(t.Id).toLowerCase()] || {});
            var v = D.vtId[t.vtKey], q = v ? quyenVt(t.vtKey).map(function (x) { return { cn: x.cn, ma: x.ma, bo: qrT[x.cn] || 0 }; }) : [], con = [];
            var soHep = q.filter(function (x) { return x.bo & x.ma; }).length;
            con.push({ id: "p_vt", title: v ? "Vai trò: " + v.TenGoi : "Chưa có vai trò", sub: q.length + " chức năng" + (soHep ? " · " + soHep + " thu hẹp riêng" : "") + (loc.ph ? " (lọc phân hệ)" : ""), icon: "fas fa-user-tag", color: v ? v.mau : "#dc2626", _k: v ? "vt" : "nhom", _vt: v, children: nhomTheo(q, "p") });
            var phCo = D.ph.filter(function (p) { return q.some(function (x) { return x.cn === String(p.Goc).toLowerCase() && (x.ma & 1); }); }).map(function (p) { return p.Ma; });
            if (phCo.length) con.push({ id: "p_ph", title: "Phân hệ được mở", sub: phCo.length + " phân hệ — mọi chức năng bên trong theo quyền gốc", icon: "fas fa-th-large", color: "#0f766e", _k: "nhom", children: nhanhPhanHe("p", phCo) });
            var nhan = nhanhUyQuyen("nhan", loc.tk), cho = nhanhUyQuyen("cho", loc.tk);
            if (nhan) con.push({ id: "p_nhan", title: "Nhận uỷ quyền", sub: nhan.length + " người uỷ quyền cho", icon: "fas fa-hand-holding", color: "#7c3aed", _k: "uqgoc", children: nhan });
            if (cho) con.push({ id: "p_cho", title: "Đã uỷ quyền cho", sub: cho.length + " người", icon: "fas fa-share", color: "#7c3aed", _k: "uqgoc", children: cho });
            if (t.LaCeo == 1) con.push(nhanhDacQuyen(t));
            return { id: "root", title: t.HoTen || t.UserName, sub: t.UserName + (t.PhongBan ? " · " + t.PhongBan : ""), badge: t.LaCeo == 1 ? "như CEO" : "", icon: "fas fa-user-circle", color: "#2d3b55", _k: "tk", _tk: t, children: con };
        }
        function cayChucNang() {
            var g = {}, thu = [];
            D.cn.forEach(function (c) {
                var cn = String(c.ControllerName).toLowerCase(); if (!hopPh(cn)) return;
                var vts = D.vt.filter(function (v) { return (!loc.vt || String(v.Id).toLowerCase() === loc.vt) && (D.qVt[String(v.Id).toLowerCase()] || []).some(function (x) { return x.cn === cn; }); });
                if (loc.tk) { var t = D.tkId[loc.tk]; vts = vts.filter(function (v) { return t && String(v.Id).toLowerCase() === t.vtKey; }); }
                if ((loc.vt || loc.tk) && !vts.length) return;
                var n = nhomCn(cn); if (!g[n]) { g[n] = []; thu.push(n); }
                var soNguoi = 0;
                g[n].push({ id: "c_" + cn, title: c.TenGoi, sub: vts.length ? vts.length + " vai trò · " + vts.reduce(function (a, v) { return a + (v.SoTaiKhoan || 0); }, 0) + " người" : "chưa vai trò nào có quyền", badge: nhan(c.CoMa), icon: "fas fa-key", color: vts.length ? "#2563eb" : "#dc2626", _k: "cn", _cn: cn, _ma: c.CoMa,
                    children: vts.map(function (v) { var x = (D.qVt[String(v.Id).toLowerCase()] || []).filter(function (y) { return y.cn === cn; })[0]; soNguoi += v.SoTaiKhoan || 0; var vk = String(v.Id).toLowerCase(); return { id: "c_" + cn + "_" + v.Id, title: v.TenGoi, badge: nhan(x.ma), sub: nhanDai(x.ma) + " · " + (function (ng) { return ng.length ? ng.length + " người: " + tenNgan(ng) : "chưa ai"; })(nguoiVt(vk, "x")), icon: "fas fa-user-tag", color: v.mau, _k: "vt", _vt: v, children: nguoiVt(vk, "c_" + cn + "_" + vk) }; }) });
            });
            var tong = thu.reduce(function (a, n) { return a + g[n].length; }, 0);
            return { id: "root", title: "Chức năng hệ thống", sub: tong + " chức năng · " + thu.length + " nhóm quyền", icon: "fas fa-th-list", color: "#2d3b55", _k: "root",
                children: thu.map(function (n, i) { return { id: "g_" + i, title: n, sub: g[n].length + " chức năng", icon: "fas fa-folder", color: "#94a3b8", _k: "nhom", children: g[n] }; }) };
        }
        function thuGon(n, d) { d = d || 0; if (n.children && n.children.length) { n._collapsed = d >= 1 && !(d === 1 && (n.id === "n_vt" || n.id === "p_vt")); n.children.forEach(function (c) { thuGon(c, d + 1); }); } return n; }

        /* ---------- vẽ + hành động ---------- */
        function ve(giuKhung) {
            if (!D) return;
            var data = thuGon(loc.goc === "nguoi" ? cayNguoi() : loc.goc === "chucnang" ? cayChucNang() : cayVaiTro());
            // giữ nhánh đang mở / thu khi vẽ lại cùng góc nhìn (lọc, tải lại sau thêm/bỏ người)
            if (truoc && truoc.goc === loc.goc) {   // engine đổi _collapsed ngay trên dữ liệu cũ → chép trạng thái hiện tại sang dữ liệu mới theo id
                var mo = {}; (function gi(n) { if (n.children && n.children.length) mo[n.id] = !!n._collapsed; (n.children || []).forEach(gi); })(truoc.data);
                (function cp(n) { if (n.id in mo) n._collapsed = mo[n.id]; (n.children || []).forEach(cp); })(data);
            }
            truoc = { goc: loc.goc, data: data };
            if (mm && mm.el && document.contains(mm.el)) { mm.setData(data, giuKhung); return; }
            el("mm").empty();
            mm = w.SBMindmap.create(el("mm")[0], {
                title: "Sơ đồ phân quyền", subtitle: suaQr ? "bấm ô để thêm / bỏ người · quyền riêng" : sua ? "bấm ô để thêm / bỏ người" : "chỉ xem", data: data, luuViTri: "sodo-quyen", minFit: w.innerWidth < 768 ? 0.75 : 0.85,
                actionsFor: function (n) {
                    var a = [];
                    // thêm / bỏ người (Cập nhật trang Vai trò)
                    var vtThem = n._k === "vt" && n._vt ? String(n._vt.Id).toLowerCase() : n._vtThem;
                    if (sua && vtThem && D.vtId[vtThem]) a.push({ key: "them", label: (n._k === "cn" ? "Thêm người vào quyền này (vai trò «" : "Thêm người vào vai trò «") + D.vtId[vtThem].TenGoi + "»", icon: "fas fa-user-plus" });
                    if (suaQr && n._k === "tk" && n._tk) a.push({ key: "qr", label: mienTru(n._tk) ? "Quyền riêng — toàn quyền mặc định (xem)" : "Quyền riêng (thu hẹp thao tác)…" + (D.qrSo(n._tk.Id) ? " · đang thu hẹp " + D.qrSo(n._tk.Id) : ""), icon: "fas fa-user-lock" });
                    if (sua && n._k === "tk" && n._tk && String(n._tk.UserName).toLowerCase() !== "ceo" && String(n._tk.UserName).toLowerCase() !== "admin") a.push({ key: "bo", label: D.vtId[n._tk.vtKey] ? "Bỏ khỏi vai trò «" + D.vtId[n._tk.vtKey].TenGoi + "» / đổi vai trò" : "Gán vai trò", icon: "fas fa-user-minus" });   // 09/12: admin không đổi vai trò
                    if (n._k === "vt" && n._vt) { a.push({ key: "vt-mo", label: "Mở phân quyền vai trò này", icon: "fas fa-user-shield" }); a.push({ key: "vt-loc", label: "Chỉ xem vai trò này", icon: "fas fa-filter" }); }
                    if (n._k === "tk" && n._tk) { a.push({ key: "tk-loc", label: "Xem sơ đồ quyền của người này", icon: "fas fa-user-circle" }); if (n._tk.VaiTroId) a.push({ key: "tk-vt", label: "Mở phân quyền vai trò của người này", icon: "fas fa-user-shield" }); a.push({ key: "tk-ds", label: "Mở Quản lý tài khoản", icon: "fas fa-users-cog" }); }
                    if (suaQr && n._k === "cn" && n._cn) a.push({ key: "qr-cn", label: "Kiểm tra quyền từng người · khoá bớt thao tác…", icon: "fas fa-user-lock" });
                    if (n._k === "cn") { if (urlCn(n._cn)) a.push({ key: "cn-mo", label: "Mở chức năng", icon: "fas fa-external-link-alt" }); a.push({ key: "cn-quyen", label: "Ai có quyền chức năng này", icon: "fas fa-key" }); }
                    if (n._k === "ph") { a.push({ key: "ph-loc", label: "Chỉ xem phân hệ này", icon: "fas fa-filter" }); a.push({ key: "cn-quyen", label: "Vai trò có quyền gốc", icon: "fas fa-key" }); }
                    if (n._k === "uq" || n._k === "uqgoc") { a.push({ key: "uq-mo", label: "Mở Uỷ quyền tài khoản", icon: "fas fa-people-arrows" }); a.push({ key: "uq-tab", label: "Tab Uỷ quyền (Cấu hình)", icon: "fas fa-user-shield" }); }
                    if (n._k === "dq") a.push({ key: "dq-mo", label: "Mở Cấu hình chung", icon: "fas fa-sliders-h" });
                    if (n._k === "root" || n._k === "nhom") a.push({ key: "vt-ds", label: "Mở Vai trò & phân quyền", icon: "fas fa-user-shield" });
                    return a;
                },
                onAction: function (k, n) {
                    if (k === "them") return hopThem(n._k === "vt" && n._vt ? String(n._vt.Id).toLowerCase() : n._vtThem, n._k === "cn" ? n : null);
                    if (k === "bo") return hopBo(n._tk);
                    if (k === "qr") return hopQuyenRieng(n._tk.Id);
                    if (k === "qr-cn") return hopQuyenCn(n._cn);
                    if (k === "vt-mo") return (location.href = "/VaiTro?vt=" + encodeURIComponent(n._vt.Id));
                    if (k === "tk-vt") return (location.href = "/VaiTro?vt=" + encodeURIComponent(n._tk.VaiTroId));
                    if (k === "vt-ds") return (location.href = "/VaiTro");
                    if (k === "tk-ds") return (location.href = "/TaiKhoan");
                    if (k === "cn-mo") return (location.href = urlCn(n._cn));
                    if (k === "cn-quyen") return (location.href = "/VaiTro#theo-quyen");
                    if (k === "uq-mo") return (location.href = "/TaiKhoan/UyQuyen");
                    if (k === "uq-tab") return (location.hash = "uy-quyen");
                    if (k === "dq-mo") return (location.hash = "cau-hinh-chung");
                    if (k === "vt-loc") { loc.vt = String(n._vt.Id).toLowerCase(); loc.tk = ""; loc.goc = "vaitro"; }
                    if (k === "tk-loc") { loc.tk = String(n._tk.Id).toLowerCase(); loc.goc = "nguoi"; }
                    if (k === "ph-loc") { loc.ph = n._ph; }
                    sel("goc").val(loc.goc); sel("vt").val(loc.vt); sel("tk").val(loc.tk); sel("ph").val(loc.ph); ve();
                }
            });
        }
        /* ---------- thêm / bỏ người (hộp nổi: ✕, Esc, bấm nền) ---------- */
        function api(id, d) {
            return $.ajax({ url: "/VaiTro/TraCuu/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
                .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); }, function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
        }
        function bao(m, loi) { if (loi) { if (w.showErrorNotify) showErrorNotify(m); else alert(m); } else if (w.showSuccessNotify) showSuccessNotify(m); }
        function moHop(tieuDe, than, chan) {
            $(".sdq-hop").remove();
            var $h = $("<div class='sdq-hop' role='dialog' aria-modal='true'><div class='sdq-hop__khung'><header><b>" + E(tieuDe) + "</b><button type='button' class='sdq-hop__x' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></header>" +
                "<div class='sdq-hop__than'>" + than + "</div><footer>" + chan + "</footer></div></div>").appendTo("body");
            var dong = function () { $h.remove(); $(document).off("keydown.sdqhop"); };
            $h.on("click", function (e) { if (e.target === this) dong(); }).on("click", ".sdq-hop__x, [data-h='dong']", dong);
            $(document).off("keydown.sdqhop").on("keydown.sdqhop", function (e) { if (e.key === "Escape") dong(); });
            $h.data("dong", dong); return $h;
        }
        function ketQua($h, d, tenVt) {
            var l = d.KetQua || [], n = l.filter(function (x) { return x.KetQua === "DA_GAN"; }).length;
            $h.find(".sdq-hop__than").html("<p class='sdq-hop__ghi'><b>Đã đổi " + n + "/" + l.length + " người</b>" + (n ? " — họ đăng nhập lại để nhận quyền mới." : "") + "</p><ul class='sdq-hop__kq'>" +
                l.map(function (x) { return "<li data-ok='" + (x.KetQua === "DA_GAN" ? 1 : 0) + "'><i class='fas fa-" + (x.KetQua === "DA_GAN" ? "check-circle" : "minus-circle") + "' aria-hidden='true'></i><span><b>" + E(x.HoTen || x.UserName || "?") + "</b><small>" +
                    E(x.KetQua === "DA_GAN" ? (x.VaiTroCu || "chưa có") + " → " + (x.VaiTroMoi || "") : "Bỏ qua — " + (x.LyDo || "")) + "</small></span></li>"; }).join("") + "</ul>");
            $h.find("footer").html((d.Lo ? "<button type='button' class='btn btn-light border' data-h='ph'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi lần này</button>" : "") +
                "<button type='button' class='btn btn-primary' data-h='dong'><i class='fas fa-check mr-1' aria-hidden='true'></i>Xong</button>");
            $h.off("click.ph").on("click.ph", "[data-h='ph']", function () {
                if (!confirm("Trả những người của lần này về vai trò cũ? (người đã bị đổi vai trò tiếp sau đó sẽ bỏ qua)")) return;
                var $b = $(this).prop("disabled", true);
                api("chepquyen-phuchoi", { Lo: d.Lo }).then(function (x) { bao("Đã phục hồi " + ((x && x.DaPhucHoi) || 0) + " người" + (x && x.BoQua ? ", bỏ qua " + x.BoQua : "") + "."); $b.replaceWith("<span class='sdq-hop__da'>Đã phục hồi</span>"); taiLai(); },
                    function (m) { $b.prop("disabled", false); bao(m, 1); });
            });
            if (n) { bao("Đã cập nhật vai trò cho " + n + " người."); taiLai(); }
        }
        function hopThem(vtKey, nCn) {
            var v = D.vtId[vtKey]; if (!v) return;
            var chon = {}, ds = D.tk.filter(function (t) { var u = String(t.UserName).toLowerCase(); return t.vtKey !== vtKey && u !== "ceo" && u !== "admin"; });   // 09/12: admin không gán vai trò
            var $h = moHop((nCn ? "Thêm người vào quyền «" + nCn.title + "»" : "Thêm người vào vai trò «" + v.TenGoi + "»"),
                "<p class='sdq-hop__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Quyền gắn theo <b>vai trò</b>, mỗi người một vai trò: người được thêm nhận vai trò <b>«" + E(v.TenGoi) + "»</b> (" + (D.qVt[vtKey] || []).length +
                " chức năng) và <b>thôi vai trò hiện tại</b>. Có lịch sử + phục hồi.</p>" +
                "<input type='search' class='form-control sdq-hop__tim' placeholder='Tìm tên, tài khoản, phòng ban, vai trò…' autocomplete='off'>" +
                "<div class='sdq-hop__ds'></div><input type='text' class='form-control sdq-hop__gc' maxlength='300' placeholder='Ghi chú (không bắt buộc)'>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Huỷ</button><button type='button' class='btn btn-primary' data-h='ok' disabled><i class='fas fa-user-plus mr-1' aria-hidden='true'></i>Thêm <span>0</span> người</button>");
            function veDs(q) {
                q = chuan(q);
                var l = ds.filter(function (t) { var vt = D.vtId[t.vtKey]; return !q || chuan([t.HoTen, t.UserName, t.PhongBan, vt && vt.TenGoi].join(" ")).indexOf(q) >= 0; });
                $h.find(".sdq-hop__ds").html(l.length ? l.slice(0, 300).map(function (t) {
                    var id = String(t.Id).toLowerCase(), vt = D.vtId[t.vtKey];
                    return "<label><input type='checkbox' data-id='" + id + "'" + (chon[id] ? " checked" : "") + "><span><b>" + E(t.HoTen || t.UserName) + "</b><small>" + E(t.UserName + (t.PhongBan ? " · " + t.PhongBan : "")) + " · đang: " + E(vt ? vt.TenGoi : "chưa có vai trò") + "</small></span></label>";
                }).join("") : "<p class='ln-trong'>Không có người phù hợp.</p>");
            }
            veDs("");
            var hen; $h.on("input", ".sdq-hop__tim", function () { var x = this.value; clearTimeout(hen); hen = setTimeout(function () { veDs(x); }, 150); })
                .on("change", "input[data-id]", function () { if (this.checked) chon[this.getAttribute("data-id")] = 1; else delete chon[this.getAttribute("data-id")]; var n = Object.keys(chon).length; $h.find("[data-h='ok']").prop("disabled", !n).find("span").text(n); })
                .on("click", "[data-h='ok']", function () {
                    var ids = Object.keys(chon); if (!ids.length) return;
                    if (!confirm("Gán vai trò «" + v.TenGoi + "» cho " + ids.length + " người? Họ thôi vai trò hiện tại.")) return;
                    var $b = $(this).prop("disabled", true);
                    api("ganvaitro", { VaiTroId: v.Id, DenTaiKhoanIds: ids, GhiChu: $h.find(".sdq-hop__gc").val() }).then(function (d) { ketQua($h, d, v.TenGoi); }, function (m) { $b.prop("disabled", false); bao(m, 1); });
                });
            setTimeout(function () { $h.find(".sdq-hop__tim").trigger("focus"); }, 30);
        }
        function hopBo(t) {
            var cu = D.vtId[t.vtKey], ten = t.HoTen || t.UserName;
            var opt = D.vt.filter(function (v) { return String(v.Id).toLowerCase() !== t.vtKey && v.IsActived; }).map(function (v) { return "<option value='" + String(v.Id).toLowerCase() + "'>" + E(v.TenGoi) + " · " + (D.qVt[String(v.Id).toLowerCase()] || []).length + " chức năng · " + v.SoTaiKhoan + " người</option>"; }).join("");
            var $h = moHop(cu ? "Bỏ «" + ten + "» khỏi vai trò «" + cu.TenGoi + "»" : "Gán vai trò cho «" + ten + "»",
                "<p class='sdq-hop__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Mỗi tài khoản phải có một vai trò: chọn vai trò " + (cu ? "chuyển <b>" + E(ten) + "</b> sang (mất " + (D.qVt[t.vtKey] || []).length + " chức năng của «" + E(cu.TenGoi) + "», nhận quyền của vai trò mới)" : "cho người này") + ". Có lịch sử + phục hồi.</p>" +
                "<label class='sdq-hop__nhan'><span>Chuyển sang vai trò</span><select class='form-control sdq-hop__vt'><option value=''>— Chọn vai trò —</option>" + opt + "</select></label>" +
                "<div class='sdq-hop__ss'></div><input type='text' class='form-control sdq-hop__gc' maxlength='300' placeholder='Ghi chú (không bắt buộc)'>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Huỷ</button><button type='button' class='btn btn-primary' data-h='ok' disabled><i class='fas fa-exchange-alt mr-1' aria-hidden='true'></i>" + (cu ? "Bỏ ra & chuyển" : "Gán vai trò") + "</button>");
            $h.on("change", ".sdq-hop__vt", function () {
                var k = this.value; $h.find("[data-h='ok']").prop("disabled", !k);
                if (!k) return $h.find(".sdq-hop__ss").empty();
                var a = {}, b = {}; (D.qVt[t.vtKey] || []).forEach(function (x) { a[x.cn] = x.ma; }); (D.qVt[k] || []).forEach(function (x) { b[x.cn] = x.ma; });
                var mat = Object.keys(a).filter(function (c) { return !b[c]; }), them = Object.keys(b).filter(function (c) { return !a[c]; });
                var li = function (l) { return l.slice(0, 8).map(function (c) { return tenCn(c); }).join(", ") + (l.length > 8 ? " … +" + (l.length - 8) : ""); };
                $h.find(".sdq-hop__ss").html("<div data-t='mat'><b>Mất " + mat.length + " chức năng</b>" + (mat.length ? "<small>" + E(li(mat)) + "</small>" : "") + "</div><div data-t='them'><b>Thêm " + them.length + " chức năng</b>" + (them.length ? "<small>" + E(li(them)) + "</small>" : "") + "</div>");
            }).on("click", "[data-h='ok']", function () {
                var k = $h.find(".sdq-hop__vt").val(), v = D.vtId[k]; if (!v) return;
                if (!confirm("Chuyển " + ten + " sang vai trò «" + v.TenGoi + "»?")) return;
                var $b = $(this).prop("disabled", true);
                api("ganvaitro", { VaiTroId: v.Id, DenTaiKhoanIds: [t.Id], TuVaiTroId: cu ? cu.Id : null, Bo: !!cu, GhiChu: $h.find(".sdq-hop__gc").val() }).then(function (d) { ketQua($h, d, v.TenGoi); }, function (m) { $b.prop("disabled", false); bao(m, 1); });
            });
        }
        /* ---------- 07/12: quyền riêng (thu hẹp) từng người — chỉ admin (07/12 lượt 4) ---------- */
        function hopQuyenRieng(tkId) {
            var $h = moHop("Quyền riêng (thu hẹp)", "<p class='ln-trong'>Đang đọc quyền…</p>", "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>");
            $h.addClass("sdq-hop--rong");
            api("quyenrieng", { TaiKhoanId: tkId }).then(function (d) { veQr($h, d); }, function (m) { $h.find(".sdq-hop__than").html("<p class='ln-trong'>" + E(m) + "</p>"); });
        }
        function veQr($h, d) {
            var tk = d.TaiKhoan || {}, ds = (d.ChucNang || []).map(function (c) { return { c: c.ControllerName, ten: c.TenGoi || c.ControllerName, nhom: (c.NhomCha ? c.NhomCha + " › " : "") + (c.NhomQuyen || "Khác"), vt: c.MaVaiTro || 0, bo: c.MaBo || 0, moi: c.MaBo || 0, ly: c.LyDo, ai: c.NguoiSua, luc: c.NgaySua }; });
            var ten = tk.HoTen || tk.UserName || "";
            $h.find("header b").text("Quyền riêng — " + ten + (tk.UserName ? " (" + tk.UserName + ")" : ""));
            var mien = tk.LaCeo == 1 || /^(ceo|admin)$/i.test(String(tk.UserName || "")), chiHep = false, chiCo = !mien;
            $h.find(".sdq-hop__than").html(
                (mien ? "<p class='sdq-hop__ghi sdq-qr__mien'><i class='fas fa-crown' aria-hidden='true'></i> <b>Toàn quyền mặc định — không thu hẹp.</b> Tài khoản admin luôn được thao tác đầy đủ, quyền riêng không áp lên tài khoản này.</p>" : "") +
                "<p class='sdq-hop__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Vai trò <b>«" + E(tk.VaiTro || "chưa có") + "»</b> cho các thao tác dưới đây (ô mờ = vai trò không cho). <b>Bỏ tick</b> thao tác người này <b>không được làm</b> dù vai trò có (chỉ thu hẹp, không cấp thêm). Bỏ <b>X</b> (Xem) = ẩn màn khỏi menu, bỏ hết thao tác. " +
                "Áp cả quyền nhận qua uỷ quyền; khi «làm thay» lấy phần chặt hơn của hai người." + (tk.SoUyQuyenNhan ? " Đang nhận " + tk.SoUyQuyenNhan + " uỷ quyền." : "") + "</p>" +
                "<div class='sdq-qr__loc'><input type='search' class='form-control sdq-hop__tim' placeholder='Tìm chức năng, nhóm…' autocomplete='off'><label class='sdq-qr__chi'><input type='checkbox' data-h='chico'" + (chiCo ? " checked" : "") + "><span>Chỉ chức năng có quyền</span></label><label class='sdq-qr__chi'><input type='checkbox' data-h='chihep'><span>Chỉ đã thu hẹp</span></label></div>" +
                "<div class='sdq-qr__bang'></div>" +
                (mien ? "" : "<input type='text' class='form-control sdq-hop__gc' maxlength='400' placeholder='Lý do thay đổi (bắt buộc)'>") +
                "<details class='sdq-qr__ls'><summary>Lịch sử thay đổi (" + (d.LichSu || []).length + ")</summary><div data-h='ls'></div></details>");
            $h.find("footer").html("<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>" + (mien ? "" : "<button type='button' class='btn btn-primary' data-h='luu' disabled><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu <span>0</span> thay đổi</button>"));
            function soDoi() { return ds.filter(function (x) { return x.moi !== x.bo; }); }
            function capNhatNut() { var n = soDoi().length; $h.find("[data-h='luu']").prop("disabled", !n).find("span").text(n); }
            function veBang(q) {
                q = chuan(q);
                var l = ds.filter(function (x) { return (!q || chuan(x.ten + " " + x.nhom + " " + x.c).indexOf(q) >= 0) && (!chiHep || x.moi || x.bo) && (!chiCo || x.vt || x.bo); }), nhomTruoc = null;
                $h.find(".sdq-qr__bang").html(l.length ? l.map(function (x) {
                    var i = ds.indexOf(x), dau = x.nhom !== nhomTruoc ? "<div class='sdq-qr__nhom'>" + E(x.nhom) + "</div>" : ""; nhomTruoc = x.nhom;
                    var o = mien ? oThaoTac(i, 63, 0, true) : (x.vt || !x.bo) ? oThaoTac(i, x.vt, x.moi, false) : "<small class='sdq-qr__het'>Vai trò không còn cho — chỉ còn dòng thu hẹp cũ</small><button type='button' class='btn btn-light border btn-sm' data-xoa='" + i + "'>Bỏ dòng</button>";
                    var tt = mien ? "" : x.moi !== x.bo ? "doi" : x.moi ? "hep" : x.vt ? "" : "khong";
                    var mo = mien ? "Toàn quyền mặc định" : x.bo ? "Hạn chế riêng — đè quyền nhóm «" + (tk.VaiTro || "vai trò") + "»: bỏ " + nhanDai((x.bo & 1) ? (x.vt || 63) : x.bo & (x.vt || 63)) + (x.ai ? " · " + x.ai + " " + ngay(x.luc) : "") + (x.ly ? " · " + x.ly : "") : x.vt ? "Vai trò cho: " + nhanDai(x.vt) : "Vai trò không cho thao tác nào";
                    return dau + "<div class='sdq-qr__dong' data-tt='" + tt + "'><div class='sdq-qr__ten'><b>" + E(x.ten) + "</b><small>" + E(mo) + "</small></div><div class='sdq-qr__ops'>" + o + "</div></div>";
                }).join("") : "<p class='ln-trong'>Không có chức năng phù hợp.</p>");
            }
            function veLs() {
                var g = {}, thu = []; (d.LichSu || []).forEach(function (x) { if (!g[x.Lo]) { g[x.Lo] = []; thu.push(x.Lo); } g[x.Lo].push(x); });
                $h.find("[data-h='ls']").html(thu.length ? thu.map(function (lo) {
                    var l = g[lo], a = l[0], da = l.every(function (x) { return x.DaPhucHoi; });
                    return "<div class='sdq-qr__lo'><div><b>" + E(a.Nguoi || "") + "</b> · " + E(w.kendo ? kendo.toString(kendo.parseDate(a.Luc), "dd/MM/yyyy HH:mm") : a.Luc) + (a.LyDo ? " · " + E(a.LyDo) : "") +
                        "<small>" + l.map(function (x) { return E((x.TenGoi || x.ControllerName) + ": " + (x.MaBoCu ? "bỏ " + nhan(x.MaBoCu) : "đủ") + " → " + (x.MaBoMoi ? "bỏ " + nhan(x.MaBoMoi) : "đủ")); }).join("<br>") + "</small></div>" +
                        (da ? "<span class='sdq-hop__da'>Đã phục hồi</span>" : "<button type='button' class='btn btn-light border btn-sm' data-ph='" + E(lo) + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi</button>") + "</div>";
                }).join("") : "<p class='ln-trong'>Chưa có thay đổi.</p>");
            }
            veBang(""); veLs();
            var hen; $h.off(".qr");   // vẽ lại sau lưu / phục hồi: gỡ sự kiện cũ (giữ nút ✕ / Esc / bấm nền của moHop)
            $h.on("input.qr", ".sdq-hop__tim", function () { var x = this.value; clearTimeout(hen); hen = setTimeout(function () { veBang(x); }, 150); })
                .on("change.qr", "[data-h='chihep']", function () { chiHep = this.checked; veBang($h.find(".sdq-hop__tim").val()); })
                .on("change.qr", "[data-h='chico']", function () { chiCo = this.checked; veBang($h.find(".sdq-hop__tim").val()); })
                .on("change.qr", "input[data-i]", function () {
                    var x = ds[+this.getAttribute("data-i")], b = +this.getAttribute("data-b");
                    if (b === 1) x.moi = this.checked ? 0 : 63;
                    else { x.moi = this.checked ? (x.moi & ~b) : (x.moi | b); }
                    x.moi = (x.moi & 1) ? 63 : (x.moi & x.vt);   // chỉ giữ bit vai trò có; bỏ Xem = bỏ hết
                    veBang($h.find(".sdq-hop__tim").val()); capNhatNut();
                })
                .on("click.qr", "[data-xoa]", function () { ds[+this.getAttribute("data-xoa")].moi = 0; veBang($h.find(".sdq-hop__tim").val()); capNhatNut(); })
                .on("click.qr", "[data-h='luu']", function () {
                    var doi = soDoi(), ly = $.trim($h.find(".sdq-hop__gc").val());
                    if (!doi.length) return;
                    if (!ly) { bao("Nhập lý do thay đổi quyền riêng.", 1); return $h.find(".sdq-hop__gc").trigger("focus"); }
                    var $b = $(this).prop("disabled", true);
                    api("quyenrieng-luu", { TaiKhoanId: tk.Id, Ds: doi.map(function (x) { return { c: x.c, b: x.moi }; }), LyDo: ly }).then(function (r) {
                        bao("Đã lưu quyền riêng " + ((r && r.SoThayDoi) || 0) + " chức năng cho " + ten + " — có hiệu lực từ lần mở trang kế tiếp.");
                        taiLai(); return api("quyenrieng", { TaiKhoanId: tk.Id }).then(function (d2) { veQr($h, d2); });
                    }, function (m) { $b.prop("disabled", false); bao(m, 1); });
                })
                .on("click.qr", "[data-ph]", function () {
                    if (!confirm("Phục hồi lần thay đổi này? (ô đã bị đổi tiếp sau đó sẽ bỏ qua)")) return;
                    var $b = $(this).prop("disabled", true);
                    api("quyenrieng-phuchoi", { Lo: this.getAttribute("data-ph") }).then(function (r) {
                        bao("Đã phục hồi " + ((r && r.DaPhucHoi) || 0) + " chức năng" + (r && r.BoQua ? ", bỏ qua " + r.BoQua : "") + ".");
                        taiLai(); return api("quyenrieng", { TaiKhoanId: tk.Id }).then(function (d2) { veQr($h, d2); });
                    }, function (m) { $b.prop("disabled", false); bao(m, 1); });
                });
        }
        /* 07/12 (chủ dự án «kiểm tra, cập nhật quyền từng chức năng đang có những quyền gì để khoá lại bớt dù nó đang ở nhóm quyền»):
           một chức năng → mọi người có quyền qua vai trò, thao tác hiện có từng người → bỏ tick để khoá bớt riêng người đó (lưu từng người, cùng lý do) */
        function hopQuyenCn(cn) {
            cn = String(cn).toLowerCase();
            var ds = [];
            D.tk.forEach(function (t) {
                var x = (D.qVt[t.vtKey] || []).filter(function (y) { return y.cn === cn; })[0], bo = (D.qr[String(t.Id).toLowerCase()] || {})[cn] || 0;
                ds.push({ t: t, vt: x ? x.ma : 0, bo: bo, moi: bo, ceo: mienTru(t) });
            });
            var soCo = ds.filter(function (x) { return x.vt || x.ceo; }).length, chiCo = true;
            ds.sort(function (a, b) { return (b.bo ? 1 : 0) - (a.bo ? 1 : 0) || (b.vt || b.ceo ? 1 : 0) - (a.vt || a.ceo ? 1 : 0) || (chuan(a.t.HoTen || a.t.UserName) < chuan(b.t.HoTen || b.t.UserName) ? -1 : 1); });
            var c = D.cnTen[cn], tenC = tenCn(cn), chiHep = false;
            var $h = moHop("Quyền từng người — " + tenC,
                "<p class='sdq-hop__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> <b>" + soCo + "/" + ds.length + " người</b> có quyền ở «" + E(tenC) + "» (vai trò hoặc toàn quyền mặc định). Ô tick = thao tác người đó đang được làm. <b>Bỏ tick</b> để khoá bớt riêng người đó (vai trò giữ nguyên, người khác cùng vai trò không đổi). Bỏ <b>X</b> = ẩn màn khỏi menu người đó. ceo / admin: toàn quyền mặc định — không thu hẹp.</p>" +
                "<div class='sdq-qr__loc'><input type='search' class='form-control sdq-hop__tim' placeholder='Tìm người, tài khoản, phòng ban, vai trò…' autocomplete='off'><label class='sdq-qr__chi'><input type='checkbox' data-h='chico' checked><span>Chỉ người có quyền</span></label><label class='sdq-qr__chi'><input type='checkbox' data-h='chihep'><span>Chỉ đã khoá bớt</span></label></div>" +
                "<div class='sdq-qr__bang'></div>" +
                "<input type='text' class='form-control sdq-hop__gc' maxlength='400' placeholder='Lý do thay đổi (bắt buộc)'>",
                "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button><button type='button' class='btn btn-primary' data-h='luu' disabled><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu <span>0</span> người</button>");
            $h.addClass("sdq-hop--rong");
            function soDoi() { return ds.filter(function (x) { return x.moi !== x.bo; }); }
            function capNhatNut() { var n = soDoi().length; $h.find("[data-h='luu']").prop("disabled", !n).find("span").text(n); }
            function veBang(q) {
                q = chuan(q);
                var l = ds.filter(function (x) { var v = D.vtId[x.t.vtKey]; return (!q || chuan([x.t.HoTen, x.t.UserName, x.t.PhongBan, v && v.TenGoi].join(" ")).indexOf(q) >= 0) && (!chiHep || x.bo || x.moi) && (!chiCo || x.vt || x.ceo || x.bo); });
                $h.find(".sdq-qr__bang").html(l.length ? l.slice(0, 400).map(function (x) {
                    var i = ds.indexOf(x), v = D.vtId[x.t.vtKey];
                    var o = x.ceo ? oThaoTac(i, 63, 0, true) : (x.vt || !x.bo) ? oThaoTac(i, x.vt, x.moi, false) : "<small class='sdq-qr__het'>Vai trò không còn cho</small><button type='button' class='btn btn-light border btn-sm' data-xoa='" + i + "'>Bỏ dòng</button>";
                    var tt = x.ceo ? "" : x.moi !== x.bo ? "doi" : x.moi ? "hep" : x.vt ? "" : "khong";
                    var con = (x.moi & 1) ? 0 : x.vt & ~x.moi;
                    var mo = x.ceo ? "Toàn quyền mặc định — không thu hẹp" : !x.vt ? "Vai trò không cho" : x.bo ? "Hạn chế riêng — đè quyền nhóm «" + (v ? v.TenGoi : "vai trò") + "» · còn được: " + (con ? nhanDai(con) : "không thao tác") : "đang được: " + nhanDai(con);
                    return "<div class='sdq-qr__dong' data-tt='" + tt + "'><div class='sdq-qr__ten'><b>" + E(x.t.HoTen || x.t.UserName) + "</b><small>" + E(x.t.UserName + (x.t.PhongBan ? " · " + x.t.PhongBan : "") + " · vai trò " + (v ? v.TenGoi : "—") + " · " + mo) + "</small></div><div class='sdq-qr__ops'>" + o + "</div></div>";
                }).join("") : "<p class='ln-trong'>" + (ds.length ? "Không có người phù hợp." : "Chưa ai có quyền chức năng này.") + "</p>");
            }
            veBang("");
            var hen;
            $h.on("input", ".sdq-hop__tim", function () { var x = this.value; clearTimeout(hen); hen = setTimeout(function () { veBang(x); }, 150); })
                .on("change", "[data-h='chihep']", function () { chiHep = this.checked; veBang($h.find(".sdq-hop__tim").val()); })
                .on("change", "[data-h='chico']", function () { chiCo = this.checked; veBang($h.find(".sdq-hop__tim").val()); })
                .on("change", "input[data-i]", function () {
                    var x = ds[+this.getAttribute("data-i")], b = +this.getAttribute("data-b");
                    if (b === 1) x.moi = this.checked ? 0 : 63; else x.moi = this.checked ? (x.moi & ~b) : (x.moi | b);
                    x.moi = (x.moi & 1) ? 63 : (x.moi & x.vt);
                    veBang($h.find(".sdq-hop__tim").val()); capNhatNut();
                })
                .on("click", "[data-xoa]", function () { ds[+this.getAttribute("data-xoa")].moi = 0; veBang($h.find(".sdq-hop__tim").val()); capNhatNut(); })
                .on("click", "[data-h='luu']", function () {
                    var doi = soDoi(), ly = $.trim($h.find(".sdq-hop__gc").val());
                    if (!doi.length) return;
                    if (!ly) { bao("Nhập lý do thay đổi quyền riêng.", 1); return $h.find(".sdq-hop__gc").trigger("focus"); }
                    var $b = $(this).prop("disabled", true), ok = 0, loi = [], hong = {}, cName = (c && c.ControllerName) || cn;
                    (function tiep(k) {   // lưu tuần tự từng người (mỗi người một lô — phục hồi theo người ở «Quyền riêng»)
                        if (k >= doi.length) {
                            bao("Đã lưu quyền riêng «" + tenC + "» cho " + ok + "/" + doi.length + " người" + (loi.length ? " — lỗi: " + loi.join("; ") : "") + ". Có lịch sử + phục hồi ở «Quyền riêng» từng người.", loi.length && !ok);
                            doi.forEach(function (x) { if (!hong[x.t.Id]) x.bo = x.moi; });
                            veBang($h.find(".sdq-hop__tim").val()); capNhatNut(); taiLai(); return;
                        }
                        var x = doi[k];
                        api("quyenrieng-luu", { TaiKhoanId: x.t.Id, Ds: [{ c: cName, b: x.moi }], LyDo: ly }).then(function () { ok++; tiep(k + 1); }, function (m) { hong[x.t.Id] = 1; loi.push(x.t.UserName + ": " + m); tiep(k + 1); });
                    })(0);
                });
            setTimeout(function () { $h.find(".sdq-hop__tim").trigger("focus"); }, 30);
        }
        /* ---------- 07/12: RÀ SOÁT + SỬA NHÓM QUYỀN (vai trò) — chủ dự án «sửa chữa các nhóm quyền hoặc phát hiện các nhóm quyền có những quyền trùng lắp».
           Cặp vai trò giống hệt / nằm trong nhau / gần giống: tính ở trình duyệt từ R4 sơ đồ; dòng trùng / mồ côi / thiếu Xem + lịch sử: /VaiTro/TraCuu/rasoat.
           Sửa (chỉ ceo / admin): /VaiTro/TraCuu/rasoat-sua {Loai: SUA|GOPTRUNG, Ds:[{v,c,m}], LyDo} · phục hồi theo lô: rasoat-phuchoi {Lo} ---------- */
        function demBit(m) { var n = 0; while (m) { n += m & 1; m >>= 1; } return n; }
        function maVt(vk) { var o = {}; (D.qVt[vk] || []).forEach(function (x) { o[x.cn] = (o[x.cn] || 0) | x.ma; }); return o; }
        function capVaiTro() {
            var vt = D.vt.filter(function (v) { return (D.qVt[String(v.Id).toLowerCase()] || []).length; }), ma = {}, kq = [];
            vt.forEach(function (v) { ma[String(v.Id).toLowerCase()] = maVt(String(v.Id).toLowerCase()); });
            for (var i = 0; i < vt.length; i++) for (var j = i + 1; j < vt.length; j++) {
                var a = String(vt[i].Id).toLowerCase(), b = String(vt[j].Id).toLowerCase(), A = ma[a], B = ma[b], chung = 0, hop = 0, aTrongB = true, bTrongA = true, khac = 0;
                Object.keys(A).concat(Object.keys(B).filter(function (c) { return !(c in A); })).forEach(function (c) {
                    var x = A[c] || 0, y = B[c] || 0; chung += demBit(x & y); hop += demBit(x | y);
                    if (x & ~y) aTrongB = false; if (y & ~x) bTrongA = false; if (x !== y) khac++;
                });
                var tl = hop ? chung / hop : 0;
                if (tl >= 0.7 || aTrongB || bTrongA) kq.push({ a: vt[i], b: vt[j], tl: tl, giong: !khac, aTrongB: aTrongB && !bTrongA, bTrongA: bTrongA && !aTrongB, khac: khac });
            }
            return kq.sort(function (x, y) { return (y.giong - x.giong) || (y.tl - x.tl); });
        }
        function hopRaSoat() {
            var $h = moHop("Rà soát vai trò (nhóm quyền)", "<p class='ln-trong'>Đang rà soát…</p>", "<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>");
            $h.addClass("sdq-hop--rong");
            var R = null, tab = "cap", so = null;
            function tai2() { return api("rasoat").then(function (d) { R = d || {}; ve2(); }, function (m) { $h.find(".sdq-hop__than").html("<p class='ln-trong'>" + E(m) + "</p>"); }); }
            function xong(m, d) { bao(m); var tk = (d && d.TaiKhoan) || []; taiLai(); setTimeout(function () { tai2(); }, 400); return tk; }
            function ve2() {
                var cap = capVaiTro(), dt = R.DongTrung || [], mc = R.MoCoi || [], tx = R.ThieuXem || [], ls = R.LichSu || [];
                var tabs = [["cap", "Trùng lắp", cap.length], ["thieu", "Thiếu Xem", tx.length], ["trung", "Dòng trùng", dt.length], ["mocoi", "Ngoài menu", mc.length], ["ls", "Lịch sử", null]];
                var than = "<div class='sdq-rs__tab sb-hang-nut'>" + tabs.map(function (t) { return "<button type='button' class='btn btn-light border' data-rs='" + t[0] + "'" + (tab === t[0] ? " data-on='1'" : "") + ">" + E(t[1]) + (t[2] != null ? " <b>" + t[2] + "</b>" : "") + "</button>"; }).join("") + "</div>";
                if (so) than += veSoSanh();
                else if (tab === "cap") than += "<p class='sdq-hop__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Cặp vai trò <b>giống hệt</b>, <b>nằm trọn trong</b> vai trò khác, hoặc giống ≥ 70% thao tác. Bấm <b>So sánh & sửa</b> để sửa từng ô quyền của hai vai trò tại chỗ; hoặc chuyển người sang vai trò kia rồi bỏ vai trò thừa ở màn Vai trò.</p>" +
                    (cap.length ? "<div class='sdq-rs__ds'>" + cap.map(function (x, i) {
                        var na = x.a.SoTaiKhoan || 0, nb = x.b.SoTaiKhoan || 0, nhanCap = x.giong ? "Giống hệt" : x.aTrongB ? "«" + x.a.TenGoi + "» nằm trong «" + x.b.TenGoi + "»" : x.bTrongA ? "«" + x.b.TenGoi + "» nằm trong «" + x.a.TenGoi + "»" : "Giống " + Math.round(x.tl * 100) + "%";
                        return "<div class='sdq-rs__cap' data-t='" + (x.giong ? "giong" : x.aTrongB || x.bTrongA ? "trong" : "gan") + "'><div class='sdq-rs__ten'><b>" + E(x.a.TenGoi) + " <i class='fas fa-arrows-alt-h' aria-hidden='true'></i> " + E(x.b.TenGoi) + "</b><small>" + E(nhanCap + " · " + Math.round(x.tl * 100) + "% thao tác chung · " + x.khac + " chức năng khác nhau · " + na + " / " + nb + " người") + "</small></div>" +
                            "<div class='sdq-rs__nut'><button type='button' class='btn btn-light border btn-sm' data-ss='" + i + "'><i class='fas fa-columns mr-1' aria-hidden='true'></i>So sánh & sửa</button></div></div>";
                    }).join("") + "</div>" : "<p class='ln-trong'>Không có vai trò trùng lắp.</p>");
                else if (tab === "thieu") than += "<p class='sdq-hop__ghi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Vai trò có thao tác (Thêm / Sửa / Duyệt…) nhưng <b>không có Xem</b> → người dùng không mở được màn, thao tác vô tác dụng. Chọn dòng rồi <b>Thêm Xem</b> hoặc <b>Bỏ các thao tác</b>.</p>" + bangChon(tx, function (x) { return [x.VaiTro, (x.TenGoi || x.ControllerName), "đang: " + nhanDai(x.Ma)]; }) +
                    (suaQr && tx.length ? "<div class='sdq-rs__lenh'><button type='button' class='btn btn-light border' data-lenh='themxem'><i class='fas fa-eye mr-1' aria-hidden='true'></i>Thêm Xem</button><button type='button' class='btn btn-light border' data-lenh='bothieu'><i class='fas fa-eraser mr-1' aria-hidden='true'></i>Bỏ các thao tác</button></div>" : "");
                else if (tab === "trung") than += "<p class='sdq-hop__ghi'><i class='fas fa-info-circle' aria-hidden='true'></i> Cùng vai trò × chức năng có nhiều dòng quyền — hệ thống chỉ đọc dòng đầu nên có thể «mất» thao tác. <b>Gộp</b> = giữ một dòng, thao tác = hợp các dòng.</p>" +
                    (dt.length ? bangChon(dt, function (x) { return [x.VaiTro, (x.TenGoi || x.ControllerName), x.SoDong + " dòng · mã " + x.CacMa + " → " + nhan(x.MaGop)]; }, true) + (suaQr ? "<div class='sdq-rs__lenh'><button type='button' class='btn btn-light border' data-lenh='gop'><i class='fas fa-compress-alt mr-1' aria-hidden='true'></i>Gộp tất cả</button></div>" : "") : "<p class='ln-trong'>Không có dòng trùng (đã có chỉ mục duy nhất vai trò × chức năng).</p>");
                else if (tab === "mocoi") than += "<p class='sdq-hop__ghi'><i class='fas fa-exclamation-triangle' aria-hidden='true'></i> Dòng quyền trỏ chức năng <b>không có trong menu</b> (SYS_MENU). Có thể là màn đã bỏ, cũng có thể code vẫn xét quyền theo khoá này — <b>kiểm trước khi xoá</b>; xoá có phục hồi.</p>" +
                    bangChon(mc, function (x) { return [x.VaiTro, x.ControllerName, x.SoDong + " dòng"]; }) + (suaQr && mc.length ? "<div class='sdq-rs__lenh'><button type='button' class='btn btn-light border' data-lenh='xoamc'><i class='fas fa-trash-alt mr-1' aria-hidden='true'></i>Xoá dòng đã chọn</button></div>" : "");
                else than += veLs2(ls);
                if (suaQr && tab !== "ls") than += "<input type='text' class='form-control sdq-hop__gc' maxlength='400' placeholder='Lý do sửa (bắt buộc)' value='" + E($h.find(".sdq-hop__gc").val() || "") + "'>";
                if (!suaQr) than += "<p class='sdq-hop__ghi'><i class='fas fa-lock' aria-hidden='true'></i> Chỉ tài khoản admin được sửa nhóm quyền ở đây.</p>";
                $h.find(".sdq-hop__than").html(than);
                $h.find("footer").html("<button type='button' class='btn btn-light border' data-h='dong'>Đóng</button>" + (so && suaQr ? "<button type='button' class='btn btn-primary' data-h='luuss' disabled><i class='fas fa-save mr-1' aria-hidden='true'></i>Lưu <span>0</span> ô</button>" : ""));
            }
            function bangChon(l, cot, khongChon) {
                if (!l.length) return "<p class='ln-trong'>Không có.</p>";
                return "<div class='sdq-rs__ds'>" + l.map(function (x, i) { var c = cot(x); return "<label class='sdq-rs__dong'>" + (khongChon || !suaQr ? "" : "<input type='checkbox' data-ch='" + i + "'>") + "<span><b>" + E(c[1]) + "</b><small>" + E(c[0] + " · " + c[2]) + "</small></span></label>"; }).join("") + "</div>";
            }
            function veLs2(ls) {
                var g = {}, thu = []; ls.forEach(function (x) { if (!g[x.Lo]) { g[x.Lo] = []; thu.push(x.Lo); } g[x.Lo].push(x); });
                if (!thu.length) return "<p class='ln-trong'>Chưa có lần sửa nào.</p>";
                var LOAI = { SUA: "Sửa ô quyền", GOPTRUNG: "Gộp dòng trùng" };
                return "<div class='sdq-rs__ds'>" + thu.map(function (lo) {
                    var l = g[lo], a = l[0], da = l.every(function (x) { return x.DaPhucHoi; });
                    return "<div class='sdq-qr__lo'><div><b>" + E((LOAI[a.Loai] || a.Loai) + " · " + a.Nguoi) + "</b> · " + E(w.kendo ? kendo.toString(kendo.parseDate(a.Luc), "dd/MM/yyyy HH:mm") : a.Luc) + (a.LyDo ? " · " + E(a.LyDo) : "") +
                        "<small>" + l.slice(0, 12).map(function (x) { return E(x.VaiTro + " › " + (x.TenGoi || x.ControllerName) + ": " + (x.MaCu == null ? "chưa có" : nhan(x.MaCu)) + " → " + (x.MaMoi == null ? "xoá" : nhan(x.MaMoi))); }).join("<br>") + (l.length > 12 ? "<br>… +" + (l.length - 12) : "") + "</small></div>" +
                        (da ? "<span class='sdq-hop__da'>Đã phục hồi</span>" : suaQr ? "<button type='button' class='btn btn-light border btn-sm' data-ph='" + E(lo) + "'><i class='fas fa-undo mr-1' aria-hidden='true'></i>Phục hồi</button>" : "") + "</div>";
                }).join("") + "</div>";
            }
            /* so sánh 2 vai trò + sửa tại ô */
            function moSoSanh(x) {
                var a = String(x.a.Id).toLowerCase(), b = String(x.b.Id).toLowerCase(), A = maVt(a), B = maVt(b), ds = [];
                Object.keys(A).concat(Object.keys(B).filter(function (c) { return !(c in A); })).forEach(function (c) { ds.push({ c: c, a: A[c] || 0, b: B[c] || 0, a0: A[c] || 0, b0: B[c] || 0 }); });
                ds.sort(function (p, q) { return ((p.a !== p.b) ? 0 : 1) - ((q.a !== q.b) ? 0 : 1) || (chuan(nhomCn(p.c) + tenCn(p.c)) < chuan(nhomCn(q.c) + tenCn(q.c)) ? -1 : 1); });
                so = { x: x, ds: ds, chiKhac: true }; ve2();
            }
            function veSoSanh() {
                var x = so.x, l = so.ds.filter(function (r) { return !so.chiKhac || r.a0 !== r.b0 || r.a !== r.a0 || r.b !== r.b0; });
                var o = function (i, k, m) { return QUYEN.map(function (q) { return "<label class='sdq-qr__o' title='" + E(q[1]) + "'><input type='checkbox' data-r='" + i + "' data-k='" + k + "' data-b='" + q[0] + "'" + (m & q[0] ? " checked" : "") + (suaQr ? "" : " disabled") + "><span>" + q[2] + "</span></label>"; }).join(""); };
                return "<div class='sdq-rs__ssdau'><button type='button' class='btn btn-light border btn-sm' data-h='lui'><i class='fas fa-arrow-left mr-1' aria-hidden='true'></i>Danh sách</button><b>" + E(x.a.TenGoi) + " ↔ " + E(x.b.TenGoi) + "</b>" +
                    "<label class='sdq-qr__chi'><input type='checkbox' data-h='chikhac'" + (so.chiKhac ? " checked" : "") + "><span>Chỉ chức năng khác nhau</span></label></div>" +
                    "<p class='sdq-hop__ghi'>Sửa ô của vai trò nào thì <b>mọi người thuộc vai trò đó</b> đổi theo (" + (x.a.SoTaiKhoan || 0) + " / " + (x.b.SoTaiKhoan || 0) + " người). Ô vàng = đã sửa, chưa lưu.</p>" +
                    "<div class='sdq-qr__bang sdq-rs__ss'>" + (l.length ? l.map(function (r) {
                        var i = so.ds.indexOf(r);
                        return "<div class='sdq-rs__ssdong' data-tt='" + (r.a !== r.a0 || r.b !== r.b0 ? "doi" : r.a !== r.b ? "khac" : "") + "'><div class='sdq-qr__ten'><b>" + E(tenCn(r.c)) + "</b><small>" + E(nhomCn(r.c)) + "</small></div>" +
                            "<div class='sdq-rs__2'><div><small>" + E(x.a.TenGoi) + "</small><div class='sdq-qr__ops'>" + o(i, "a", r.a) + "</div></div><div><small>" + E(x.b.TenGoi) + "</small><div class='sdq-qr__ops'>" + o(i, "b", r.b) + "</div></div></div></div>";
                    }).join("") : "<p class='ln-trong'>Hai vai trò giống hệt.</p>") + "</div>";
            }
            function soDoiSS() { var d = []; if (!so) return d; so.ds.forEach(function (r) { if (r.a !== r.a0) d.push({ v: so.x.a.Id, c: r.c, m: r.a }); if (r.b !== r.b0) d.push({ v: so.x.b.Id, c: r.c, m: r.b }); }); return d; }
            function lyDo() { var l = $.trim($h.find(".sdq-hop__gc").val()); if (!l) { bao("Nhập lý do sửa nhóm quyền.", 1); $h.find(".sdq-hop__gc").trigger("focus"); } return l; }
            function sua(loai, ds, nut) {
                var ly = lyDo(); if (!ly) return;
                var $b = $(nut).prop("disabled", true);
                api("rasoat-sua", { Loai: loai, Ds: ds, LyDo: ly }).then(function (d) {
                    so = null; xong("Đã sửa " + ((d && d.SoThayDoi) || 0) + " ô quyền — " + ((d && d.TaiKhoan) || []).length + " người bị ảnh hưởng, có hiệu lực từ lần mở trang kế tiếp. Có thể phục hồi ở tab Lịch sử.", d);
                }, function (m) { $b.prop("disabled", false); bao(m, 1); });
            }
            $h.on("click", "[data-rs]", function () { tab = this.getAttribute("data-rs"); so = null; ve2(); })
              .on("click", "[data-ss]", function () { moSoSanh(capVaiTro()[+this.getAttribute("data-ss")]); })
              .on("click", "[data-h='lui']", function () { so = null; ve2(); })
              .on("change", "[data-h='chikhac']", function () { so.chiKhac = this.checked; var gc = $h.find(".sdq-hop__gc").val(); ve2(); $h.find(".sdq-hop__gc").val(gc); })
              .on("change", "input[data-r]", function () {
                  var r = so.ds[+this.getAttribute("data-r")], k = this.getAttribute("data-k"), b = +this.getAttribute("data-b"), m = r[k];
                  m = this.checked ? (m | b) : (m & ~b);
                  if (b === 1 && !this.checked) m = 0;            // bỏ Xem = bỏ hết thao tác của dòng
                  if (b !== 1 && this.checked) m |= 1;            // có thao tác thì phải có Xem
                  r[k] = m; var gc = $h.find(".sdq-hop__gc").val(), st = $h.find(".sdq-rs__ss").scrollTop(); ve2(); $h.find(".sdq-hop__gc").val(gc); $h.find(".sdq-rs__ss").scrollTop(st);
                  var n = soDoiSS().length; $h.find("[data-h='luuss']").prop("disabled", !n).find("span").text(n);
              })
              .on("click", "[data-h='luuss']", function () { var d = soDoiSS(); if (d.length && confirm("Lưu " + d.length + " ô quyền? Mọi người thuộc vai trò bị sửa đổi quyền theo.")) sua("SUA", d, this); })
              .on("click", "[data-lenh]", function () {
                  var l = this.getAttribute("data-lenh"), chon = $h.find("input[data-ch]:checked").map(function () { return +this.getAttribute("data-ch"); }).get();
                  if (l === "gop") { if (confirm("Gộp mọi dòng quyền trùng?")) sua("GOPTRUNG", [], this); return; }
                  if (!chon.length) return bao("Chọn ít nhất một dòng.", 1);
                  var src = l === "xoamc" ? R.MoCoi : R.ThieuXem;
                  var ds = chon.map(function (i) { var x = src[i]; return { v: x.VaiTroId, c: x.ControllerName, m: l === "themxem" ? (x.Ma | 1) : 0 }; });
                  if (confirm((l === "themxem" ? "Thêm quyền Xem cho " : l === "xoamc" ? "Xoá " : "Bỏ thao tác của ") + ds.length + " dòng?")) sua("SUA", ds, this);
              })
              .on("click", "[data-ph]", function () {
                  if (!confirm("Phục hồi lần sửa này? (ô đã bị sửa tiếp sau đó sẽ bỏ qua)")) return;
                  var $b = $(this).prop("disabled", true);
                  api("rasoat-phuchoi", { Lo: this.getAttribute("data-ph") }).then(function (d) { xong("Đã phục hồi " + ((d && d.DaPhucHoi) || 0) + " ô" + (d && d.BoQua ? ", bỏ qua " + d.BoQua : "") + ".", d); }, function (m) { $b.prop("disabled", false); bao(m, 1); });
              });
            tai2();
        }
        $o.on("change", "[data-l]", function () {
            var k = this.getAttribute("data-l"); loc[k] = this.value;
            if (k === "tk" && loc.tk && loc.goc === "vaitro") { loc.goc = "nguoi"; sel("goc").val("nguoi"); }
            try { localStorage.setItem("sdq:loc", JSON.stringify({ goc: loc.goc })); } catch (e) { }
            ve();
        }).on("click", "[data-v='tai']", function () { mm = null; tai(); })
          .on("click", "[data-v='rasoat']", function () { if (D) hopRaSoat(); });
        napThuVien(function (loi) { if (loi) return el("mm").html("<p class='ln-trong'>" + E(loi) + "</p>"); tai(); });
        w.SBSoDoQuyen.quyenRieng = function (tkId) { if (D && suaQr) hopQuyenRieng(tkId); };
        w.SBSoDoQuyen.raSoat = function () { if (D) hopRaSoat(); };
        w.SBSoDoQuyen.quyenChucNang = function (cn) { if (D && suaQr) hopQuyenCn(cn); };   // 07/12: lối vào từ nơi khác (một chức năng → quyền từng người)
        return { hien: function () { if (mm) setTimeout(mm.fit, 60); } };
    }
    w.SBSoDoQuyen = { mount: mount };
})(window, window.jQuery);
