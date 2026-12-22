/* 12/12/2026 — P2 VÒNG ĐỜI QUYỀN (tab trong /VaiTro, chỉ quản trị hệ thống). SQL: DOCUMENTS/HeThong/vongdoi_quyen_p2_12-12.sql (dbo.sp_HT_VongDoiQuyen)
   gọi /ChamCongNhanVien/ChamNhanhApi/vdq-*; áp mẫu dùng lại /VaiTro/TraCuu/mauvitri-ap (sp_HT_MauViTri_Ap, xoá bộ nhớ quyền FE người bị đổi).
   Dùng: SBVongDoiQuyen.tab($o, "dx" | "nl" | "tn" | "lt")
     dx  Mẫu theo vị trí: gắn mẫu quyền với chức vụ / phòng ban / vị trí (phòng · chức vụ) / loại NV → danh sách người đang khác mẫu → admin bấm Áp (không tự áp)
     nl  Ngoại lệ có hạn: mọi quyền riêng (bớt / cấp thêm) + đặt / bỏ hạn; quá hạn hệ thống tự gỡ (phục hồi được), nhắc trước 7 ngày
     tn  Tách nhiệm: ai vừa Thêm/Sửa vừa Duyệt cùng một màn tài chính / lương — chỉ cảnh báo
     lt  Lưu trữ: vai trò không ai dùng + mẫu cũ → Lưu trữ / Phục hồi */
