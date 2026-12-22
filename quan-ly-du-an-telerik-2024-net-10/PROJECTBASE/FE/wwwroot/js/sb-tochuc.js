/* sb-tochuc.js (03/12/2026) — theo mẫu Figma, màu theo theme (var(--primary-color)):
   - SBToChuc.khaiBao(el)        : Khai báo tổ chức — 4 khối Các phòng · Loại hợp đồng · Chức vụ · Vị trí việc làm + đính kèm GPKD/Điều lệ + nhật ký
                                   POST /ThongTinNhanSu/TcApi/{doc|luu|lich-su} → BE api/thongtinnhansu/tochuc-* (quyền dùng chung «Thông tin nhân sự»)
   - SBToChuc.hsqt(el, duAnId)   : Phiếu giao nhận hồ sơ quyết toán — danh sách dự án + phiếu 3 tab (đã nộp / còn thiếu / đề nghị bổ sung), xuất Excel
                                   POST /HoSoDuAn/QtApi/{hsqt-ds|hsqt-doc|hsqt-luu} → BE api/hosoduan/hsqt-* (quyền dùng chung «Hồ sơ dự án»; trong phân hệ Dự án /QuanLyDuAn/HoSoQuyetToan)
   Đính kèm dùng SBKT.dinhKem (KT_DINHKEM, RefType DONVI / HSQT). */
(function () {
    if (window.SBToChuc) return;
    function E(s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, kieu) { if (window.toastr && toastr[kieu || "info"]) toastr[kieu || "info"](m); else if (window.notification && notification.show) notification.show({ message: m }, kieu || "info"); else alert(m); }
    function goi(url, obj) {
        return $.ajax({ url: url, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(obj || {}) }).then(function (r) {
            if (!r || !r.IsSuccess) return $.Deferred().reject((r && r.Message) || "Lỗi máy chủ.").promise();
            return r.Data;
        }, function (x) { return $.Deferred().reject("Không kết nối được máy chủ (" + (x && x.status) + ").").promise(); });
    }
    function ngay(v) { if (!v) return ""; var d = new Date(v); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function ngayIso(v) { if (!v) return ""; var d = new Date(v); return isNaN(d) ? "" : d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
    function tien(v) { return v == null || v === "" ? "" : Math.round(+v).toLocaleString("vi-VN"); }
    // hộp xác nhận / nhập (có nút đóng)
    function hop(tieuDe, noiDung, nutOk) {
        var d = $.Deferred();
        var $h = $("<div class='stc-man' role='dialog' aria-modal='true'><div class='stc-hop'><div class='stc-hop-dau'><b>" + E(tieuDe) + "</b><button type='button' class='stc-dong' aria-label='Đóng'>&times;</button></div><div class='stc-hop-than'>" + noiDung + "</div>" +
            "<div class='stc-hop-chan'><button type='button' class='stc-nut stc-huy'>Huỷ</button><button type='button' class='stc-nut is-chinh stc-ok'>" + E(nutOk || "Đồng ý") + "</button></div></div></div>").appendTo("body");
        function dong(v) { $h.remove(); v ? d.resolve(v) : d.reject(); }
        $h.on("click", ".stc-dong,.stc-huy", function () { dong(null); });
        $h.on("click", function (e) { if (e.target === $h[0]) dong(null); });
        $h.on("keydown", function (e) { if (e.key === "Escape") dong(null); if (e.key === "Enter" && e.target.tagName !== "TEXTAREA") $h.find(".stc-ok").click(); });
        $h.on("click", ".stc-ok", function () { var o = {}; $h.find("[data-f]").each(function () { o[$(this).data("f")] = $(this).val(); }); dong(o); });
        setTimeout(function () { $h.find("input,select").first().focus(); }, 30);
        return d.promise();
    }

    // ============================== (A) KHAI BÁO TỔ CHỨC ==============================
    var KHOI = [
        { k: "Phong", loai: "PHONG", ten: "Các phòng", icon: "fa-sitemap", them: "Thêm phòng", phu: function (x) { return x.SoLuongDinhBien ? "Định biên " + x.SoLuongDinhBien : ""; } },
        { k: "LoaiHD", loai: "LOAIHD", ten: "Loại hợp đồng", icon: "fa-file-contract", them: "Thêm loại hợp đồng", phu: function (x) { return x.GhiChu || ""; } },
        { k: "ChucVu", loai: "CHUCVU", ten: "Chức vụ", icon: "fa-user-tie", them: "Thêm chức vụ", phu: function (x) { return [x.CapDo ? "Cấp " + x.CapDo : "", x.TenVTVL ? "VTVL: " + x.TenVTVL : ""].filter(Boolean).join(" · "); } },
        { k: "VTVL", loai: "VTVL", ten: "Vị trí việc làm", icon: "fa-briefcase", them: "Thêm vị trí việc làm", phu: function (x) { return [x.SoChucVu ? x.SoChucVu + " chức vụ" : "", x.SoBacLuong ? x.SoBacLuong + " bậc" : "", x.Bac1 ? "Bậc 1: " + (+x.Bac1).toFixed(2) : ""].filter(Boolean).join(" · "); } }
    ];
    function khaiBao(el) {
        var $r = $(el), st = { donViId: null, d: null };
        function tai() {
            $r.find(".stc-khoi-ds").html("<div class='stc-rong'>Đang tải…</div>");
            goi("/ThongTinNhanSu/TcApi/doc", { DonViId: st.donViId }).then(function (d) { st.d = d; st.donViId = d.DonVi && d.DonVi.DonViId; ve(); }, function (m) { $r.html("<div class='stc-loi'>" + E(m) + "</div>"); });
        }
        function ve() {
            var d = st.d, dv = d.DonVi || {}, co = !!dv.CoSua && window.SBTC_SUA !== false;
            var h = "<div class='stc'><div class='stc-thanh stc-thanh-dv'><span class='stc-nhan-o'>Đơn vị</span>" +
                "<select class='stc-o stc-donvi' aria-label='Đơn vị'>" + (d.CacDonVi || []).map(function (x) { return "<option value='" + x.Id + "'" + (String(x.Id).toLowerCase() === String(dv.DonViId).toLowerCase() ? " selected" : "") + ">" + E((x.TenGoi || "").trim()) + "</option>"; }).join("") + "</select>" +
                "<div class='stc-phai'><button type='button' class='stc-nut stc-dk' data-t='GPKD'><i class='fas fa-paperclip'></i>Giấy phép kinh doanh</button>" +
                "<button type='button' class='stc-nut stc-dk' data-t='DIEULE'><i class='fas fa-paperclip'></i>Điều lệ công ty</button>" +
                "<button type='button' class='stc-nut stc-ls'><i class='fas fa-history'></i>Nhật ký</button></div></div>" +
                "<div class='stc-dv'><span><b>" + E((dv.TenDonVi || "").trim()) + "</b></span>" + (dv.MaSoThue ? "<span>MST: " + E(dv.MaSoThue) + "</span>" : "") + (dv.NguoiDaiDien ? "<span>Đại diện: " + E(dv.NguoiDaiDien) + "</span>" : "") + (dv.DiaChi ? "<span>" + E(dv.DiaChi) + "</span>" : "") +
                (co ? "" : "<span class='stc-chi-xem'><i class='fas fa-lock'></i> Chỉ xem — cần quyền cập nhật «Thông tin nhân sự»</span>") + "</div><div class='stc-luoi'>";
            KHOI.forEach(function (k) {
                var ds = d[k.k] || [], tong = ds.reduce(function (s, x) { return s + (+x.SoNhanSu || 0); }, 0);
                h += "<section class='stc-khoi' data-loai='" + k.loai + "'><div class='stc-khoi-dau'><i class='fas " + k.icon + "'></i><b>" + k.ten + "</b><span class='stc-dem'>" + ds.length + "</span>" +
                    "<small>" + tong + " nhân sự đang làm</small>" + (co ? "<button type='button' class='stc-them' title='" + k.them + "' aria-label='" + k.them + "'><i class='fas fa-plus'></i></button>" : "") + "</div><ul class='stc-khoi-ds'>" +
                    (ds.length ? ds.map(function (x) {
                        var p = k.phu(x);
                        return "<li data-id='" + x.Id + "'><span class='stc-ma'>" + E(x.Ma || "") + "</span><span class='stc-ten'>" + E(x.Ten) + (p ? "<small>" + E(p) + "</small>" : "") + "</span>" +
                            "<span class='stc-so" + (x.SoNhanSu ? "" : " is-0") + "' title='Nhân sự đang làm'>" + (x.SoNhanSu || 0) + "</span>" +
                            (co ? "<button type='button' class='stc-ic stc-sua' title='Sửa' aria-label='Sửa'><i class='fas fa-pen'></i></button><button type='button' class='stc-ic stc-xoa' title='" + (x.SoNhanSu || x.SoChucVu ? "Đang dùng — không xoá được" : "Xoá") + "' aria-label='Xoá'" + (x.SoNhanSu || x.SoChucVu ? " disabled" : "") + "><i class='fas fa-trash'></i></button>" : "") + "</li>";
                    }).join("") : "<li class='stc-rong'>Chưa khai báo</li>") + "</ul></section>";
            });
            $r.html(h + "</div><p class='stc-ghi'>Số nhân sự tính theo người đang làm hôm nay (đợt làm việc). Mục đang dùng không xoá được. Danh mục này dùng chung cho hồ sơ nhân sự, thang bảng lương và phân quyền.</p></div>");
        }
        function timMuc(loai, id) { var k = KHOI.filter(function (x) { return x.loai === loai; })[0]; return (st.d[k.k] || []).filter(function (x) { return String(x.Id) === String(id); })[0]; }
        function form(loai, x) {
            x = x || {};
            var h = "<label class='stc-nhan'>Tên<input class='stc-o' data-f='Ten' value='" + E(x.Ten || "") + "' maxlength='300'></label>" +
                "<label class='stc-nhan'>Mã <small>(để trống tự sinh)</small><input class='stc-o' data-f='Ma' value='" + E(x.Ma || "") + "' maxlength='100'></label>";
            if (loai === "PHONG") h += "<label class='stc-nhan'>Định biên (người)<input type='number' min='0' class='stc-o' data-f='SoLuongDinhBien' value='" + E(x.SoLuongDinhBien == null ? "" : x.SoLuongDinhBien) + "'></label>";
            if (loai === "CHUCVU") h += "<label class='stc-nhan'>Cấp độ<input type='number' min='1' class='stc-o' data-f='CapDo' value='" + E(x.CapDo == null ? "" : x.CapDo) + "'></label>" +
                "<label class='stc-nhan'>Vị trí việc làm (thang lương)<select class='stc-o' data-f='VTVLId'><option value=''>— chưa gắn —</option>" + (st.d.VTVL || []).map(function (v) { return "<option value='" + v.Id + "'" + (String(v.Id) === String(x.ThangBangLuongVTVLId) ? " selected" : "") + ">" + E(v.Ten) + "</option>"; }).join("") + "</select></label>";
            return h;
        }
        function luu(o) {
            return goi("/ThongTinNhanSu/TcApi/luu", { Json: JSON.stringify(o) }).then(function () { bao("Đã lưu.", "success"); tai(); }, function (m) { bao(m, "error"); });
        }
        $r.on("change", ".stc-donvi", function () { st.donViId = this.value; tai(); });
        $r.on("click", ".stc-them", function () {
            var loai = $(this).closest(".stc-khoi").data("loai"), k = KHOI.filter(function (x) { return x.loai === loai; })[0];
            hop(k.them, form(loai), "Thêm").then(function (o) { o.Loai = loai; o.DonViId = st.donViId; luu(o); });
        });
        $r.on("click", ".stc-sua", function () {
            var loai = $(this).closest(".stc-khoi").data("loai"), id = $(this).closest("li").data("id"), x = timMuc(loai, id);
            hop("Sửa — " + x.Ten, form(loai, x), "Lưu").then(function (o) { o.Loai = loai; o.Id = id; luu(o); });
        });
        $r.on("click", ".stc-xoa", function () {
            var loai = $(this).closest(".stc-khoi").data("loai"), id = $(this).closest("li").data("id"), x = timMuc(loai, id);
            hop("Xoá mục", "<p>Xoá «<b>" + E(x.Ten) + "</b>»? Mục bị ẩn khỏi danh mục (xoá mềm), vẫn xem được trong Nhật ký.</p>", "Xoá").then(function () { luu({ Loai: loai, Id: id, Xoa: 1 }); });
        });
        $r.on("click", ".stc-dk", function () {
            if (!window.SBKT) { bao("Chưa nạp công cụ đính kèm.", "warning"); return; }
            var t = $(this).data("t"), dv = st.d.DonVi || {};
            // RefId = Id đơn vị; tách GPKD / Điều lệ bằng tiêu đề + ghi chú tệp (cùng RefType DONVI)
            SBKT.dinhKem("DONVI", dv.DonViId, (t === "GPKD" ? "Giấy phép kinh doanh" : "Điều lệ công ty") + " — " + (dv.TenDonVi || "").trim());
        });
        $r.on("click", ".stc-ls", function () {
            goi("/ThongTinNhanSu/TcApi/lich-su", {}).then(function (ds) {
                var TEN = { PHONG: "Phòng", LOAIHD: "Loại HĐ", CHUCVU: "Chức vụ", VTVL: "VTVL" }, HD = { THEM: "Thêm", SUA: "Sửa", XOA: "Xoá" };
                hop("Nhật ký khai báo tổ chức", ds && ds.length ? "<div class='stc-ls-boc'><table class='stc-bang'><thead><tr><th>Lúc</th><th>Người</th><th>Danh mục</th><th>Thao tác</th><th>Trước</th><th>Sau</th></tr></thead><tbody>" +
                    ds.map(function (x) { return "<tr><td>" + ngay(x.NgaySua) + " " + new Date(x.NgaySua).toTimeString().slice(0, 5) + "</td><td>" + E(x.NguoiSua) + "</td><td>" + (TEN[x.Loai] || x.Loai) + "</td><td>" + (HD[x.HanhDong] || x.HanhDong) + "</td><td>" + E(x.GiaTriCu || "") + "</td><td>" + E(x.GiaTriMoi || "") + "</td></tr>"; }).join("") +
                    "</tbody></table></div>" : "<p>Chưa có thay đổi.</p>", "Đóng").then(function () { }, function () { });
            }, function (m) { bao(m, "error"); });
        });
        tai();
    }

    // ============================== (B) PHIẾU GIAO NHẬN HỒ SƠ QUYẾT TOÁN ==============================
    var NHOM = [{ k: "NOP", ds: "DaNop", ten: "I. Hồ sơ đã nộp" }, { k: "THIEU", ds: "ConThieu", ten: "II. Hồ sơ còn thiếu" }, { k: "BOSUNG", ds: "BoSung", ten: "III. Hồ sơ đề nghị bổ sung" }];
    var TT = ["Đang lập", "Đang quyết toán", "Đã quyết toán"];
    var TEN_NGUON = { VANBAN: "Quản lý văn bản", HOSODUAN: "Hồ sơ dự án", PHAPLY: "Hồ sơ pháp lý", HOPDONG: "Hợp đồng", PHULUC: "Phụ lục HĐ", NGHIEMTHU: "Nghiệm thu" };
    function boDau(s) { return String(s || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d").replace(/Đ/g, "D").toLowerCase(); }
    // Gợi ý mục danh mục hồ sơ quyết toán (theo ThuTu DUAN_HSQT_MAU) từ nội dung / loại nguồn — người dùng sửa lại được
    function goiYMau(x, mau) {
        var t = boDau((x.NoiDung || "") + " " + (x.Loai || "")), tt = null;
        if (/to trinh/.test(t) && /quyet toan/.test(t)) tt = 1;
        else if (/bao cao quyet toan/.test(t)) tt = 2;
        else if (/kiem toan/.test(t)) tt = 11;
        else if (/thanh tra|ket luan/.test(t)) tt = 12;
        else if (/lua chon nha thau|trung thau|ket qua lua chon/.test(t)) tt = 4;
        else if (/quyet dinh/.test(t) && /(chu truong|phe duyet|dau tu|du an)/.test(t)) tt = 3;
        else if (x.NguonLoai === "NGHIEMTHU" || /nghiem thu/.test(t)) tt = 6;
        else if (/ban giao/.test(t)) tt = 7;
        else if (/thanh ly|xac nhan khoi luong/.test(t)) tt = 8;
        else if (x.NguonLoai === "HOPDONG" || x.NguonLoai === "PHULUC" || /hop dong|phu luc/.test(t)) tt = 5;
        else if (/thanh toan|hoa don|giai ngan/.test(t)) tt = 9;
        else if (/hoan cong/.test(t)) tt = 10;
        var m = tt && (mau || []).filter(function (z) { return z.ThuTu === tt; })[0];
        return m ? String(m.Id) : "";
    }
    function hsqt(el, duAnId) {
        var $r = $(el), st = { tt: "", duAnId: duAnId || null, d: null, tab: "NOP", doi: {}, moi: 0 };
        // Danh sách: tải 1 lần, LỌC NHANH bằng chip có số đếm + GOM NHÓM (chủ đầu tư / trạng thái) có dòng cộng nhóm + tìm kiếm (03/12)
        var LOC_HS = [["", "Tất cả", function () { return true; }], ["0", "Đang lập", function (x) { return so(x.TrangThai) === 0; }], ["1", "Đang quyết toán", function (x) { return so(x.TrangThai) === 1; }],
                      ["2", "Đã quyết toán", function (x) { return so(x.TrangThai) === 2; }], ["thieu", "Còn thiếu hồ sơ", function (x) { return so(x.TrangThai) < 2 && so(x.SoConThieu) > 0; }]];
        var NHOM_HS = { "": null, cdt: function (x) { return x.ChuDauTu || "(chưa có chủ đầu tư)"; }, tt: function (x) { return TT[so(x.TrangThai)]; } };
        function so(v) { v = +v; return isFinite(v) ? v : 0; }
        function trangDs() {
            $r.html("<div class='stc'><div class='stc-thanh'>" +
                "<input type='search' class='stc-o stc-tim' placeholder='Tìm mã, tên dự án, chủ đầu tư…' aria-label='Tìm' style='flex:0 1 260px'>" +
                "<select class='stc-o stc-nhom' aria-label='Gom nhóm'><option value=''>Không gom nhóm</option><option value='cdt'>Nhóm theo chủ đầu tư</option><option value='tt'>Nhóm theo trạng thái</option></select>" +
                "<div class='stc-phai'><span class='stc-chon-boc' title='Chọn dự án để lập / mở phiếu'><select class='stc-o stc-chon-da' aria-label='Chọn dự án để lập hoặc mở phiếu'><option value=''>＋ Lập / mở phiếu cho dự án…</option></select></span></div></div>" +
                "<div class='stc-chips' role='group' aria-label='Lọc nhanh'></div>" +
                "<div class='stc-bang-boc'><table class='stc-bang'><thead><tr><th style='width:48px'>STT</th><th style='width:34%'>Dự án</th><th>Chủ đầu tư</th><th>Số phiếu</th><th>Ngày lập</th><th>Đã nộp</th><th>Còn thiếu</th><th>Đề nghị BS</th><th>Trạng thái</th><th>Giá trị QT</th></tr></thead>" +
                "<tbody class='stc-ds-than'><tr><td colspan='10' class='stc-rong'><span class='sbm-rong-o'>Đang tải…</span></td></tr></tbody></table></div></div>");
            $r.find(".stc-nhom").val(st.nhom || "");
            goi("/HoSoDuAn/QtApi/hsqt-ds", { TrangThai: null }).then(function (kq) {
                st.dsPhieu = kq.Phieu || [];
                // Ô chọn có tìm kiếm, khung xổ giới hạn (không dùng <select> gốc: xổ hàng trăm dự án tràn cả màn hình)
                var $c = $r.find("select.stc-chon-da"), dsDa = (kq.DuAn || []).map(function (x) { return { v: String(x.Id), t: x.MaDuAn + " — " + x.TenDuAn + (x.CoPhieu ? " ✓" : "") }; });
                if ($.fn.kendoDropDownList) {
                    $c.empty().kendoDropDownList({ dataSource: dsDa, dataTextField: "t", dataValueField: "v", optionLabel: { t: "＋ Lập / mở phiếu cho dự án…", v: "" }, filter: "contains", height: 320, autoWidth: false,
                        noDataTemplate: "Không có dự án phù hợp", change: function () { if (this.value()) moPhieu(this.value()); } });
                    var w = $c.data("kendoDropDownList"); if (w && w.list) w.list.addClass("stc-da-pop").css({ width: "min(560px, calc(100vw - 40px))" });
                } else $c.append(dsDa.map(function (x) { return "<option value='" + E(x.v) + "'>" + E(x.t) + "</option>"; }).join(""));
                veDs();
            }, function (m) { $r.find(".stc-ds-than").html("<tr><td colspan='10' class='stc-loi'>" + E(m) + "</td></tr>"); });
        }
        function veDs() {
            var q = (st.tim || "").toLowerCase(), l0 = (st.dsPhieu || []).filter(function (x) { return !q || sbCo([x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.SoPhieu].join(" "), q); });
            $r.find(".stc-chips").html(LOC_HS.map(function (c) { var n = l0.filter(c[2]).length; return "<button type='button' class='stc-chip" + ((st.tt || "") === c[0] ? " is-on" : "") + "' data-loc='" + c[0] + "'" + (n || !c[0] ? "" : " disabled") + ">" + c[1] + " <b>" + n + "</b></button>"; }).join(""));
            var f = (LOC_HS.filter(function (c) { return c[0] === (st.tt || ""); })[0] || LOC_HS[0])[2], l = l0.filter(f), g = NHOM_HS[st.nhom || ""];
            if (g) l = l.slice().sort(function (a, b) { return String(g(a)).localeCompare(String(g(b)), "vi"); });
            var h = [], truoc = null;
            l.forEach(function (x, i) {
                if (g && g(x) !== truoc) {
                    truoc = g(x); var ds = l.filter(function (y) { return g(y) === truoc; });
                    h.push("<tr class='stc-nhom-dong'><td colspan='5'><span class='sb-ten' title='" + E(truoc) + "'>" + E(truoc) + "</span> <small>(" + ds.length + " phiếu)</small></td><td class='c'>" + ds.reduce(function (a, y) { return a + so(y.SoDaNop); }, 0) + "</td><td class='c'>" + ds.reduce(function (a, y) { return a + so(y.SoConThieu); }, 0) + "</td><td class='c'>" + ds.reduce(function (a, y) { return a + so(y.SoBoSung); }, 0) + "</td><td></td><td class='n'>" + tien(ds.reduce(function (a, y) { return a + so(y.GiaTriQuyetToan); }, 0)) + "</td></tr>");
                }
                h.push("<tr class='stc-dong-da' data-da='" + x.DuAnId + "'><td class='c'>" + (i + 1) + "</td><td><span class='sb-ma'>" + E(x.MaDuAn) + "</span><button type='button' class='stc-lk sb-ten' title='" + E(x.TenDuAn) + "'>" + E(x.TenDuAn) + "</button></td>" +
                    "<td><span class='sb-ten' title='" + E(x.ChuDauTu || "") + "'>" + E(x.ChuDauTu || "") + "</span></td><td>" + E(x.SoPhieu || "") + "</td><td class='c'>" + ngay(x.NgayLap) + "</td>" +
                    "<td class='c'>" + x.SoDaNop + "</td><td class='c" + (x.SoConThieu ? " do" : "") + "'>" + x.SoConThieu + "</td><td class='c'>" + x.SoBoSung + "</td><td><span class='stc-the t" + x.TrangThai + "'>" + TT[x.TrangThai] + "</span></td><td class='n'>" + tien(x.GiaTriQuyetToan) + "</td></tr>");
            });
            $r.find(".stc-ds-than").html(h.length ? h.join("") : "<tr><td colspan='10' class='stc-rong'><span class='sbm-rong-o'>" + ((st.dsPhieu || []).length ? "Không có phiếu phù hợp bộ lọc." : "Chưa có phiếu nào — chọn dự án ở trên để lập phiếu.") + "</span></td></tr>");
        }
        function moPhieu(id) { st.duAnId = id; st.doi = {}; st.tab = "NOP"; taiPhieu(); }
        function taiPhieu() {
            $r.html("<div class='stc-rong'>Đang tải phiếu…</div>");
            goi("/HoSoDuAn/QtApi/hsqt-doc", { DuAnId: st.duAnId }).then(function (d) { st.d = d; vePhieu(); }, function (m) { $r.html("<div class='stc-loi'>" + E(m) + "</div>"); });
        }
        function dong(x, nhom, i, co) {
            var key = x.Id || ("m:" + x.MauId), tuDm = x.TuDanhMuc && !x.Id;
            var inp = function (f, v, kieu, cls) { return co && !tuDm ? "<input class='stc-nhap " + (cls || "") + "' data-f='" + f + "' type='" + (kieu || "text") + "' value='" + E(v == null ? "" : v) + "'>" : E(kieu === "date" ? ngay(v) : (v == null ? "" : v)); };
            return "<tr data-key='" + E(key) + "' data-nhom='" + nhom + "'" + (x.MauId ? " data-mau='" + x.MauId + "'" : "") + (x.NguonLoai ? " data-nguon='" + E(x.NguonLoai) + "' data-nguonid='" + E(x.NguonId) + "'" : "") + (tuDm ? " class='is-dm'" : "") + "><td class='c'>" + (i + 1) + "</td>" +
                "<td>" + inp("SoKyHieu", x.SoKyHieu) + "</td><td>" + inp("NgayVanBan", ngayIso(x.NgayVanBan), "date") + "</td><td>" + inp("NoiDung", x.NoiDung) + (tuDm ? " <small class='stc-goc'>(theo danh mục)</small>" : "") + (x.NguonLoai ? " <small class='stc-nguon' title='Liên thông từ hồ sơ dùng chung'><i class='fas fa-link'></i> " + E(TEN_NGUON[x.NguonLoai] || x.NguonLoai) + "</small>" : "") + "</td>" +
                "<td class='c'>" + inp("DVT", x.DVT, "text", "c") + "</td><td class='c'>" + inp("SoLuong", x.SoLuong, "number", "c") + "</td><td class='stc-tt-cot'>" +
                (co && nhom !== "NOP" ? "<button type='button' class='stc-ic stc-danop' title='Đánh dấu đã nộp' aria-label='Đã nộp'><i class='fas fa-check'></i></button>" : "") +
                (x.Id ? "<button type='button' class='stc-ic stc-tep' title='Tệp đính kèm' aria-label='Tệp đính kèm'><i class='fas fa-paperclip'></i></button>" : "") +
                (co && x.Id ? "<button type='button' class='stc-ic stc-xoad' title='Xoá dòng' aria-label='Xoá dòng'><i class='fas fa-trash'></i></button>" : "") + "</td></tr>";
        }
        function vePhieu() {
            var d = st.d, p = d.Phieu || {}, co = !!p.CoSua && window.SBTC_SUA !== false;
            var h = "<div class='stc stc-hsqt'><div class='stc-thanh'><button type='button' class='stc-nut stc-ve' title='Về danh sách' aria-label='Về danh sách'><i class='fas fa-arrow-left'></i></button>" +
                "<h3><i class='fas fa-file-signature'></i>Phiếu giao nhận hồ sơ quyết toán</h3><span class='stc-the t" + (p.TrangThai || 0) + "'>" + TT[p.TrangThai || 0] + "</span>" +
                "<div class='stc-phai'>" + (co ? "<button type='button' class='stc-nut is-chinh stc-luu' disabled><i class='fas fa-save'></i>Lưu</button>" : "") +
                "<button type='button' class='stc-nut stc-xuat'><i class='fas fa-file-excel'></i>Xuất file</button><button type='button' class='stc-nut stc-in'><i class='fas fa-print'></i>In</button></div></div>" +
                "<div class='stc-dau-phieu'><div><small>Dự án · <span class='sb-ma'>" + E(p.MaDuAn) + "</span></small><b class='sb-ten' title='" + E(p.TenDuAn) + "'>" + E(p.TenDuAn) + "</b></div><div><small>Chủ đầu tư</small><b class='sb-ten' title='" + E(p.ChuDauTu || "") + "'>" + E(p.ChuDauTu || "—") + "</b></div>" +
                "<div><small>Hợp đồng</small><b>" + E(p.SoHopDong || "—") + (p.GiaTriHD ? " · " + tien(p.GiaTriHD) + " đ" : "") + "</b></div><div><small>Đơn vị thực hiện</small><b>" + E((p.DonVi || "").trim() || "—") + "</b></div></div>" +
                "<div class='stc-form-phieu'>" +
                [["SoPhieu", "Số phiếu", "text", p.SoPhieu], ["NgayLap", "Ngày lập", "date", ngayIso(p.NgayLap)], ["BenGiao", "Bên giao", "text", p.BenGiao], ["BenNhan", "Bên nhận (cơ quan thẩm tra)", "text", p.BenNhan],
                 ["SoQuyetDinhQT", "Số QĐ phê duyệt QT", "text", p.SoQuyetDinhQT], ["NgayQuyetToan", "Ngày phê duyệt QT", "date", ngayIso(p.NgayQuyetToan)], ["GiaTriQuyetToan", "Giá trị quyết toán (đ)", "number", p.GiaTriQuyetToan]].map(function (f) {
                    return "<label class='stc-nhan'>" + f[1] + "<input class='stc-o stc-pf' data-f='" + f[0] + "' type='" + f[2] + "' value='" + E(f[3] == null ? "" : f[3]) + "'" + (co ? "" : " readonly") + "></label>";
                }).join("") +
                "<label class='stc-nhan'>Trạng thái<select class='stc-o stc-pf' data-f='TrangThai'" + (co ? "" : " disabled") + ">" + TT.map(function (t, i) { return "<option value='" + i + "'" + ((p.TrangThai || 0) === i ? " selected" : "") + ">" + t + "</option>"; }).join("") + "</select></label></div>" +
                "<div class='stc-tab stc-tab-nhom'>" + NHOM.map(function (n) { return "<button type='button' data-nhom='" + n.k + "' class='" + (st.tab === n.k ? "is-chon" : "") + "'>" + n.ten + " <span class='stc-dem'>" + (d[n.ds] || []).length + "</span></button>"; }).join("") + "</div>";
            NHOM.forEach(function (n) {
                var ds = d[n.ds] || [];
                h += "<div class='stc-bang-boc stc-nhom-boc' data-nhom='" + n.k + "'" + (st.tab === n.k ? "" : " hidden") + "><table class='stc-bang stc-hs' data-nhom='" + n.k + "'><thead><tr><th style='width:48px'>STT</th><th style='width:150px'>Số ký hiệu</th><th style='width:140px'>Ngày tháng</th><th>Nội dung văn bản</th><th style='width:90px'>ĐVT</th><th style='width:90px'>Số lượng</th><th style='width:110px'></th></tr></thead><tbody>" +
                    (ds.length ? ds.map(function (x, i) { return dong(x, n.k, i, co); }).join("") : "<tr class='stc-trong'><td colspan='7' class='stc-rong'><span class='sbm-rong-o'>" + (n.k === "THIEU" ? "Đã đủ hồ sơ theo danh mục." : "Chưa có văn bản.") + "</span></td></tr>") +
                    "</tbody></table>" + (co ? "<div class='stc-them-dong'><button type='button' class='stc-nut stc-them-d'><i class='fas fa-plus'></i>Thêm dòng</button>" +
                    "<button type='button' class='stc-nut stc-lay-chung' title='Lấy văn bản đã có: Quản lý văn bản, Hồ sơ dự án, pháp lý, hợp đồng, nghiệm thu'><i class='fas fa-link'></i>Lấy từ hồ sơ dùng chung</button>" +
                    (n.k === "NOP" ? "<select class='stc-o stc-them-mau' aria-label='Thêm từ danh mục'><option value=''>+ Thêm từ danh mục hồ sơ quyết toán…</option>" + (d.Mau || []).map(function (m) { return "<option value='" + m.Id + "'>" + m.ThuTu + ". " + E(m.NoiDung) + "</option>"; }).join("") + "</select>" : "") + "</div>" : "") + "</div>";
            });
            $r.html(h + "<p class='stc-ghi'>«Còn thiếu» tự liệt kê hồ sơ bắt buộc trong danh mục (TT 96/2021/TT-BTC) chưa có ở «Đã nộp»; bấm ✓ để chuyển sang đã nộp. Ô vàng = đã sửa, chưa lưu.</p></div>");
        }
        function danhDau() { $r.find(".stc-luu").prop("disabled", !Object.keys(st.doi).length); }
        function docDong($tr) {
            var o = { Nhom: $tr.data("nhom") }, k = String($tr.data("key"));
            if (k.indexOf("n:") !== 0 && k.indexOf("m:") !== 0) o.Id = k;
            if ($tr.data("mau")) o.MauId = $tr.data("mau");
            if ($tr.data("nguon")) { o.NguonLoai = $tr.data("nguon"); o.NguonId = $tr.data("nguonid"); }
            $tr.find(".stc-nhap").each(function () { var f = $(this).data("f"), v = this.value; o[f] = v === "" ? null : (f === "SoLuong" ? +v : v); });
            o.ThuTu = $tr.index() + 1; return o;
        }
        $r.on("click", ".stc-chip", function () { st.tt = String($(this).data("loc")); veDs(); });
        $r.on("change", ".stc-nhom", function () { st.nhom = this.value; veDs(); });
        $r.on("input", ".stc-tim", function () { st.tim = this.value; veDs(); });
        $r.on("click", ".stc-mo-da", function () { var v = $r.find("select.stc-chon-da").val(); if (!v) { bao("Chọn dự án.", "warning"); return; } moPhieu(v); });
        $r.on("click", ".stc-dong-da", function () { moPhieu($(this).data("da")); });
        $r.on("click", ".stc-ve", function () { if (Object.keys(st.doi).length && !confirm("Có thay đổi chưa lưu. Bỏ qua?")) return; st.doi = {}; st.d = null; trangDs(); });
        $r.on("click", ".stc-tab-nhom button", function () { st.tab = $(this).data("nhom"); $r.find(".stc-tab-nhom button").removeClass("is-chon"); $(this).addClass("is-chon"); $r.find(".stc-nhom-boc").attr("hidden", true).filter("[data-nhom='" + st.tab + "']").removeAttr("hidden"); });
        $r.on("input change", ".stc-nhap", function () { var $tr = $(this).closest("tr"); $(this).closest("td").addClass("da-sua"); st.doi[$tr.data("key")] = $tr; danhDau(); });
        $r.on("input change", ".stc-pf", function () { $(this).addClass("da-sua"); st.doi.__phieu = true; danhDau(); });
        $r.on("click", ".stc-them-d", function () {
            var $tb = $(this).closest(".stc-nhom-boc").find("tbody"), nhom = $(this).closest(".stc-nhom-boc").data("nhom");
            $tb.find(".stc-trong").remove();
            var $tr = $(dong({ Id: null, NoiDung: "", DVT: "Bản", SoLuong: 1 }, nhom, $tb.children().length, true)).attr("data-key", "n:" + (++st.moi));
            $tb.append($tr); $tr.find("[data-f='NoiDung']").focus();
        });
        $r.on("change", ".stc-them-mau", function () {
            var id = this.value; if (!id) return; this.value = "";
            var m = (st.d.Mau || []).filter(function (x) { return String(x.Id) === id; })[0], $tb = $(this).closest(".stc-nhom-boc").find("tbody");
            $tb.find(".stc-trong").remove();
            var $tr = $(dong({ Id: null, MauId: m.Id, NoiDung: m.NoiDung, DVT: m.DVT, SoLuong: m.SoLuong }, "NOP", $tb.children().length, true)).attr("data-key", "n:" + (++st.moi));
            $tb.append($tr); st.doi[$tr.data("key")] = $tr; $tr.find("td").addClass("da-sua"); danhDau(); $tr.find("[data-f='SoKyHieu']").focus();
        });
        $r.on("click", ".stc-danop", function () {
            var $tr = $(this).closest("tr"), x = docDong($tr), noiDung = x.NoiDung || $tr.find("td").eq(3).clone().children().remove().end().text().trim();
            hop("Chuyển sang «Đã nộp»", "<p>" + E(noiDung) + "</p><label class='stc-nhan'>Số ký hiệu<input class='stc-o' data-f='SoKyHieu' value='" + E(x.SoKyHieu || "") + "'></label><label class='stc-nhan'>Ngày văn bản<input type='date' class='stc-o' data-f='NgayVanBan' value='" + E(x.NgayVanBan || "") + "'></label>", "Đã nộp").then(function (o) {
                var ds = [];
                if (x.Id) ds.push({ Id: x.Id, MauId: x.MauId, Nhom: "NOP", SoKyHieu: o.SoKyHieu || null, NgayVanBan: o.NgayVanBan || null, NoiDung: noiDung, DVT: x.DVT, SoLuong: x.SoLuong, ThuTu: x.ThuTu });
                else ds.push({ MauId: x.MauId || null, Nhom: "NOP", SoKyHieu: o.SoKyHieu || null, NgayVanBan: o.NgayVanBan || null, NoiDung: noiDung });
                ghi({ Dong: ds });
            }, function () { });
        });
        $r.on("click", ".stc-xoad", function () {
            var $tr = $(this).closest("tr"), x = docDong($tr);
            hop("Xoá dòng", "<p>Xoá «" + E(x.NoiDung || "") + "»?</p>", "Xoá").then(function () { ghi({ Dong: [{ Id: x.Id, Nhom: x.Nhom, Xoa: 1 }] }); }, function () { });
        });
        // Liên thông hồ sơ dùng chung: chọn văn bản đã có của dự án (không nhập lại)
        $r.on("click", ".stc-lay-chung", function () {
            var nhom = $(this).closest(".stc-nhom-boc").data("nhom");
            goi("/HoSoDuAn/QtApi/hsqt-nguon", { DuAnId: st.duAnId }).then(function (ds) {
                ds = ds || [];
                if (!ds.length) { bao("Dự án chưa có văn bản / hồ sơ nào trong Quản lý văn bản, Hồ sơ dự án, pháp lý, hợp đồng, nghiệm thu.", "info"); return; }
                var mau = st.d.Mau || [], nguon = {};
                ds.forEach(function (x) { nguon[x.NguonLoai] = (nguon[x.NguonLoai] || 0) + 1; });
                var h = "<div class='stc-lc-loc'><input class='stc-o stc-lc-tim' placeholder='Tìm số, nội dung…' aria-label='Tìm văn bản'>" +
                    "<select class='stc-o stc-lc-nguon' aria-label='Nguồn'><option value=''>Tất cả nguồn (" + ds.length + ")</option>" + Object.keys(nguon).map(function (k) { return "<option value='" + k + "'>" + E(TEN_NGUON[k] || k) + " (" + nguon[k] + ")</option>"; }).join("") + "</select></div>" +
                    "<div class='stc-lc-boc'><table class='stc-bang stc-lc'><thead><tr><th style='width:36px'><input type='checkbox' class='stc-lc-tatca' aria-label='Chọn tất cả'></th><th>Nguồn</th><th>Số ký hiệu</th><th>Ngày</th><th>Nội dung</th>" +
                    (nhom === "NOP" ? "<th style='width:220px'>Ứng với mục danh mục</th>" : "") + "</tr></thead><tbody>" +
                    ds.map(function (x, i) {
                        return "<tr data-i='" + i + "'" + (x.DaDung ? " class='is-dadung' title='Đã có trong phiếu'" : "") + "><td class='c'><input type='checkbox' class='stc-lc-chon'" + (x.DaDung ? " disabled" : "") + " aria-label='Chọn'></td>" +
                            "<td><small>" + E(TEN_NGUON[x.NguonLoai] || x.NguonLoai) + "</small></td><td>" + E(x.SoKyHieu || "") + "</td><td class='c'>" + ngay(x.Ngay) + "</td><td>" + E(x.NoiDung || "") +
                            (x.SoTep ? " <small class='stc-goc'><i class='fas fa-paperclip'></i>" + x.SoTep + "</small>" : "") + (x.DaDung ? " <small class='stc-goc'>· đã dùng</small>" : "") + "</td>" +
                            (nhom === "NOP" ? "<td><select class='stc-o stc-lc-mau' aria-label='Mục danh mục'><option value=''>— không gắn —</option>" + mau.map(function (m) { return "<option value='" + m.Id + "'>" + m.ThuTu + ". " + E(m.NoiDung) + "</option>"; }).join("") + "</select></td>" : "") + "</tr>";
                    }).join("") + "</tbody></table></div><p class='stc-ghi'>Dòng lấy về giữ liên kết tới bản gốc (số, ngày, nội dung). Mục danh mục được gợi ý theo nội dung — sửa nếu chưa đúng; gắn đúng mục thì «Còn thiếu» tự giảm.</p>";
                var tenNhom = NHOM.filter(function (n) { return n.k === nhom; })[0].ten;
                var $h = $("<div class='stc-man' role='dialog' aria-modal='true'><div class='stc-hop stc-hop-rong'><div class='stc-hop-dau'><b>Lấy từ hồ sơ dùng chung → " + E(tenNhom) + "</b><button type='button' class='stc-dong' aria-label='Đóng'>&times;</button></div>" +
                    "<div class='stc-hop-than'>" + h + "</div><div class='stc-hop-chan'><span class='stc-lc-dem'>Chưa chọn</span><button type='button' class='stc-nut stc-huy'>Huỷ</button><button type='button' class='stc-nut is-chinh stc-ok' disabled>Thêm vào phiếu</button></div></div></div>").appendTo("body");
                $h.find("tbody tr").each(function () { $(this).find(".stc-lc-mau").val(goiYMau(ds[+$(this).data("i")], mau)); });
                function dem() { var n = $h.find(".stc-lc-chon:checked").length; $h.find(".stc-lc-dem").text(n ? "Đã chọn " + n : "Chưa chọn"); $h.find(".stc-ok").prop("disabled", !n); }
                function loc() {
                    var q = boDau($h.find(".stc-lc-tim").val()), ng = $h.find(".stc-lc-nguon").val();
                    $h.find("tbody tr").each(function () { var x = ds[+$(this).data("i")]; $(this).toggle((!ng || x.NguonLoai === ng) && (!q || boDau([x.SoKyHieu, x.NoiDung, x.NoiBanHanh].join(" ")).indexOf(q) >= 0)); });
                }
                function dongHop() { $h.remove(); }
                $h.on("click", ".stc-dong,.stc-huy", dongHop).on("click", function (e) { if (e.target === $h[0]) dongHop(); }).on("keydown", function (e) { if (e.key === "Escape") dongHop(); });
                $h.on("input", ".stc-lc-tim", loc).on("change", ".stc-lc-nguon", loc);
                $h.on("change", ".stc-lc-chon", dem);
                $h.on("change", ".stc-lc-tatca", function () { $h.find("tbody tr:visible .stc-lc-chon:not(:disabled)").prop("checked", this.checked); dem(); });
                $h.on("click", ".stc-ok", function () {
                    var them = [];
                    $h.find("tbody tr").each(function () {
                        if (!$(this).find(".stc-lc-chon").prop("checked")) return;
                        var x = ds[+$(this).data("i")];
                        them.push({ Nhom: nhom, MauId: $(this).find(".stc-lc-mau").val() || null, SoKyHieu: x.SoKyHieu || null, NgayVanBan: x.Ngay ? ngayIso(x.Ngay) : null,
                                    NoiDung: (x.NoiDung || TEN_NGUON[x.NguonLoai] || "").slice(0, 500), DVT: "Bản", SoLuong: 1, GhiChu: x.NoiBanHanh || null, NguonLoai: x.NguonLoai, NguonId: x.NguonId });
                    });
                    dongHop(); if (them.length) ghi({ Dong: them });
                });
                setTimeout(function () { $h.find(".stc-lc-tim").focus(); }, 30);
            }, function (m) { bao(m, "error"); });
        });
        $r.on("click", ".stc-tep", function () { var k = $(this).closest("tr").data("key"); if (window.SBKT) SBKT.dinhKem("HSQT", k, "Văn bản hồ sơ quyết toán"); });
        function ghi(j) {
            return goi("/HoSoDuAn/QtApi/hsqt-luu", { DuAnId: st.duAnId, Json: JSON.stringify(j) }).then(function () { bao("Đã lưu.", "success"); st.doi = {}; taiPhieu(); }, function (m) { bao(m, "error"); });
        }
        $r.on("click", ".stc-luu", function () {
            var j = {}, ds = [];
            if (st.doi.__phieu) { j.Phieu = {}; $r.find(".stc-pf").each(function () { j.Phieu[$(this).data("f")] = this.value === "" ? null : this.value; }); }
            Object.keys(st.doi).forEach(function (k) { if (k !== "__phieu") ds.push(docDong(st.doi[k])); });
            if (ds.some(function (x) { return !x.NoiDung && !x.MauId; })) { bao("Dòng mới cần nội dung văn bản.", "warning"); return; }
            if (ds.length) j.Dong = ds;
            ghi(j);
        });
        function bangXuat() {
            var p = st.d.Phieu || {}, rows = [];
            NHOM.forEach(function (n) { rows.push({ nhom: n.ten }); (st.d[n.ds] || []).forEach(function (x, i) { rows.push({ STT: i + 1, SoKyHieu: x.SoKyHieu || "", Ngay: ngay(x.NgayVanBan), NoiDung: x.NoiDung || "", DVT: x.DVT || "", SoLuong: x.SoLuong == null ? "" : x.SoLuong }); }); });
            return { p: p, rows: rows };
        }
        $r.on("click", ".stc-xuat", function () {
            var b = bangXuat(), ten = "PhieuGiaoNhanHSQT_" + (b.p.MaDuAn || "duan");
            if (window.SBKT && SBKT.xuatExcel) SBKT.xuatExcel(ten, [{ field: "STT", title: "STT" }, { field: "SoKyHieu", title: "Số ký hiệu" }, { field: "Ngay", title: "Ngày tháng" }, { field: function (r) { return r.nhom || r.NoiDung; }, title: "Nội dung văn bản" }, { field: "DVT", title: "ĐVT" }, { field: "SoLuong", title: "Số lượng" }], b.rows);
            else bao("Chưa nạp công cụ xuất Excel.", "warning");
        });
        $r.on("click", ".stc-in", function () {
            var b = bangXuat(), p = b.p, w = window.open("", "_blank");
            if (!w) { bao("Trình duyệt chặn cửa sổ in.", "warning"); return; }
            w.document.write("<html><head><meta charset='utf-8'><title>Phiếu giao nhận hồ sơ quyết toán</title><style>body{font-family:'Times New Roman',serif;font-size:13pt;margin:24px}h2{text-align:center;margin:4px 0 14px}table{border-collapse:collapse;width:100%}th,td{border:1px solid #000;padding:4px 6px}th{background:#f2f2f2}.n{font-weight:bold;background:#fafafa}.c{text-align:center}.ky{display:flex;justify-content:space-around;margin-top:30px;text-align:center}</style></head><body>" +
                "<h2>PHIẾU GIAO NHẬN HỒ SƠ QUYẾT TOÁN<br><small>Dự án hoàn thành</small></h2><p>Số: " + E(p.SoPhieu || "……") + " — Ngày: " + (ngay(p.NgayLap) || "……") + "</p><p>Dự án: <b>" + E(p.TenDuAn) + "</b> (" + E(p.MaDuAn) + ")<br>Chủ đầu tư: " + E(p.ChuDauTu || "") + "<br>Bên giao: " + E(p.BenGiao || "") + " — Bên nhận: " + E(p.BenNhan || "") + "</p>" +
                "<table><thead><tr><th>STT</th><th>Số ký hiệu</th><th>Ngày tháng</th><th>Nội dung văn bản</th><th>ĐVT</th><th>Số lượng</th></tr></thead><tbody>" +
                b.rows.map(function (r) { return r.nhom ? "<tr><td colspan='6' class='n'>" + E(r.nhom) + "</td></tr>" : "<tr><td class='c'>" + r.STT + "</td><td>" + E(r.SoKyHieu) + "</td><td class='c'>" + E(r.Ngay) + "</td><td>" + E(r.NoiDung) + "</td><td class='c'>" + E(r.DVT) + "</td><td class='c'>" + E(r.SoLuong) + "</td></tr>"; }).join("") +
                "</tbody></table><div class='ky'><div><b>BÊN GIAO</b><br><i>(Ký, ghi rõ họ tên)</i></div><div><b>BÊN NHẬN</b><br><i>(Ký, ghi rõ họ tên)</i></div></div></body></html>");
            w.document.close(); w.focus(); setTimeout(function () { w.print(); }, 300);
        });
        if (st.duAnId) taiPhieu(); else trangDs();
    }

    window.SBToChuc = { khaiBao: khaiBao, hsqt: hsqt };
})();