(function (w, $) {
    "use strict";
    var API = "/ChamCongNhanVien/ChamNhanhApi/";
    function api(l, d) {
        return $.ajax({ url: API + l, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ."); return r.Data; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function apMau(ids, mau, lyDo) {
        return $.ajax({ url: "/VaiTro/TraCuu/mauvitri-ap", type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify({ TaiKhoanIds: ids, Mau: mau, LyDo: lyDo }), dataType: "json", global: false })
            .then(function (r) { if (!r || r.IsSuccess === false || r.Status === false) return $.Deferred().reject((r && (r.Message || r.message)) || "Lỗi máy chủ."); return r; },
                function () { return $.Deferred().reject("Không kết nối được máy chủ."); });
    }
    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    var bo = function (v) { return (w.sbBoDau ? w.sbBoDau(String(v || "")) : String(v || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d")).trim(); };
    function bao(m, loi) { if (w.toastr) toastr[loi ? "error" : "success"](m); else alert(m); }
    var TEN_BIT = [[1, "Xem"], [2, "Thêm"], [4, "Sửa"], [8, "Xoá"], [16, "Duyệt"], [32, "Thống kê"]];
    function bit(m) { return TEN_BIT.filter(function (x) { return (m & x[0]) !== 0; }).map(function (x) { return x[1]; }).join(", "); }
    var LOAI = { CHUCVU: "Chức vụ", PHONGBAN: "Phòng ban", VITRI: "Vị trí (phòng · chức vụ)", LOAINV: "Loại nhân viên" };
    var LOAINV = [[1, "Chính thức"], [2, "Thử việc"], [3, "Cộng tác viên"], [4, "Tập sự"], [5, "Thực tập"], [6, "Không lương"], [7, "Theo ngày"], [8, "Khoán tháng"], [9, "Thời vụ"]];
    var CSS = ".vdq{display:flex;flex-direction:column;gap:12px}.vdq-dau{display:flex;flex-wrap:wrap;align-items:center;gap:8px}" +
        ".vdq-dau .form-control,.vdq-dau .btn{min-height:var(--sb-nut,41px)}.vdq-dau .btn{min-width:max-content}.vdq-ghi{color:var(--text-muted,#6b7280);font-size:13px}" +
        ".vdq-khoi{border:1px solid var(--border-color,#e5e7eb);border-radius:var(--sb-bo-khung,10px);padding:12px;background:var(--card-bg,var(--bg-color,#fff))}" +
        ".vdq-khoi>h3{font-size:15px;margin:0 0 8px;font-weight:600}.vdq-bang{overflow:auto;max-height:60vh}.vdq-bang table{width:100%;border-collapse:collapse}" +
        ".vdq-bang th,.vdq-bang td{padding:6px 8px;border-bottom:1px solid var(--border-color,#e5e7eb);text-align:left;vertical-align:middle;font-size:13px}" +
        ".vdq-bang th{position:sticky;top:0;background:var(--card-bg,var(--bg-color,#fff));z-index:1}.vdq-rong{text-align:center;color:var(--text-muted,#6b7280);padding:24px}" +
        ".vdq-chip{display:inline-block;padding:1px 8px;border-radius:999px;font-size:12px;border:1px solid var(--border-color,#e5e7eb)}" +
        ".vdq-chip--canh{color:var(--color-warning,#b45309);border-color:currentColor}.vdq-chip--bo{color:var(--color-danger,#dc2626);border-color:currentColor}" +
        ".vdq-chip--them{color:var(--color-success,#15803d);border-color:currentColor}.vdq-bang input[type=date]{min-height:36px}";
    function nhungCss() { if (!document.getElementById("vdqCss")) $("<style id='vdqCss'></style>").text(CSS).appendTo("head"); }
    function bang(cot, dong) {
        return "<div class='vdq-bang'><table><thead><tr>" + cot.map(function (c) { return "<th>" + c + "</th>"; }).join("") + "</tr></thead><tbody>" +
            (dong.length ? dong.join("") : "<tr><td class='vdq-rong' colspan='" + cot.length + "'>Không có dữ liệu</td></tr>") + "</tbody></table></div>";
    }

    /* ---------- dx: mẫu theo vị trí + đề xuất ---------- */
    function dx($o) {
        $o.html("<div class='vdq'><div class='vdq-ghi'>Đang tải…</div></div>");
        $.when(api("vdq-gan-ds"), api("vdq-dx")).then(function (g, ds) {
            g = g || {}; ds = ds || [];
            var mau = g.Mau || [], cv = g.ChucVu || [], pb = g.PhongBan || [], gan = g.Gan || [];
            var opMau = "<option value=''>— chọn mẫu quyền —</option>" + mau.map(function (m) { return "<option value='" + m.Id + "'>" + esc(m.Ten) + "</option>"; }).join("");
            function opDs(a) { return "<option value=''>— chọn —</option>" + a.map(function (x) { return "<option value='" + x.Id + "'>" + esc(x.TenGoi) + "</option>"; }).join(""); }
            var h = "<div class='vdq'>" +
                "<div class='vdq-ghi'><i class='fas fa-info-circle'></i> Gắn mẫu quyền với vị trí để hệ thống <b>đề xuất</b> bộ quyền đúng cho từng người (kể cả tài khoản mới, người đổi vị trí). Không tự áp — quản trị bấm Áp. Ưu tiên: Vị trí › Chức vụ › Loại NV › Phòng ban.</div>" +
                "<div class='vdq-khoi'><h3>Mẫu đang gắn</h3><div class='vdq-dau'>" +
                "<select class='form-control' data-k='loai' style='max-width:220px'>" + Object.keys(LOAI).map(function (k) { return "<option value='" + k + "'>" + LOAI[k] + "</option>"; }).join("") + "</select>" +
                "<select class='form-control' data-k='pb' style='max-width:260px' hidden>" + opDs(pb) + "</select>" +
                "<select class='form-control' data-k='dt' style='max-width:260px'>" + opDs(cv) + "</select>" +
                "<select class='form-control' data-k='mau' style='max-width:320px'>" + opMau + "</select>" +
                "<button type='button' class='btn btn-light border' data-gan><i class='fas fa-link mr-1'></i>Gắn mẫu</button></div>" +
                bang(["Gắn theo", "Đối tượng", "Mẫu quyền", "Người sửa", ""], gan.map(function (x) {
                    return "<tr><td>" + esc(LOAI[x.Loai] || x.Loai) + "</td><td>" + esc(x.TenDoiTuong || x.DoiTuong) + "</td><td>" + esc(x.TenMau) + "</td><td>" + esc(x.NguoiSua) + " · " + esc(x.NgaySua) + "</td>" +
                        "<td><button type='button' class='btn btn-light border btn-sm' title='Bỏ gắn' data-bo='" + esc(x.Loai) + "|" + esc(x.DoiTuong) + "'><i class='fas fa-times'></i></button></td></tr>";
                })) + "</div>" +
                "<div class='vdq-khoi'><h3>Đề xuất đổi bộ quyền <span class='vdq-chip vdq-chip--canh'>" + ds.length + " người</span></h3>" +
                "<div class='vdq-dau'><input class='form-control' data-k='tim' placeholder='Tìm người / mẫu…' style='max-width:280px'>" +
                "<button type='button' class='btn btn-light border' data-ap-chon " + (ds.length ? "" : "disabled") + "><i class='fas fa-check-double mr-1'></i>Áp mẫu cho người đã chọn</button>" +
                "<span class='vdq-ghi'>Áp = đặt vai trò chính + nhóm đúng như mẫu; quyền riêng từng người giữ nguyên; phục hồi được ở Phân quyền từng người.</span></div>" +
                bang(["<input type='checkbox' data-tatca aria-label='Chọn tất cả'>", "Người", "Chức vụ · Phòng", "Đang có", "Mẫu theo vị trí", ""], ds.map(function (x, i) {
                    return "<tr data-i='" + i + "' data-tim='" + esc(bo(x.UserName + " " + x.HoTen + " " + x.TenMau + " " + x.ChucVu + " " + x.PhongBan)) + "'><td><input type='checkbox' data-chon='" + i + "'></td>" +
                        "<td><b>" + esc(x.HoTen) + "</b><br><small>" + esc(x.UserName) + "</small></td><td>" + esc(x.ChucVu || "—") + "<br><small>" + esc(x.PhongBan || "") + "</small></td>" +
                        "<td>" + esc(x.VaiTroHienTai || "—") + (x.NhomHienTai ? "<br><small>+ " + esc(x.NhomHienTai) + "</small>" : "") + "</td>" +
                        "<td>" + esc(x.TenMau) + "<br><small>theo " + esc(LOAI[x.GanTheo] || x.GanTheo) + "</small></td>" +
                        "<td><button type='button' class='btn btn-light border btn-sm' data-ap='" + i + "'>Áp</button></td></tr>";
                })) + "</div></div>";
            $o.html(h);
            var $l = $o.find("[data-k=loai]"), $dt = $o.find("[data-k=dt]"), $pb = $o.find("[data-k=pb]");
            $l.on("change", function () {
                var v = this.value; $pb.prop("hidden", v !== "VITRI");
                $dt.html(v === "PHONGBAN" ? opDs(pb) : v === "LOAINV" ? "<option value=''>— chọn —</option>" + LOAINV.map(function (x) { return "<option value='" + x[0] + "'>" + x[1] + "</option>"; }).join("") : opDs(cv));
            });
            $o.find("[data-gan]").on("click", function () {
                var loai = $l.val(), d = $dt.val(), m = $o.find("[data-k=mau]").val();
                if (loai === "VITRI") d = $pb.val() && d ? $pb.val() + "|" + d : "";
                if (!d || !m) return bao("Chọn đối tượng và mẫu quyền.", 1);
                api("vdq-gan-luu", { Loai: loai, DoiTuong: d, MauId: m }).then(function () { bao("Đã gắn mẫu."); dx($o); }, function (e) { bao(e, 1); });
            });
            $o.find("[data-bo]").on("click", function () {
                var p = this.getAttribute("data-bo").split("|"), dt = p.slice(1).join("|");
                api("vdq-gan-luu", { Loai: p[0], DoiTuong: dt, MauId: "" }).then(function () { dx($o); }, function (e) { bao(e, 1); });
            });
            $o.find("[data-k=tim]").on("input", function () { var t = bo(this.value); $o.find("tr[data-tim]").each(function () { this.hidden = !!t && this.getAttribute("data-tim").indexOf(t) < 0; }); });
            $o.find("[data-tatca]").on("change", function () { $o.find("tr[data-tim]:not([hidden]) [data-chon]").prop("checked", this.checked); });
            function ap(chon) {
                if (!chon.length) return bao("Chọn ít nhất một người.", 1);
                var theoMau = {}; chon.forEach(function (x) { (theoMau[x.MauId] = theoMau[x.MauId] || []).push(x.TaiKhoanId); });
                if (!confirm("Áp mẫu quyền cho " + chon.length + " người? (đặt vai trò chính + nhóm theo mẫu, quyền riêng giữ nguyên, phục hồi được)")) return;
                var vl = Object.keys(theoMau).map(function (m) { return apMau(theoMau[m], m, "Đề xuất theo vị trí (P2-1)"); });
                $.when.apply($, vl).then(function () { bao("Đã áp mẫu."); dx($o); }, function (e) { bao(e, 1); dx($o); });
            }
            $o.find("[data-ap]").on("click", function () { ap([ds[+this.getAttribute("data-ap")]]); });
            $o.find("[data-ap-chon]").on("click", function () { ap($o.find("[data-chon]:checked").map(function () { return ds[+this.getAttribute("data-chon")]; }).get()); });
        }, function (e) { $o.html("<div class='vdq-rong'>" + esc(e) + "</div>"); });
    }

    /* ---------- nl: ngoại lệ có hạn ---------- */
    function nl($o) {
        $o.html("<div class='vdq'><div class='vdq-ghi'>Đang tải…</div></div>");
        api("vdq-nl-ds").then(function (ds) {
            ds = ds || []; var soHan = ds.filter(function (x) { return x.HetHan; }).length, nay = new Date().toISOString().slice(0, 10);
            $o.html("<div class='vdq'><div class='vdq-ghi'><i class='fas fa-info-circle'></i> Ngoại lệ = quyền riêng từng người (bớt / cấp thêm ngoài vai trò, nhóm). Đặt hạn để ngoại lệ tự gỡ khi hết hạn — quản trị được nhắc trước 7 ngày; sau khi gỡ vẫn phục hồi được ở Phân quyền từng người. Để trống = không thời hạn.</div>" +
                "<div class='vdq-dau'><input class='form-control' data-k='tim' placeholder='Tìm người / chức năng…' style='max-width:280px'>" +
                "<label class='mb-0' style='display:flex;align-items:center;gap:6px;min-height:41px'><input type='checkbox' data-k='han'> Chỉ ngoại lệ có hạn (" + soHan + ")</label>" +
                "<span class='vdq-chip'>" + ds.length + " ngoại lệ</span></div>" +
                bang(["Người", "Chức năng", "Ngoại lệ", "Hạn", "Lý do", ""], ds.map(function (x, i) {
                    return "<tr data-i='" + i + "' data-co-han='" + (x.HetHan ? 1 : 0) + "' data-tim='" + esc(bo(x.UserName + " " + x.HoTen + " " + x.TenGoi + " " + x.ControllerName)) + "'>" +
                        "<td><b>" + esc(x.HoTen) + "</b><br><small>" + esc(x.UserName) + "</small></td><td>" + esc(x.TenGoi || x.ControllerName) + "</td>" +
                        "<td>" + (x.MaBo ? "<span class='vdq-chip vdq-chip--bo'>Bớt: " + esc(bit(x.MaBo)) + "</span> " : "") + (x.MaThem ? "<span class='vdq-chip vdq-chip--them'>Thêm: " + esc(bit(x.MaThem)) + "</span>" : "") + "</td>" +
                        "<td><input type='date' class='form-control' data-han='" + i + "' min='" + nay + "' value='" + esc(x.HetHan || "") + "' style='max-width:170px'></td>" +
                        "<td><small>" + esc(x.LyDo || "") + "</small></td><td><button type='button' class='btn btn-light border btn-sm' data-luu='" + i + "'>Lưu hạn</button></td></tr>";
                })) + "</div>");
            function loc() {
                var t = bo($o.find("[data-k=tim]").val()), chiHan = $o.find("[data-k=han]").prop("checked");
                $o.find("tr[data-tim]").each(function () { this.hidden = (!!t && this.getAttribute("data-tim").indexOf(t) < 0) || (chiHan && this.getAttribute("data-co-han") !== "1"); });
            }
            $o.find("[data-k=tim]").on("input", loc); $o.find("[data-k=han]").on("change", loc);
            $o.find("[data-luu]").on("click", function () {
                var i = +this.getAttribute("data-luu"), x = ds[i], v = $o.find("[data-han='" + i + "']").val() || "";
                api("vdq-nl-han", { TaiKhoanId: x.TaiKhoanId, ControllerName: x.ControllerName, HetHan: v }).then(function () { bao(v ? "Đã đặt hạn." : "Đã bỏ hạn."); nl($o); }, function (e) { bao(e, 1); });
            });
        }, function (e) { $o.html("<div class='vdq-rong'>" + esc(e) + "</div>"); });
    }

    /* ---------- tn: tách nhiệm ---------- */
    function tn($o) {
        $o.html("<div class='vdq'><div class='vdq-ghi'>Đang tải…</div></div>");
        api("vdq-tn").then(function (ds) {
            ds = ds || []; var g = {}, thu = [];
            ds.forEach(function (x) { if (!g[x.UserName]) { g[x.UserName] = { x: x, man: [] }; thu.push(x.UserName); } g[x.UserName].man.push(x); });
            var soNg = thu.filter(function (u) { return !g[u].x.LaDieuHanh; }).length;
            $o.html("<div class='vdq'><div class='vdq-ghi'><i class='fas fa-info-circle'></i> Tách nhiệm (SoD): một người vừa <b>lập / sửa</b> vừa <b>duyệt</b> cùng một màn tài chính / lương thì tự duyệt được phiếu mình lập. Chỉ cảnh báo — chỉnh ở Phân quyền từng người hoặc nhóm quyền nếu cần.</div>" +
                "<div class='vdq-dau'><span class='vdq-chip vdq-chip--canh'>" + soNg + " người cần xem</span><span class='vdq-chip'>" + (thu.length - soNg) + " điều hành / quản trị</span>" +
                "<input class='form-control' data-k='tim' placeholder='Tìm người / màn…' style='max-width:280px'></div>" +
                bang(["Người", "Màn vừa lập/sửa vừa duyệt", ""], thu.map(function (u) {
                    var a = g[u];
                    return "<tr data-tim='" + esc(bo(u + " " + a.x.HoTen + " " + a.man.map(function (m) { return m.TenGoi; }).join(" "))) + "'><td><b>" + esc(a.x.HoTen) + "</b><br><small>" + esc(u) + "</small></td>" +
                        "<td>" + a.man.map(function (m) { return "<span class='vdq-chip' title='" + esc(bit(m.Ma)) + "'>" + esc(m.TenGoi) + "</span>"; }).join(" ") + "</td>" +
                        "<td>" + (a.x.LaDieuHanh ? "<span class='vdq-chip'>Điều hành / quản trị</span>" : "<a class='btn btn-light border btn-sm' href='#phan-quyen-ca-nhan=" + esc(a.x.TaiKhoanId) + "'>Xem quyền</a>") + "</td></tr>";
                })) + "</div>");
            $o.find("[data-k=tim]").on("input", function () { var t = bo(this.value); $o.find("tr[data-tim]").each(function () { this.hidden = !!t && this.getAttribute("data-tim").indexOf(t) < 0; }); });
        }, function (e) { $o.html("<div class='vdq-rong'>" + esc(e) + "</div>"); });
    }

    /* ---------- lt: lưu trữ ---------- */
    function lt($o) {
        $o.html("<div class='vdq'><div class='vdq-ghi'>Đang tải…</div></div>");
        api("vdq-lt-ds").then(function (d) {
            d = d || {}; var vt = d.VaiTro || [], da = d.VaiTroDaLuu || [], mau = d.Mau || [];
            $o.html("<div class='vdq'><div class='vdq-ghi'><i class='fas fa-info-circle'></i> Lưu trữ để danh sách vai trò / mẫu gọn hơn. Chỉ lưu trữ được vai trò không ai dùng (không tài khoản, không nhóm, không mẫu); phục hồi bất cứ lúc nào, dòng quyền giữ nguyên.</div>" +
                "<div class='vdq-khoi'><h3>Vai trò không ai dùng <span class='vdq-chip'>" + vt.length + "</span></h3>" +
                bang(["Vai trò", "Ngày tạo", "Số dòng quyền", ""], vt.map(function (x) {
                    return "<tr><td>" + esc(x.TenGoi) + "</td><td>" + esc(x.NgayTao) + "</td><td>" + x.SoDongQuyen + "</td><td><button type='button' class='btn btn-light border btn-sm' data-lt='VAITRO|" + x.Id + "|0'>Lưu trữ</button></td></tr>";
                })) + "</div>" +
                "<div class='vdq-khoi'><h3>Vai trò đã lưu trữ <span class='vdq-chip'>" + da.length + "</span></h3>" +
                bang(["Vai trò", "Lưu trữ bởi", ""], da.map(function (x) {
                    return "<tr><td>" + esc(x.TenGoi) + "</td><td>" + esc(String(x.NguoiXoa || "").replace(/^luutru:/, "")) + " · " + esc(x.NgayXoa) + "</td><td><button type='button' class='btn btn-light border btn-sm' data-lt='VAITRO|" + x.Id + "|1'>Phục hồi</button></td></tr>";
                })) + "</div>" +
                "<div class='vdq-khoi'><h3>Mẫu quyền theo vị trí</h3>" +
                bang(["Mẫu", "Đang gắn vị trí", "Trạng thái", ""], mau.map(function (x) {
                    return "<tr><td>" + esc(x.Ten) + "</td><td>" + x.SoGan + "</td><td>" + (x.IsLuuTru ? "<span class='vdq-chip'>Đã lưu trữ</span>" : "Đang dùng") + "</td>" +
                        "<td><button type='button' class='btn btn-light border btn-sm' data-lt='MAU|" + x.Id + "|" + (x.IsLuuTru ? 1 : 0) + "'" + (!x.IsLuuTru && x.SoGan ? " disabled title='Bỏ gắn vị trí trước'" : "") + ">" + (x.IsLuuTru ? "Phục hồi" : "Lưu trữ") + "</button></td></tr>";
                })) + "</div></div>");
            $o.find("[data-lt]").on("click", function () {
                var p = this.getAttribute("data-lt").split("|");
                api("vdq-lt", { Loai: p[0], Id: p[1], PhucHoi: p[2] === "1" ? 1 : 0 }).then(function () { bao(p[2] === "1" ? "Đã phục hồi." : "Đã lưu trữ."); lt($o); }, function (e) { bao(e, 1); });
            });
        }, function (e) { $o.html("<div class='vdq-rong'>" + esc(e) + "</div>"); });
    }

    w.SBVongDoiQuyen = { tab: function ($o, loai) { nhungCss(); ({ dx: dx, nl: nl, tn: tn, lt: lt }[loai] || dx)($o); return { hien: function () { } }; } };
})(window, jQuery);
