/* sb-ns-nhanh.js (03/12/2026) — Nhân sự › tab «Quản lý nhanh» (10.000+ người, ~70 trường / người)
   - Bộ lọc: tìm không dấu (mã, tên, CCCD, SĐT, email) · Đơn vị → Phòng ban (chỉ phòng ban của đơn vị đang chọn) · trạng thái · loại NV · «thiếu trường…»
   - Kiểm tra tổ chức: chip lỗi có số đếm (thiếu đơn vị / phòng ban, phòng ban lệch đơn vị, tài khoản lệch hồ sơ…) — bấm để lọc đúng người.
   - Danh sách phân trang máy chủ (100 / lần, cuộn tải thêm), ↑↓ chọn người, Space đánh dấu, Enter mở hồ sơ.
   - Hồ sơ: mọi trường theo nhóm, ô «Tìm trường…», «Chỉ trường trống»; sửa ngay tại ô (lưu khi rời ô / đổi giá trị), có nhật ký + phục hồi.
     Phòng ban chỉ liệt kê phòng của đơn vị người đó; đổi đơn vị thì phòng ban không thuộc đơn vị mới tự bỏ (máy chủ báo lại).
   - Chọn nhiều người → sửa hàng loạt 1 trường (≤ 2.000) + «Hoàn tác lô».
   - Trường lương / hợp đồng / loại NV / trạng thái: chỉ xem (sửa ở quá trình lương, hợp đồng, đợt làm việc).
   API: POST /ThongTinNhanSu/NsnApi/{danhmuc|ds|doc|luu|lichsu|phuchoi|kiemtra}. Màu theo theme-*; icon không nền. */
(function ($) {
    if (window.SBNsNhanh) return;
    var E = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function chuan(s) { return String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/g, "d").trim(); }
    function api(id, d) {
        if (d && d.Khoi === "TATCA") d = $.extend({}, d, { Khoi: null });   // 04/12: «Tất cả» = mọi khối
        return $.ajax({ url: "/ThongTinNhanSu/NsnApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", data: JSON.stringify(d || {}), dataType: "json", global: false })
            .then(function (r) { return r && r.IsSuccess ? r.Data : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                  function (x) { return $.Deferred().reject(x.status === 401 ? "Hết phiên đăng nhập." : "Lỗi kết nối máy chủ.").promise(); });
    }
    function bao(m, loi) { if (loi ? window.showErrorNotify : window.showSuccessNotify) (loi ? showErrorNotify : showSuccessNotify)(m); }
    function ngay(v) { if (!v) return ""; var d = kendo.parseDate(v); return d ? kendo.toString(d, "dd/MM/yyyy") : ""; }
    function so(v) { if (v == null || v === "") return ""; var n = +v; return isNaN(n) ? v : String(n); }

    // hồ sơ rút gọn của khối thời vụ
    var TV_TRUONG = {}; ["MaNhanSu", "HoTen", "GioiTinhId", "NgaySinh", "QueQuan", "CCCD", "NgayCap", "NoiCap", "MaSoThueCaNhan", "SoDienThoai", "Email", "ThuongTru", "NoiOHienTai",
        "DonViId", "PhongBanId", "NgayVaoCty", "HinhThucTraLuong", "SoTaiKhoan", "NganHang", "ChiNhanh", "ChuTaiKhoan"].forEach(function (c) { TV_TRUONG[c] = 1; });
    var LOI = { THIEU_TT: "user-edit", THIEU_DV: "exclamation-circle", THIEU_PB: "sitemap", PB_LECH: "random", PB_NGUNG: "ban", TK_LECH: "user-lock", DV_RONG: "building", PB_RONG: "door-open", TV_THIEU_CCCD: "id-card", TV_THIEU_NH: "university", TV_THIEU_MST: "file-invoice-dollar", TV_CHUACHI_3T: "hourglass-half", CX_CHUALOAI: "question-circle", CX_TV_LECH: "exchange-alt", CX_TL_LECH: "exchange-alt", SS_CCCD_DINHDANG: "id-card", SS_CCCD_TRUNG: "clone", SS_LECH_CT: "not-equal", SS_LIENHE: "phone-slash", SS_NGAYSINH: "birthday-cake" };

    // 08/12: CSS cho ô tìm = chính, "Ràng thêm điều kiện" = phụ, dòng tài khoản·SĐT·CCCD dưới tên (dùng html body để thắng override narrow sẵn có)
    (function () {
        if (document.getElementById("nsn-css-0812")) return;
        var s = document.createElement("style"); s.id = "nsn-css-0812";
        s.textContent =
            "html body .nsn .nsn-loc{display:flex!important;align-items:center;gap:8px;flex-wrap:nowrap;grid-template-columns:none!important}" +
            "html body .nsn .nsn-loc>.nsn-tim{flex:1 1 auto!important;min-width:0}" +
            // 08/12: ô tìm CHÍNH cho dễ nhìn — cao hơn, viền rõ, icon + chữ gợi ý đậm hơn, nền sáng, có hiệu ứng khi gõ
            ".nsn .nsn-tim-chinh>input{height:46px!important;font-size:14px!important;padding-left:42px!important;border:1.5px solid var(--border-color,#dfe3ea)!important;border-radius:var(--sb-bo-o,10px)!important;background:var(--color-white,#fff)!important;color:var(--text-color,#36425a)!important;box-shadow:0 1px 2px rgba(16,24,40,.05)}" +
            ".nsn .nsn-tim-chinh>input::placeholder{color:var(--text-muted,#7a8699);opacity:1}" +
            ".nsn .nsn-tim-chinh>i{left:15px!important;font-size:15px!important;color:var(--primary-color)!important}" +
            ".nsn .nsn-tim-chinh>input:focus{border-color:var(--primary-color)!important;box-shadow:0 0 0 3px color-mix(in srgb,var(--primary-color) 16%,transparent)}" +
            ".nsn .nsn-tim-chinh>input:not(:placeholder-shown){border-color:var(--primary-color)}" +
            ".nsn .nsn-loc-nut{flex:0 0 auto;display:inline-flex;align-items:center;gap:7px;height:40px;padding:0 14px;border:1px solid var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);background:var(--color-white,#fff);color:var(--text-color,#45526b);font-weight:600;font-size:13px;cursor:pointer;white-space:nowrap;transition:background .15s,border-color .15s}" +
            ".nsn .nsn-loc-nut:hover{border-color:var(--primary-color);background:var(--primary-color-soft,#eef2fb)}" +
            ".nsn .nsn-loc-nut.on,.nsn .nsn-loc-nut.co-loc{border-color:var(--primary-color);color:var(--primary-color-ink,var(--primary-color));background:var(--primary-color-soft,#eef2fb)}" +
            ".nsn .nsn-loc-nut>i{font-size:13px;color:var(--primary-color)}" +
            ".nsn .nsn-loc-dem{min-width:20px;height:20px;padding:0 6px;border-radius:10px;background:var(--primary-color);color:var(--button-primary-text,#fff);font-size:11px;font-weight:700;line-height:20px;text-align:center}" +
            ".nsn .nsn-loc-them{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:8px;margin-top:8px;padding:10px;border:1px dashed var(--border-color,#dfe3ea);border-radius:var(--sb-bo-o,8px);background:var(--grid-alt-bg,#fafbfc)}" +
            ".nsn .nsn-loc-them>select{width:100%;min-width:0;margin:0}" +
            ".nsn .nsn-dong-lh{display:flex;flex-wrap:wrap;align-items:center;gap:3px 12px;margin-top:3px}" +
            ".nsn .nsn-dong-lh>span{display:inline-flex;align-items:center;gap:4px;min-width:0;font-size:12px;color:var(--font-color,#6b7684);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-variant-numeric:tabular-nums}" +
            ".nsn .nsn-dong-lh>span>i{flex-shrink:0;font-size:11px;color:var(--primary-color);opacity:.8}" +
            ".nsn .nsn-dong-lh>span.nsn-dong-tk{font-weight:600;color:var(--primary-color-ink,var(--primary-color))}" +
            ".nsn .nsn-dong-lh>span.nsn-dong-tk>i{opacity:1}" +
            // 08/12: nút "Điền thông tin thiếu" — chỉ hiện ô còn trống & sửa được, điền tới đâu lưu tới đó
            ".nsn .nsn-dthieu{display:inline-flex;align-items:center;gap:6px;border:1px solid var(--primary-color);color:var(--primary-color-ink,var(--primary-color));background:var(--primary-color-soft,#eef2fb);font-weight:600}" +
            ".nsn .nsn-dthieu.on{background:var(--primary-color);color:var(--button-primary-text,#fff)}" +
            ".nsn .nsn-dthieu>b{background:rgba(0,0,0,.08);border-radius:8px;padding:0 6px}" +
            ".nsn .nsn-dthieu.on>b{background:rgba(255,255,255,.25)}" +
            ".nsn .nsn-dthieu-nhac{display:flex;align-items:center;gap:6px;margin:6px 0 2px;font-size:12px;color:var(--font-color,#6b7684)}" +
            ".nsn .nsn-dthieu-nhac>i{color:var(--primary-color)}" +
            "@media(max-width:767.98px){html body .nsn .nsn-loc{flex-wrap:wrap!important}html body .nsn .nsn-loc>.nsn-tim{flex:1 1 100%!important}html body .nsn .nsn-loc-nut{flex:1 1 100%!important;justify-content:center}.nsn .nsn-loc-them{grid-template-columns:1fr 1fr}}";
        document.head.appendChild(s);
    })();

    function mount(el, o) {
        o = o || {};
        var $r = $(el), dm = { truong: [], nguon: {}, ten: {} }, loc = { TrangThai: 1, SapXep: "ten", Khoi: "TATCA" /* 11/12 chủ dự án: mở màn mặc định chọn «Tất cả» (trước 04/12: «Chính thức») */ }, demKhoi = {}, trang = 1, tong = 0, dang = false, luotTai = 0, ds = [], chon = {}, dvOf = {}, mo = null, hs = null, timTr = "", chiTrong = false, dienThieu = false;
        $r.html("<div class='nsn'><div class='nsn-trong'><i class='fas fa-circle-notch fa-spin'></i> Đang tải danh mục…</div></div>");
        // 04/12/2026: GOM NHÓM danh sách — mỗi cách trả [thứ tự, tên]; khi nhóm thì tự tải hết người theo bộ lọc (≤ 2.000) để nhóm đủ
        var nhomN = "", dongN = {};
        try { nhomN = localStorage.getItem("nsnNhom") || ""; } catch (e) { }
        var NHOM_N = {
            phongban: ["Phòng ban", function (x) { var t = String(x.PhongBan || "").trim(); return t ? [0, t] : [1, "Chưa có phòng ban"]; }, 1],
            donvi: ["Đơn vị", function (x) { var t = String(x.DonVi || "").trim(); return t ? [0, t] : [1, "Chưa có đơn vị"]; }, 1],
            loainv: ["Loại nhân viên", function (x) { var t = x.LoaiNhanVienId == null ? "" : dm.ten["LOAINV|" + String(x.LoaiNhanVienId).toUpperCase()] || ""; return t ? [0, t] : [1, "Chưa có loại"]; }, 1],
            dodu: ["Mức đủ hồ sơ", function (x) { var pt = x.SoBatBuoc ? Math.round(100 * x.SoCo / x.SoBatBuoc) : 100; return pt < 75 ? [0, "Thiếu nhiều (dưới 75%)"] : pt < 100 ? [1, "Gần đủ (75–99%)"] : [2, "Đủ thông tin bắt buộc"]; }, 0],
            duan: ["Dự án chi gần nhất", function (x) { var t = String(x.TV_DuAnGanNhat || "").trim(); return t ? [0, t] : [1, "Chưa có chi trả thời vụ"]; }, 2],
            thangchi: ["Tháng chi gần nhất", function (x) { var t = +x.TV_ThangGanNhat || 0; return t ? [-t, "Tháng " + ("0" + (t % 100)).slice(-2) + "/" + Math.floor(t / 100)] : [9e9, "Chưa có chi trả thời vụ"]; }, 2]
        };
        // phạm vi: 0 = mọi khối, 1 = khối trả lương (không thời vụ), 2 = chỉ thời vụ
        var dvGoc = "";
        function khoaDv() { return "nsnDonVi|" + String(dvGoc || "").toUpperCase(); }   // 12/12 B2c
        function tongKhoi() { var t = { DangLam: 0, Tong: 0 }; ["CHINHTHUC", "CTV", "THOIVU", "CHUAXAC"].forEach(function (k) { var d = demKhoi[k] || {}; t.DangLam += +d.DangLam || 0; t.Tong += +d.Tong || 0; }); return t; }
        function nhomHop(k) { var n = NHOM_N[k]; return !!n && (n[2] === 0 || (n[2] === 2) === (loc.Khoi === "THOIVU")); }
        function optNhom() { return "<option value=''>Không nhóm</option>" + Object.keys(NHOM_N).filter(nhomHop).map(function (k) { return "<option value='" + k + "'" + (k === nhomN ? " selected" : "") + ">Nhóm: " + NHOM_N[k][0] + "</option>"; }).join(""); }
        $.when(api("danhmuc"), api("kiemtra", { Khoi: loc.Khoi }), api("khoi")).then(function (a, b, k) {
            dm.truong = a.Truong || [];
            (k || []).forEach(function (x) { demKhoi[x.Khoi] = x; });
            (a.GiaTri || []).forEach(function (x) { (dm.nguon[x.Nguon] = dm.nguon[x.Nguon] || []).push(x); dm.ten[x.Nguon + "|" + String(x.Value).toUpperCase()] = x.Text; });
            // 03/12: mặc định lọc theo đơn vị của tài khoản đăng nhập (người dùng đổi trong phiên thì giữ lựa chọn của họ)
            dvGoc = a.DonViCuaToi || "";
            var dvChon = null; try { dvChon = sessionStorage.getItem(khoaDv()); } catch (e) { }   // 12/12 B2c: nhớ theo đơn vị đang chọn — đổi đơn vị ở menu tài khoản thì về mặc định
            var dvMd = dvChon !== null ? dvChon : (a.DonViCuaToi || "");
            if (dvMd && !(dm.nguon.DONVI || []).some(function (x) { return String(x.Value).toUpperCase() === String(dvMd).toUpperCase(); })) dvMd = "";
            khung(); veLoi(b);
            if (dvMd) $r.find("[data-l=DonViId]").val((dm.nguon.DONVI.find(function (x) { return String(x.Value).toUpperCase() === String(dvMd).toUpperCase(); }) || {}).Value).trigger("change", [true]); else tai(true);
            capNhatLocDem(true);   // 08/12: có điều kiện đặt sẵn (vd đơn vị của tài khoản) → mở sẵn panel "Ràng thêm điều kiện"
        }, function (m) { $r.html("<div class='nsn-trong'>" + E(m) + "</div>"); });

        function opt(nguon, chaId, chonV) {
            return (dm.nguon[nguon] || []).filter(function (x) { return !chaId || String(x.ChaId).toUpperCase() === String(chaId).toUpperCase(); })
                .map(function (x) { return "<option value='" + E(x.Value) + "'" + (String(chonV).toUpperCase() === String(x.Value).toUpperCase() ? " selected" : "") + " title='" + E(x.Text) + "'>" + E(gon(x.Text)) + "</option>"; }).join("");
        }
        // 11/12/2026: ô chọn gốc (macOS/Chrome) xổ danh sách rộng theo tên dài nhất → tràn màn hình (chủ dự án «tràn màn hình»).
        // Tên dài cắt còn khoảng 56 ký tự + «…», tên đầy đủ ở title; giá trị không đổi.
        function gon(t) { t = String(t == null ? "" : t); return t.length > 56 ? t.slice(0, 55).replace(/\s+\S*$/, "") + "…" : t; }
        function khung() {
            var nutKhoi = function (ma, ic, ten, phim) { var d = ma === "TATCA" ? tongKhoi() : (demKhoi[ma] || {}); return "<button type='button' role='tab' data-khoi='" + ma + "' aria-selected='" + (loc.Khoi === ma) + "' title='" + ten + " (Alt+" + phim + ")'><i class='fas fa-" + ic + "'></i><span>" + ten + "</span><b>" + (d.DangLam || 0) + "</b><small>/" + (d.Tong || 0) + "</small></button>"; };
            $r.html("<div class='nsn' data-khoi='" + loc.Khoi + "'>" +
                // 03/12/2026: quản lý TÁCH BẠCH 2 khối — trả lương (chính thức, thử việc, CTV, khoán…) / thời vụ (chi trả theo dự án · tháng)
                "<div class='nsn-khoi' role='tablist' aria-label='Khối nhân sự'>" + nutKhoi("TATCA", "users", "Tất cả", 0) + nutKhoi("CHINHTHUC", "user-tie", "Chính thức", 1) + nutKhoi("CTV", "user-friends", "Cộng tác viên", 2) + nutKhoi("THOIVU", "user-clock", "Thời vụ", 3) + nutKhoi("CHUAXAC", "user-tag", "Chưa phân loại / lệch", 4) + "</div>" +
                // 08/12: ô tìm = CHÍNH (lọc nhanh bất kỳ ai, không dấu); combobox = PHỤ, thu vào "Ràng thêm điều kiện"
                "<div class='nsn-loc'>" +
                "<label class='nsn-tim nsn-tim-chinh' title='Tìm bất kỳ ai theo tên · mã · SĐT · CCCD · email · tài khoản — gõ không dấu cũng ra'><i class='fas fa-search'></i><input type='search' data-l='Tim' placeholder='Tìm nhanh bất kỳ ai… (tên, SĐT, CCCD, email, tài khoản — không dấu cũng được)' aria-label='Tìm nhanh bất kỳ ai theo tên, mã, số điện thoại, CCCD, email hoặc tài khoản; gõ không dấu cũng được' autocomplete='off'></label>" +
                "<button type='button' class='nsn-loc-nut' data-loc-mo aria-expanded='false' title='Ràng thêm điều kiện: đơn vị, phòng ban, dự án, loại NV, thiếu thông tin…'><i class='fas fa-sliders-h' aria-hidden='true'></i><span>Lọc</span><b class='nsn-loc-dem' hidden>0</b></button>" +
                "</div>" +
                "<div class='nsn-loc-them' hidden role='group' aria-label='Điều kiện lọc thêm'>" +
                "<select data-l='DonViId' aria-label='Đơn vị'><option value=''>Mọi đơn vị</option>" + opt("DONVI") + "</select>" +
                "<select data-l='PhongBanId' aria-label='Phòng ban'><option value=''>Mọi phòng ban</option>" + opt("PHONGBAN") + "</select>" +
                // 03/12: đối tượng theo DỰ ÁN do công ty quản lý (chọn đơn vị → chỉ dự án của đơn vị đó)
                "<select data-l='DuAnId' aria-label='Dự án'><option value=''>Mọi dự án</option>" + opt("DUAN") + "</select>" +
                "<select data-l='TrangThai' aria-label='Trạng thái'><option value='1'>Đang làm</option><option value='0'>Đã nghỉ</option><option value=''>Tất cả</option></select>" +
                "<select data-l='LoaiNV' class='nsn-chi-tl' aria-label='Loại nhân viên'><option value=''>Mọi loại NV</option>" + opt("LOAINV") + "</select>" +
                "<select data-l='ThieuCot' aria-label='Thiếu thông tin'><option value=''>Thiếu thông tin…</option>" + dm.truong.map(function (f) { return "<option value='" + f.Cot + "'>Thiếu: " + E(f.Nhan) + "</option>"; }).join("") + "</select>" +
                "<select data-nhom-n aria-label='Nhóm danh sách theo'>" + optNhom() + "</select>" +
                "<select data-l='SapXep' aria-label='Sắp xếp'><option value='ten'>Xếp: họ tên</option><option value='ma'>Xếp: mã</option><option value='moi'>Xếp: sửa gần đây</option><option value='dodu'>Xếp: hồ sơ thiếu trước</option><option value='chigan' class='nsn-chi-tv'>Xếp: chi trả gần nhất</option></select>" +
                "</div>" +
                "<div class='nsn-loi' role='toolbar' aria-label='Kiểm tra tổ chức'></div>" +
                "<div class='nsn-than' data-fit-fill>" +   /* 03/12: layout-2.js fit — danh sách + hồ sơ lấp đầy phần còn lại màn hình, cuộn bên trong */
                "<section class='nsn-ds'><div class='nsn-ds-dau'><label class='nsn-ck'><input type='checkbox' data-chon-trang aria-label='Chọn cả trang'></label><b class='nsn-dem'>…</b>" +
                "<button type='button' class='nsn-nut-nho' data-chon-het title='Chọn tất cả người theo bộ lọc (tối đa 2.000)'>Chọn tất cả</button>" +
                "<button type='button' class='nsn-nut-nho' data-bo-chon hidden>Bỏ chọn</button>" +
                "<button type='button' class='nsn-nut-nho' data-xuat-x title='Xuất Excel các trường cần điền (người đã chọn hoặc theo bộ lọc)'><i class='fas fa-file-export'></i> Xuất Excel</button>" +
                (o.sua ? "<button type='button' class='nsn-nut-nho' data-nhap-x title='Nhập lại tệp Excel đã điền — xem trước từng ô đổi rồi mới ghi'><i class='fas fa-file-import'></i> Nhập Excel</button>" : "") + "</div>" +
                "<div class='nsn-ds-than' tabindex='0' aria-label='Danh sách nhân sự'></div></section>" +
                "<section class='nsn-hs' aria-live='polite'><div class='nsn-trong'><i class='fas fa-user-edit'></i><br>Chọn một người để xem và sửa nhanh hồ sơ.<br><small>Chọn nhiều người (ô vuông) để sửa hàng loạt.</small></div></section>" +
                "</div></div>");
            css();
        }
        function veLoi(b) {
            var h = (b.Loi || []).map(function (x) {
                var co = x.SoLuong > 0, loc2 = /^(THIEU_TT|THIEU_DV|THIEU_PB|PB_LECH|PB_NGUNG|TK_LECH|TV_THIEU_CCCD|TV_THIEU_NH|TV_THIEU_MST|TV_CHUACHI_3T|CX_CHUALOAI|CX_TV_LECH|CX_TL_LECH|SS_CCCD_DINHDANG|SS_CCCD_TRUNG|SS_LECH_CT|SS_LIENHE|SS_NGAYSINH)$/.test(x.Ma);
                return "<button type='button' class='nsn-chip nsn-" + x.MucDo + (co ? "" : " nsn-0") + "' data-loi='" + x.Ma + "'" + (loc2 && co ? "" : " data-chi-xem='1'") + " title='" + E(x.MoTa) + "'>" +
                    "<i class='fas fa-" + (LOI[x.Ma] || "info-circle") + "'></i>" + E(x.Ten) + " <b>" + x.SoLuong + "</b></button>";
            }).join("");
            if (loc.Khoi === "CHUAXAC") { $r.find(".nsn-loi").html("<span class='nsn-loi-nhan'><i class='fas fa-clipboard-check'></i>Cần phân loại / kiểm tra</span>" + h); $r.data("coCau", []); return; }
            $r.find(".nsn-loi").html(loc.Khoi === "THOIVU"
                ? "<span class='nsn-loi-nhan'><i class='fas fa-clipboard-check'></i>Kiểm tra hồ sơ chi trả</span>" + h
                : "<span class='nsn-loi-nhan'><i class='fas fa-clipboard-check'></i>Kiểm tra tổ chức</span>" + h + "<button type='button' class='nsn-chip' data-cocau><i class='fas fa-project-diagram'></i>Cơ cấu đơn vị · phòng ban</button>");
            $r.data("coCau", b.CoCau || []);
        }

        // ---- danh sách ----
        function tai(dau) {
            // 04/12: đổi bộ lọc khi đang tải (lần đầu / tải tiếp khi nhóm) trước đây bị BỎ QUA → «không lọc được». Nay lượt mới thay lượt cũ, kết quả cũ về muộn thì bỏ.
            if (dang && !dau) return; if (!dau && ds.length >= tong) return;
            var lan = ++luotTai;
            dang = true; if (dau) { trang = 1; ds = []; $r.find(".nsn-ds-than").html("<div class='nsn-trong'><i class='fas fa-circle-notch fa-spin'></i></div>"); }
            api("ds", $.extend({}, loc, { Trang: trang, SoDong: 100 })).then(function (d) {
                if (lan !== luotTai) return;
                tong = +d.Tong || 0; ds = ds.concat(d.Dong || []); trang++;
                veDs(); $r.find(".nsn-dem").text(tong.toLocaleString("vi-VN") + " người");
                if (nhomHop(nhomN) && ds.length < tong && ds.length < 2000) setTimeout(function () { tai(false); }, 0);   // đang nhóm: tải tiếp đến hết
                if (dau && hangDoi() && ds.length && !Object.keys(chon).length) moNguoi(ds[0].Id);   // hàng đợi sửa lỗi: mở ngay người đầu tiên
            }, function (m) { if (lan === luotTai) $r.find(".nsn-ds-than").html("<div class='nsn-trong'>" + E(m) + "</div>"); }).always(function () { if (lan === luotTai) dang = false; });
        }
        function veDs() {
            if (!ds.length) { $r.find(".nsn-ds-than").html("<div class='nsn-trong'>Không có nhân sự phù hợp bộ lọc.</div>"); return; }
            var co = nhomHop(nhomN), thuTu = ds.map(function (x, i) { return i; }), demN = {}, truoc = null;
            if (co) {
                thuTu = ds.map(function (x, i) { return [NHOM_N[nhomN][1](x), i]; }).sort(function (a, b) { return a[0][0] - b[0][0] || (a[0][1] !== b[0][1] ? a[0][1].localeCompare(b[0][1], "vi") : 0) || a[1] - b[1]; }).map(function (z) { return z[1]; });
                ds.forEach(function (x) { var g = NHOM_N[nhomN][1](x)[1]; demN[g] = (demN[g] || 0) + 1; });
            }
            $r.find(".nsn-ds-than").html(thuTu.map(function (i) {
                var x = ds[i], g = co ? NHOM_N[nhomN][1](x)[1] : null, an = co && !!dongN[g], dau = "";
                if (co && g !== truoc) { truoc = g; dau = "<div class='nsn-nhom' data-nk='" + E(g) + "' tabindex='0' role='button' aria-expanded='" + !dongN[g] + "' title='Bấm để thu gọn / mở nhóm'><i class='fas fa-chevron-down' aria-hidden='true'></i><b>" + E(g) + "</b><span>" + demN[g] + " người</span></div>"; }
                var pt = x.SoBatBuoc ? Math.round(100 * x.SoCo / x.SoBatBuoc) : 100;
                // 08/12: dưới mỗi tên hiện tài khoản đăng nhập (nếu có) · SĐT · CCCD — tra nhanh khi chưa biết rõ người
                var lh = [];
                if (x.UserName)    lh.push("<span class='nsn-dong-tk' title='Tài khoản đăng nhập'><i class='fas fa-user-circle' aria-hidden='true'></i>" + E(x.UserName) + "</span>");
                if (x.SoDienThoai) lh.push("<span title='Điện thoại'><i class='fas fa-phone-alt' aria-hidden='true'></i>" + E(x.SoDienThoai) + "</span>");
                if (x.CCCD)        lh.push("<span title='CCCD/CMND'><i class='far fa-id-card' aria-hidden='true'></i>" + E(x.CCCD) + "</span>");
                var lhHtml = lh.length ? "<div class='nsn-dong-lh'>" + lh.join("") + "</div>" : "";
                return dau + "<div class='nsn-dong" + (mo === x.Id ? " on" : "") + (chon[x.Id] ? " da" : "") + (an ? " nsn-an" : "") + "' data-i='" + i + "' role='option'>" +
                    "<label class='nsn-ck'><input type='checkbox' data-ck" + (chon[x.Id] ? " checked" : "") + " aria-label='Chọn " + E(x.HoTen) + "'></label>" +
                    "<div class='nsn-dong-nd'><div class='nsn-dong-ten'><b>" + E(x.HoTen) + "</b><span class='sb-ma'>" + E(x.MaNhanSu || "") + "</span>" + (x.IsActived ? "" : "<em class='nsn-nghi'>đã nghỉ</em>") + "</div>" +
                    (x.Khoi === "THOIVU"
                        ? "<small>" + (x.TV_ThangGanNhat ? E(x.TV_DuAnGanNhat || "—") + " · chi T" + (x.TV_ThangGanNhat % 100) + "/" + Math.floor(x.TV_ThangGanNhat / 100) + " · " + x.TV_SoThang + " tháng · " + Math.round(+x.TV_TongThucNhan || 0).toLocaleString("vi-VN") + " đ" : "chưa có chi trả thời vụ") + "</small>"
                        : "<small>" + E(x.PhongBan || "— chưa có phòng ban") + " · " + E(x.DonVi || "chưa có đơn vị") + (x.SoDuAn ? " · " + x.SoDuAn + " dự án" : "") + (x.LoaiNhanVienId == null ? " · <b class='nsn-nghi'>chưa có loại</b>" : "") + "</small>") + lhHtml + "</div>" +
                    "<span class='nsn-dodu' title='Thông tin bắt buộc: " + x.SoCo + "/" + x.SoBatBuoc + "'><i style='width:" + pt + "%' class='" + (pt < 75 ? "thap" : pt < 100 ? "vua" : "du") + "'></i></span></div>";
            }).join("") + (ds.length < tong ? "<div class='nsn-them'>Đang hiển thị " + ds.length + "/" + tong + (co ? " — đang tải thêm để nhóm đủ…" : " — cuộn để tải thêm") + "</div>" : ""));
            $r.find("[data-bo-chon]").prop("hidden", !Object.keys(chon).length);
        }
        var hen;
        $r.on("input", "[data-l=Tim]", function () { var v = this.value; clearTimeout(hen); hen = setTimeout(function () { loc.Tim = v.trim() || null; loc.Loi = null; tai(true); }, 300); })
          .on("change", "select[data-l]", function (e, tuDong) {
              var k = this.getAttribute("data-l"); loc[k] = this.value === "" ? null : this.value;
              if (k === "DonViId" && !tuDong) { try { sessionStorage.setItem(khoaDv(), this.value || ""); } catch (x) { } }
              if (k === "DonViId") {   // phòng ban chỉ của đơn vị đã chọn
                  loc.PhongBanId = null;
                  $r.find("[data-l=PhongBanId]").html("<option value=''>" + (loc.DonViId ? "Mọi phòng ban của đơn vị" : "Mọi phòng ban") + "</option>" + opt("PHONGBAN", loc.DonViId));
                  loc.DuAnId = null; $r.find("[data-l=DuAnId]").html("<option value=''>" + (loc.DonViId ? "Mọi dự án của đơn vị" : "Mọi dự án") + "</option>" + opt("DUAN", loc.DonViId));
                  demKhoiLai();
              }
              if (k === "TrangThai" || k === "LoaiNV") loc[k] = loc[k] == null ? null : +loc[k];
              capNhatLocDem(); tai(true);
          })
          .on("click", "[data-loc-mo]", function () {   // 08/12: mở/đóng "Ràng thêm điều kiện"
              var dangAn = $r.find(".nsn-loc-them").prop("hidden");
              $r.find(".nsn-loc-them").prop("hidden", !dangAn);
              $(this).attr("aria-expanded", dangAn).toggleClass("on", dangAn);
          })
          .on("click", ".nsn-chip[data-loi]", function () {
              if (this.getAttribute("data-chi-xem")) { coCau(); return; }
              var ma = this.getAttribute("data-loi"), on = loc.Loi !== ma;
              loc.Loi = on ? ma : null; loc.TrangThai = on ? null : 1; $r.find("[data-l=TrangThai]").val(on ? "" : "1");
              $r.find(".nsn-chip").removeClass("on"); if (on) $(this).addClass("on"); tai(true);
          })
          .on("click", "[data-cocau]", coCau)
          .on("click", ".nsn-khoi [data-khoi]", function () { doiKhoi(this.getAttribute("data-khoi")); })
          .on("scroll", ".nsn-ds-than", function () { if (this.scrollTop + this.clientHeight > this.scrollHeight - 120) tai(false); })
          .on("click", ".nsn-dong", function (e) { if ($(e.target).closest(".nsn-ck").length) return; moNguoi(ds[+this.getAttribute("data-i")].Id); })
          .on("change", "[data-ck]", function () { var x = ds[+$(this).closest(".nsn-dong").attr("data-i")]; if (this.checked) { chon[x.Id] = x.HoTen; dvOf[x.Id] = x.DonViId || ""; } else delete chon[x.Id]; $(this).closest(".nsn-dong").toggleClass("da", this.checked); capNhatChon(); })
          .on("change", "[data-chon-trang]", function () { var on = this.checked; ds.forEach(function (x) { if (on) { chon[x.Id] = x.HoTen; dvOf[x.Id] = x.DonViId || ""; } else delete chon[x.Id]; }); veDs(); capNhatChon(); })
          .on("change", "[data-nhom-n]", function () { nhomN = this.value || ""; dongN = {}; try { localStorage.setItem("nsnNhom", nhomN); } catch (e) { } veDs(); if (nhomHop(nhomN) && ds.length < tong) tai(false); })
          .on("click keydown", ".nsn-nhom", function (e) {
              if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault(); e.stopPropagation();
              var g = this.getAttribute("data-nk"), moLai = !!dongN[g]; if (moLai) delete dongN[g]; else dongN[g] = 1;
              $(this).attr("aria-expanded", moLai).nextUntil(".nsn-nhom, .nsn-them").toggleClass("nsn-an", !moLai);
          })
          .on("click", "[data-bo-chon]", function () { chon = {}; $r.find("[data-chon-trang]").prop("checked", false); veDs(); capNhatChon(); })
          .on("click", "[data-chon-het]", chonHet)
          .on("keydown", ".nsn-ds-than", function (e) {
              var i = ds.findIndex(function (x) { return x.Id === mo; });
              if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); i = Math.max(0, Math.min(ds.length - 1, i + (e.key === "ArrowDown" ? 1 : -1))); if (ds[i]) { moNguoi(ds[i].Id); var d = $r.find(".nsn-dong[data-i=" + i + "]")[0]; if (d) d.scrollIntoView({ block: "nearest" }); } }
              else if (e.key === " " && ds[i]) { e.preventDefault(); $r.find(".nsn-dong[data-i=" + i + "] [data-ck]").trigger("click"); }
          });
        function chonHet() {
            var n = Math.min(tong, 2000), lay = $.extend({}, loc, { SoDong: 500 }), cac = [], t = 1;
            var b = $r.find("[data-chon-het]").prop("disabled", true).text("Đang chọn…");
            (function buoc() {
                api("ds", $.extend(lay, { Trang: t })).then(function (d) {
                    (d.Dong || []).forEach(function (x) { if (cac.length < 2000) { cac.push(x); chon[x.Id] = x.HoTen; dvOf[x.Id] = x.DonViId || ""; } });
                    if (cac.length < n && (d.Dong || []).length === 500) { t++; buoc(); return; }
                    b.prop("disabled", false).text("Chọn tất cả"); veDs(); capNhatChon();
                    if (tong > 2000) bao("Đã chọn 2.000 người đầu tiên (giới hạn mỗi lần sửa hàng loạt).");
                }, function (m) { b.prop("disabled", false).text("Chọn tất cả"); bao(m, true); });
            })();
        }
        // 08/12: đếm số "điều kiện ràng thêm" đang bật (combobox phụ) → badge trên nút; có điều kiện thì mở sẵn panel
        function capNhatLocDem(moSan) {
            var n = ["DonViId", "PhongBanId", "DuAnId", "LoaiNV", "ThieuCot"].filter(function (k) { return loc[k]; }).length;
            $r.find(".nsn-loc-dem").prop("hidden", !n).text(n);
            $r.find("[data-loc-mo]").toggleClass("co-loc", !!n);
            if (false && moSan && n && $r.find(".nsn-loc-them").prop("hidden")) {   // 11/12: chủ dự án «vùng filter mặc định cho ẩn» — không tự mở, số điều kiện hiện trên nút «Lọc»
                $r.find(".nsn-loc-them").prop("hidden", false); $r.find("[data-loc-mo]").attr("aria-expanded", "true").addClass("on"); }
        }
        function capNhatChon() { var n = Object.keys(chon).length; $r.find("[data-bo-chon]").prop("hidden", !n); if (n >= 2) veLoat(); else if (mo) moNguoi(mo); else if (!n) $r.find(".nsn-hs").html("<div class='nsn-trong'><i class='fas fa-user-edit'></i><br>Chọn một người để xem và sửa nhanh hồ sơ.</div>"); }

        // ---- hồ sơ 1 người ----
        function moNguoi(id) {
            mo = id; $r.find(".nsn-dong").removeClass("on").filter(function () { return ds[+this.getAttribute("data-i")].Id === id; }).addClass("on");
            if (Object.keys(chon).length >= 2) return;
            $r.find(".nsn-hs").html("<div class='nsn-trong'><i class='fas fa-circle-notch fa-spin'></i></div>");
            api("doc", { Id: id }).then(function (d) { if (mo !== id) return; hs = d; veHs(); }, function (m) { $r.find(".nsn-hs").html("<div class='nsn-trong'>" + E(m) + "</div>"); });
        }
        function hienGT(f, v) {
            if (v == null || v === "") return "";
            if (f.Kieu === "chon") return dm.ten[f.Nguon + "|" + String(v).toUpperCase()] || v;
            if (f.Kieu === "date") return ngay(v); if (f.Kieu === "so") return so(v); if (f.Kieu === "bit") return v === "1" ? "Có" : "Không";
            return v;
        }
        function oNhap(f) {
            var v = f.GiaTri == null ? "" : f.GiaTri, a = " data-cot='" + f.Cot + "' aria-label='" + E(f.Nhan) + "'";
            var moLoai = f.Cot === "LoaiNhanVienId" && (v == null || v === "");   // chưa có loại → chọn ngay (đã có loại → đổi ở hồ sơ đầy đủ)
            if (!(o.sua && (f.ChoSua || moLoai))) return "<span class='nsn-xem'>" + (E(hienGT(f, v)) || "<i class='nsn-mo'>—</i>") + "</span>";
            if (f.Kieu === "chon") {
                var cha = f.Cot === "PhongBanId" ? giaTri("DonViId") : null;
                return "<select" + a + "><option value=''>—</option>" + opt(f.Nguon, cha, v) + "</select>";
            }
            if (f.Kieu === "date") return "<input type='date'" + a + " value='" + E(v) + "'>";
            if (f.Kieu === "bit") return "<label class='nsn-bat'><input type='checkbox'" + a + (v === "1" ? " checked" : "") + "> Có</label>";
            if (f.Kieu === "dai") return "<textarea rows='1'" + a + ">" + E(v) + "</textarea>";
            return "<input type='text'" + a + (f.Kieu === "so" ? " inputmode='decimal'" : "") + " value='" + E(f.Kieu === "so" ? so(v) : v) + "'>";
        }
        function giaTri(cot) { var f = (hs.Truong || []).find(function (x) { return x.Cot === cot; }); return f ? f.GiaTri : null; }
        function veHs() {
            var n = hs.NhanSu || {}, nhom = [], theo = {};
            var q = chuan(timTr);
            // ưu tiên khớp tên trường / giá trị; chỉ khi không trường nào khớp mới lấy cả nhóm có tên khớp
            var khopTruong = q && (hs.Truong || []).some(function (f) { return chuan(f.Nhan + " " + f.Cot + " " + hienGT(f, f.GiaTri)).indexOf(q) >= 0; });
            var laTV = loc.Khoi === "THOIVU";
            // 08/12: "ô còn thiếu & sửa được" = đang trống + được phép sửa tại đây (bỏ ô khoá/sửa ở quá trình lương·hợp đồng). LoaiNhanVienId trống cũng cho chọn.
            var moLoaiF = function (f) { return f.Cot === "LoaiNhanVienId" && (f.GiaTri == null || f.GiaTri === ""); };   // loại NV trống vẫn cho chọn tại đây
            var suaDuoc = function (f) { var trong = f.GiaTri == null || f.GiaTri === ""; return trong && o.sua && (f.ChoSua || moLoaiF(f)); };
            (hs.Truong || []).forEach(function (f) {
                if (laTV && !TV_TRUONG[f.Cot]) return;   // thời vụ: hồ sơ rút gọn (định danh, giấy tờ, liên hệ, ngân hàng)
                if (dienThieu && !suaDuoc(f)) return;     // 08/12: chế độ Điền thiếu — chỉ ô trống & sửa được
                if (q && chuan(khopTruong ? f.Nhan + " " + f.Cot + " " + hienGT(f, f.GiaTri) : f.Nhom).indexOf(q) < 0) return;
                if (chiTrong && f.GiaTri != null && f.GiaTri !== "") return;
                if (!theo[f.Nhom]) { theo[f.Nhom] = []; nhom.push(f.Nhom); } theo[f.Nhom].push(f);
            });
            var tr = (hs.Truong || []).filter(function (f) { return f.GiaTri == null || f.GiaTri === ""; }).length;
            var thieuBB = (hs.Truong || []).filter(function (f) { return f.BatBuoc && (f.GiaTri == null || f.GiaTri === ""); }).length;
            // 08/12: số ô CÒN THIẾU mà sửa được ngay tại đây (để gắn số lên nút "Điền thông tin thiếu")
            var thieuSua = (hs.Truong || []).filter(function (f) { return (!laTV || TV_TRUONG[f.Cot]) && suaDuoc(f); }).length;
            $r.find(".nsn-hs").html(
                "<div class='nsn-hs-dau'><i class='fas fa-user-circle nsn-av'></i><div class='nsn-hs-ten'><b>" + E(n.HoTen) + "</b><span class='sb-ma'>" + E(n.MaNhanSu || "") + (n.UserName ? " · TK " + E(n.UserName) : "") + "</span>" +
                "<small>" + E(n.PhongBan || "chưa có phòng ban") + " · " + E(n.DonVi || "chưa có đơn vị") + (n.NgaySua ? " · sửa " + kendo.toString(kendo.parseDate(n.NgaySua), "dd/MM/yyyy HH:mm") + " " + E(n.NguoiSua || "") : "") + "</small></div>" +
                "<span class='nsn-hs-nut'><button type='button' class='nsn-nut' data-ls title='Nhật ký sửa nhanh + phục hồi'><i class='fas fa-history'></i><span>Lịch sử</span></button>" +
                "<button type='button' class='nsn-nut' data-360 title='Lịch sử 360°: đợt làm việc, nhóm, hồ sơ, bậc lương, dự án, thu nhập theo tháng'><i class='fas fa-stream'></i><span>360°</span></button>" +
                // 12/12/2026 đa đơn vị B2c: các đơn vị người này làm việc (quan hệ chính / phụ, loại + mức lương ở đơn vị phụ, kết thúc / mở lại, nhật ký)
                (window.SBNsDonVi && SBNsDonVi.moQuanHe ? "<button type='button' class='nsn-nut' data-dvlv title='Đơn vị làm việc: đơn vị chính + đơn vị làm thêm, loại nhân viên / mức lương ở đơn vị phụ'><i class='fas fa-building'></i><span>Đơn vị</span></button>" : "") +
                (o.sua ? "<button type='button' class='nsn-nut' data-cn title='Chuyển nhóm: thời vụ ↔ chính thức / CTV (theo ngày, hoàn tác được)'><i class='fas fa-exchange-alt'></i><span>Chuyển nhóm</span></button>" : "") +
                // 03/12: «Xem thông tin» = PopupView (chỉ xem) · «Hồ sơ đầy đủ» = PopupDetail (sửa quá trình, hợp đồng, lương…)
                (window.xemThongTin ? "<button type='button' class='nsn-nut' data-xemtt title='Xem thông tin hồ sơ (chỉ xem)'><i class='far fa-eye'></i><span>Xem thông tin</span></button>" : "") +
                "</span>" +
                // 11/12/2026: chủ dự án «cửa sổ nhúng hãy cho nút mở ra popup như mặc định» — nút ⤢ góc phải khung chi tiết mở popup mặc định
                // (quyền sửa → PopupDetail như nút Sửa ở lưới, không → PopupView); thay nút chữ «Hồ sơ đầy đủ» cùng chức năng (không trùng)
                ((o.sua && window.suaThongTin) || window.xemThongTin ? "<button type='button' class='nsn-nut nsn-mopopup' data-day title='Mở dạng popup (như mặc định): " + (o.sua && window.suaThongTin ? "cập nhật hồ sơ đầy đủ — quá trình, hợp đồng, lương…" : "xem hồ sơ") + "' aria-label='Mở dạng popup'><i class='fas fa-expand-alt' aria-hidden='true'></i></button>" : "") + "</div>" +
                "<div class='nsn-hs-cong'><label class='nsn-tim'><i class='fas fa-filter'></i><input type='search' data-tim-truong placeholder='Tìm trường: cccd, ngân hàng, quê quán…' value='" + E(timTr) + "' aria-label='Tìm trường thông tin'></label>" +
                // 08/12: nút điền thẳng những ô còn thiếu (chỉ ô sửa được, điền tới đâu lưu tới đó)
                (o.sua && (thieuSua || dienThieu) ? "<button type='button' class='nsn-nut-nho nsn-dthieu" + (dienThieu ? " on" : "") + "' data-dien-thieu aria-pressed='" + dienThieu + "' title='Chỉ hiện các ô còn thiếu & sửa được — điền tới đâu lưu tới đó, không cần điền đủ'><i class='fas fa-" + (dienThieu ? "list" : "bolt") + "'></i> " + (dienThieu ? "Xem tất cả trường" : "Điền thông tin thiếu") + (thieuSua ? " <b>" + thieuSua + "</b>" : "") + "</button>" : "") +
                "<label class='nsn-bat'><input type='checkbox' data-chi-trong" + (chiTrong ? " checked" : "") + "> Chỉ trường trống <b>" + tr + "</b></label>" +
                (thieuBB ? "<span class='nsn-canh'><i class='fas fa-exclamation-triangle'></i>Thiếu " + thieuBB + " thông tin bắt buộc</span>" : "") + "</div>" +
                (dienThieu ? "<div class='nsn-dthieu-nhac'><i class='fas fa-info-circle'></i>Chỉ hiện ô còn thiếu mà bạn được phép sửa. Điền tới đâu lưu tới đó, không cần điền đủ." + (thieuSua ? "" : " Đã điền đủ các ô cần thiết.") + "</div>" : "") +
                "<div class='nsn-nhomnav'>" + nhom.map(function (g) { return "<a href='javascript:void(0)' data-den='" + E(g) + "'>" + E(g.replace(/^\d+\|/, "")) + " <small>" + theo[g].length + "</small></a>"; }).join("") + "</div>" +
                "<div class='nsn-truong'><fieldset class='nsn-tv nsn-cb' hidden><legend>Cảnh báo sai sót <button type='button' class='nsn-nut-nho' data-cb-lai title='Kiểm tra lại'><i class='fas fa-redo'></i> Kiểm tra lại</button></legend><div class='nsn-cb-than'></div></fieldset>" + (nhom.length ? nhom.map(function (g) {
                    return "<fieldset data-nhom='" + E(g) + "'><legend>" + E(g.replace(/^\d+\|/, "")) + "</legend><div class='nsn-o-luoi'>" + theo[g].map(function (f) {
                        return "<div class='nsn-o" + (f.BatBuoc && !f.GiaTri ? " nsn-thieu" : "") + "'" + (f.Kieu === "dai" ? " data-dai='1'" : "") + "><label>" + E(f.Nhan) + (f.BatBuoc ? " <i class='nsn-bb'>*</i>" : "") +
                            (!f.ChoSua && !(o.sua && moLoaiF(f)) ? " <i class='fas fa-lock nsn-khoa' title='Chỉ xem — sửa ở quá trình lương / hợp đồng / đợt làm việc để giữ lịch sử theo ngày'></i>" : "") +
                            (f.SoLanSua ? " <i class='fas fa-history nsn-dasua' title='Đã sửa nhanh " + f.SoLanSua + " lần'></i>" : "") + "</label>" + oNhap(f) + "<span class='nsn-tt' aria-live='polite'></span></div>";
                    }).join("") + "</div></fieldset>";
                }).join("") : "<div class='nsn-trong'>" + (dienThieu ? "<i class='fas fa-check-circle' style='color:var(--color-success,#2e9e5b)'></i><br>Không còn ô nào thiếu mà bạn sửa được ở đây." + (thieuBB ? "<br><small>Còn " + thieuBB + " thông tin bắt buộc khoá — sửa ở quá trình lương / hợp đồng / đợt làm việc.</small>" : "") : "Không có trường khớp “" + E(timTr) + "”.") + "</div>") + "<fieldset class='nsn-tv nsn-da'><legend>Dự án</legend><div class='nsn-da-than'><i class='fas fa-circle-notch fa-spin'></i></div></fieldset>" +
                (laTV ? "<fieldset class='nsn-tv'><legend>Chi trả thời vụ</legend><div class='nsn-tv-than'><i class='fas fa-circle-notch fa-spin'></i></div></fieldset>" : "") + "</div>");
            veDuAn(n.Id); veCanhBao(n.Id);
            if (laTV) veChiTra(n.Id);
        }
        // ---- CẢNH BÁO SAI SÓT (dữ liệu thật KHÔNG tự sửa — người dùng bấm «Cập nhật», có nhật ký + phục hồi) ----
        function hangDoi() { return /^(SS_|TV_THIEU|CX_|THIEU_|PB_|TK_)/.test(loc.Loi || ""); }
        function sangNguoiKe(buoc) {
            var i = ds.findIndex(function (x) { return x.Id === mo; }) + (buoc || 1);
            if (ds[i]) { moNguoi(ds[i].Id); var d = $r.find(".nsn-dong[data-i=" + i + "]")[0]; if (d) d.scrollIntoView({ block: "nearest" }); }
            else bao(buoc < 0 ? "Đang ở người đầu danh sách." : "Đã hết danh sách cần xử lý — bấm «Kiểm tra lại» trên chip để tải lại.");
        }
        function veCanhBao(id) {
            api("canhbao", { Id: id }).then(function (d) {
                if (mo !== id) return;
                var l = d.Loi || [], anh = d.Anh || [], $f = $r.find(".nsn-cb");
                var coCCCD = l.some(function (x) { return x.Cot === "CCCD"; });
                if (!l.length && !(anh.length && coCCCD)) { $f.prop("hidden", true); if (hangDoi()) $f.prop("hidden", false).find(".nsn-cb-than").html("<p class='nsn-ok'><i class='fas fa-check-circle'></i>Không còn sai sót.</p>" + nutHang()); return; }
                var ic = { bad: "times-circle", warn: "exclamation-triangle", info: "info-circle" };
                $f.prop("hidden", false).find(".nsn-cb-than").html(l.map(function (x, k) {
                    return "<div class='nsn-cb-dong nsn-cb-" + x.MucDo + "'><i class='fas fa-" + (ic[x.MucDo] || "info-circle") + "'></i><span>" + E(x.NoiDung) + "</span>" +
                        (o.sua && x.GiaTriGoiY ? "<button type='button' class='nsn-nut' data-cb-ap='" + k + "' title='Cập nhật «" + E(x.Nhan) + "» = " + E(x.GiaTriGoiY) + "'><i class='fas fa-check'></i><span>Cập nhật theo gợi ý</span></button>" : "") +
                        (o.sua ? "<button type='button' class='nsn-nut-nho' data-cb-sua='" + E(x.Cot) + "'>Sửa tay</button>" : "") + "</div>";
                }).join("") +
                    (anh.length && (coCCCD || loc.Khoi === "THOIVU") ? "<div class='nsn-cb-anh'><small>Ảnh CCCD khớp họ tên — bấm để xem to, đối chiếu rồi nhập số:</small><div>" +
                        anh.map(function (a) { return "<a href='" + E(a.DuongDan) + "' data-sb-xem target='_blank' rel='noopener' title='" + E((a.MaDuAn || "") + " · " + (a.TenFile || "")) + "'><img src='" + E(a.DuongDan) + "' alt='Ảnh CCCD' loading='lazy'></a>"; }).join("") + "</div></div>" : "") + nutHang());
                $f.data("loi", l);
            }, function (m) { $r.find(".nsn-cb").prop("hidden", false).find(".nsn-cb-than").html("<p class='nsn-ghi'>" + E(m) + "</p>"); });
        }
        function nutHang() { return hangDoi() ? "<div class='nsn-cb-hang'><button type='button' class='nsn-nut-nho' data-cb-ke='-1'><i class='fas fa-arrow-up'></i> Người trước</button><button type='button' class='nsn-nut-nho' data-cb-ke='1'>Bỏ qua → người kế <i class='fas fa-arrow-down'></i></button><small>Alt+↑ / Alt+↓</small></div>" : ""; }
        $r.on("click", "[data-cb-ap]", function () {
            var x = ($r.find(".nsn-cb").data("loi") || [])[+this.getAttribute("data-cb-ap")]; if (!x) return;
            if (!confirm("Cập nhật «" + x.Nhan + "»" + (x.GiaTriHoSo ? " từ «" + x.GiaTriHoSo + "»" : "") + " thành «" + x.GiaTriGoiY + "»?\n(Có nhật ký, phục hồi được trong «Lịch sử».)")) return;
            var b = $(this).prop("disabled", true);
            api("luu", { Ids: mo, Cot: x.Cot, GiaTri: x.GiaTriGoiY }).then(function () {
                bao("Đã cập nhật " + x.Nhan + ".");
                if (hangDoi()) { var id = mo; veCanhBao(id); setTimeout(function () { if (mo === id && $r.find(".nsn-cb-dong").length === 0) sangNguoiKe(1); }, 900); } else moNguoi(mo);
            }, function (m) { b.prop("disabled", false); bao(m, true); });
        }).on("click", "[data-cb-sua]", function () {
            var cot = this.getAttribute("data-cb-sua"), i = $r.find(".nsn-truong [data-cot='" + cot + "']")[0];
            if (i) { i.scrollIntoView({ behavior: "smooth", block: "center" }); setTimeout(function () { i.focus(); if (i.select) i.select(); }, 250); }
            else bao("Trường này đang ẩn theo bộ lọc trường — xoá ô «Tìm trường».", true);
        }).on("click", "[data-cb-lai]", function () { if (mo) veCanhBao(mo); })
          .on("click", "[data-cb-ke]", function () { sangNguoiKe(+this.getAttribute("data-cb-ke")); });
        $(document).on("keydown.nsnHang", function (e) { if (!e.altKey || !$r.is(":visible") || !mo) return; if (e.key === "ArrowDown") { e.preventDefault(); sangNguoiKe(1); } else if (e.key === "ArrowUp") { e.preventDefault(); sangNguoiKe(-1); } });
        // dự án của 1 người: gắn trực tiếp (bỏ được) · phân công qua tài khoản · có chi trả thời vụ; gắn thêm dự án ngay tại đây
        function veDuAn(id) {
            api("duan", { Id: id }).then(function (l) {
                if (mo !== id) return;
                var nguon = function (x) { return [x.GanTrucTiep ? "gắn trực tiếp" : "", x.PhanCong ? "phân công (tài khoản)" : "", x.ChiTraTV ? "chi trả thời vụ" : ""].filter(Boolean).join(" · "); };
                $r.find(".nsn-da-than").html((l.length ? "<table class='nsn-ls'><thead><tr><th>Dự án</th><th>Công ty quản lý</th><th>Nguồn</th><th></th></tr></thead><tbody>" + l.map(function (x) {
                        return "<tr><td><span class='sb-ma'>" + E(x.MaDuAn || "") + "</span> <span class='sb-ten' title='" + E(x.TenDuAn) + "'>" + E(x.TenDuAn || "") + "</span></td><td>" + E((x.DonVi || "").replace("CÔNG TY CỔ PHẦN CÔNG NGHỆ ", "")) + "</td><td><small>" + nguon(x) + "</small></td>" +
                            "<td>" + (o.sua && x.GanTrucTiep ? "<button type='button' class='nsn-nut-nho' data-da-bo='" + x.DuAnId + "' title='Bỏ gắn trực tiếp (phân công / chi trả không đổi)'>Bỏ gắn</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<p class='nsn-ghi'>Chưa thuộc dự án nào.</p>") +
                    (o.sua ? "<div class='nsn-da-them'><select data-da-chon aria-label='Chọn dự án'><option value=''>Gắn vào dự án…</option>" + opt("DUAN", loc.DonViId) + "</select><button type='button' class='nsn-nut' data-da-gan><i class='fas fa-link'></i><span>Gắn</span></button></div>" : ""));
            }, function (m) { $r.find(".nsn-da-than").html("<p class='nsn-ghi'>" + E(m) + "</p>"); });
        }
        function ganDuAn(ids, duAn, bo) {
            return api(bo ? "duan-bo" : "duan-gan", { Ids: ids, DuAnId: duAn }).then(function (k) {
                bao(bo ? "Đã bỏ gắn " + (k.SoBo || 0) + " người khỏi dự án." : "Đã gắn " + (k.SoGan || 0) + "/" + (k.SoChon || 0) + " người vào dự án" + ((k.SoChon || 0) > (k.SoGan || 0) ? " (số còn lại đã thuộc dự án)" : "") + ".");
                return k;
            }, function (m) { bao(m, true); return $.Deferred().reject(m).promise(); });
        }
        $r.on("click", "[data-da-gan]", function () { var d = $r.find("[data-da-chon]").val(); if (!d) { bao("Chọn dự án trước.", true); return; } ganDuAn(mo, d).then(function () { veDuAn(mo); }); })
          .on("click", "[data-da-bo]", function () { var d = this.getAttribute("data-da-bo"); ganDuAn(mo, d, true).then(function () { veDuAn(mo); }); })
          .on("click", "[data-loat-da]", function () {
              var d = $r.find("[data-loat-da-chon]").val(), bo = this.getAttribute("data-loat-da") === "bo", n = Object.keys(chon).length;
              if (!d) { bao("Chọn dự án trước.", true); return; }
              if (!confirm((bo ? "Bỏ gắn " : "Gắn ") + n + " người " + (bo ? "khỏi" : "vào") + " dự án đã chọn?")) return;
              ganDuAn(Object.keys(chon).join(","), d, bo).then(function () { tai(true); });
          });
        // chi trả thời vụ (chỉ đọc) — theo dự án + từng tháng; bảng tài chính kiểu Excel (data-sbx)
        function veChiTra(id) {
            api("thoivu", { Id: id }).then(function (d) {
                if (mo !== id) return;
                var t = function (v) { return Math.round(+v || 0).toLocaleString("vi-VN"); }, l = d.Dong || [];
                $r.find(".nsn-tv-than").html(!l.length ? "<p class='nsn-ghi'>Chưa có lần chi trả thời vụ nào.</p>" :
                    "<table class='nsn-ls' data-sbx><thead><tr><th>Dự án</th><th>Số tháng</th><th>Thành tiền</th><th>Thuế TNCN</th><th>Thực nhận</th></tr></thead><tbody>" +
                    (d.TheoDuAn || []).map(function (x) { return "<tr><td><span class='sb-ma'>" + E(x.MaDuAn || "—") + "</span></td><td>" + x.SoThang + "</td><td>" + t(x.ThanhTien) + "</td><td>" + t(x.Thue) + "</td><td>" + t(x.ThucNhan) + "</td></tr>"; }).join("") + "</tbody></table>" +
                    "<table class='nsn-ls' data-sbx><thead><tr><th>Tháng</th><th>Dự án</th><th>Nội dung</th><th>Thực nhận</th><th>Tài khoản</th></tr></thead><tbody>" +
                    l.map(function (x) { return "<tr><td>" + x.Thang + "/" + x.Nam + "</td><td><span class='sb-ma'>" + E(x.MaDuAn || "—") + "</span></td><td>" + E(x.NoiDung || "") + "</td><td>" + t(x.ThucNhan) + "</td><td>" + E((x.SoTaiKhoan || "") + (x.NganHang ? " · " + x.NganHang : "")) + "</td></tr>"; }).join("") + "</tbody></table>");
            }, function (m) { $r.find(".nsn-tv-than").html("<p class='nsn-ghi'>" + E(m) + "</p>"); });
        }
        // chuyển khối: danh sách, kiểm tra, hồ sơ đều theo khối; nhớ lựa chọn
        function doiKhoi(ma) {
            if (!ma || ma === loc.Khoi) return;
            loc.Khoi = ma; try { localStorage.setItem("nsnKhoi", ma); } catch (e) { }
            loc.Loi = null; loc.LoaiNV = null; loc.PhongBanId = null; if (loc.SapXep === "chigan" && ma !== "THOIVU") loc.SapXep = "ten";
            chon = {}; mo = null; hs = null;
            $r.find(".nsn").attr("data-khoi", ma);
            dongN = {}; $r.find("[data-nhom-n]").html(optNhom());   // 04/12: cách nhóm theo khối (thời vụ: dự án / tháng chi)
            $r.find("[data-khoi]").not(".nsn").each(function () { this.setAttribute("aria-selected", this.getAttribute("data-khoi") === ma); });
            $r.find("[data-l=LoaiNV]").val(""); $r.find("[data-l=PhongBanId]").val(""); $r.find("[data-l=SapXep]").val(loc.SapXep);
            $r.find(".nsn-hs").html("<div class='nsn-trong'><i class='fas fa-user-edit'></i><br>Chọn một người để xem và sửa nhanh hồ sơ.</div>");
            api("kiemtra", { Khoi: ma }).then(veLoi); tai(true);
        }
        $r.on("input", "[data-tim-truong]", function () { timTr = this.value; var p = this.selectionStart; veHs(); var i = $r.find("[data-tim-truong]")[0]; i.focus(); try { i.setSelectionRange(p, p); } catch (e) { } })
          .on("change", "[data-chi-trong]", function () { chiTrong = this.checked; if (chiTrong) dienThieu = false; veHs(); })
          .on("click", "[data-dien-thieu]", function () { dienThieu = !dienThieu; if (dienThieu) { chiTrong = false; timTr = ""; } veHs(); })
          .on("click", "[data-den]", function () { var f = $r.find("fieldset[data-nhom='" + this.getAttribute("data-den") + "']")[0]; if (f) f.scrollIntoView({ behavior: "smooth", block: "start" }); })
          .on("click", "[data-day]", function () { if (!mo) return; if (o.sua && window.suaThongTin) suaThongTin(mo); else if (window.xemThongTin) xemThongTin(mo); })
          .on("click", "[data-xemtt]", function () { if (window.xemThongTin && mo) xemThongTin(mo); })
          .on("click", "[data-ls]", function () { lichSu(mo); })
          .on("click", "[data-360]", function () { var id = mo; nap3(function (m) { m.lichSu360(id); }); })
          .on("click", "[data-dvlv]", function () { if (window.SBNsDonVi) SBNsDonVi.moQuanHe(mo, $(this).closest(".nsn-hs").find(".nsn-hs-ten b").first().text(), !o.sua); })
          .on("click", "[data-cn]", function () { var id = mo, ten = (hs.NhanSu || {}).HoTen; nap3(function (m) { m.chuyenNhom([id], ten, lamMoi3); }); })
          .on("click", "[data-xuat-x]", function () { var ten = {}; Object.keys(dm.ten).forEach(function (k) { ten[k] = dm.ten[k]; }); nap3(function (m) { m.xuatExcel({ truong: dm.truong, ten: ten, ids: Object.keys(chon), loc: $.extend({}, loc), tong: tong }); }); })
          .on("click", "[data-nhap-x]", function () { nap3(function (m) { m.nhapExcel(lamMoi3); }); })
          .on("click", "[data-loat-cn]", function () { var ids = Object.keys(chon), ten = Object.values(chon).slice(0, 5).join(", ") + (ids.length > 5 ? "…" : ""); nap3(function (m) { m.chuyenNhom(ids, ten, lamMoi3); }); })
          .on("change", ".nsn-truong [data-cot]", function () { luuO(this); })
          .on("keydown", ".nsn-truong input[type=text]", function (e) { if (e.key === "Enter") { e.preventDefault(); this.blur(); } });
        function luuO(inp) {
            var cot = inp.getAttribute("data-cot"), f = hs.Truong.find(function (x) { return x.Cot === cot; }), v = inp.type === "checkbox" ? (inp.checked ? "1" : "0") : inp.value;
            var tt = $(inp).closest(".nsn-o").find(".nsn-tt").attr("class", "nsn-tt dang").html("<i class='fas fa-circle-notch fa-spin'></i>");
            api("luu", { Ids: mo, Cot: cot, GiaTri: v }).then(function (k) {
                f.GiaTri = v === "" ? null : v; f.SoLanSua = (f.SoLanSua || 0) + (k && k.SoDoi ? 1 : 0);
                tt.attr("class", "nsn-tt ok").html("<i class='fas fa-check'></i>");
                if (cot === "DonViId" || cot === "PhongBanId" || cot === "HoTen" || cot === "MaNhanSu") {
                    if (k && k.SoBoPhongBan) bao("Đã đổi đơn vị — phòng ban cũ không thuộc đơn vị mới nên đã bỏ, hãy chọn phòng ban mới.");
                    moNguoi(mo); var x = ds.find(function (y) { return y.Id === mo; });
                    api("ds", $.extend({}, loc, { Tim: (x && x.MaNhanSu) || null, Trang: 1, SoDong: 5 })).then(function (d) { var m = (d.Dong || []).find(function (y) { return y.Id === mo; }); if (m && x) { $.extend(x, m); veDs(); } });
                }
            }, function (m) { tt.attr("class", "nsn-tt loi").html("<i class='fas fa-times'></i> " + E(m)); });
        }

        // ---- sửa hàng loạt ----
        // 03/12: module quản lý 3 nhóm (chuyển nhóm, lịch sử 360°) — nạp khi cần
        function nap3(f) { if (window.SBNs3Nhom) f(window.SBNs3Nhom); else $.ajax({ url: "/js/sb-ns-3nhom.js?v=1212tt", dataType: "script", cache: true }).done(function () { f(window.SBNs3Nhom); }); }
        // 11/12: số trên thẻ khối đếm theo CÙNG đơn vị đang lọc (trước đếm mọi đơn vị → «Chính thức 15» mà danh sách 14); khối không có ai trả về 0
        function demKhoiLai() {
            return api("khoi", { DonViId: loc.DonViId || null }).then(function (k) {
                demKhoi = {}; (k || []).forEach(function (x) { demKhoi[x.Khoi] = x; });
                ["CHINHTHUC", "CTV", "THOIVU", "CHUAXAC"].forEach(function (m) { var x = demKhoi[m] || {}; $r.find(".nsn-khoi [data-khoi='" + m + "'] b").text(x.DangLam || 0); $r.find(".nsn-khoi [data-khoi='" + m + "'] small").text("/" + (x.Tong || 0)); });
                var t = tongKhoi(); $r.find(".nsn-khoi [data-khoi='TATCA'] b").text(t.DangLam); $r.find(".nsn-khoi [data-khoi='TATCA'] small").text("/" + t.Tong);
            }, function () { });
        }
        function lamMoi3() { demKhoiLai(); tai(true); if (mo) moNguoi(mo); }
        function veLoat() {
            var n = Object.keys(chon).length, ten = Object.values(chon).slice(0, 6).join(", ") + (n > 6 ? "…" : "");
            $r.find(".nsn-hs").html("<div class='nsn-hs-dau'><i class='fas fa-users nsn-av'></i><div class='nsn-hs-ten'><b>Sửa hàng loạt cho " + n.toLocaleString("vi-VN") + " người</b><small>" + E(ten) + "</small></div></div>" +
                "<div class='nsn-loat'><label>Trường cần sửa<select data-loat-cot><option value=''>Chọn trường…</option>" +
                dm.truong.filter(function (f) { return (f.ChoSua || (f.Cot === "LoaiNhanVienId" && loc.Khoi === "CHUAXAC")) && !/^(MaNhanSu|CCCD)$/.test(f.Cot); }).map(function (f) { return "<option value='" + f.Cot + "'>" + E(f.Nhom.replace(/^\d+\|/, "") + " › " + f.Nhan) + "</option>"; }).join("") +
                "</select></label><label>Giá trị mới<span data-loat-o><input type='text' disabled placeholder='Chọn trường trước'></span></label>" +
                "<p class='nsn-ghi'>Mỗi thay đổi được ghi nhật ký; có thể hoàn tác cả lô ngay sau khi áp dụng. Phòng ban chỉ chọn được khi tất cả người đã chọn cùng một đơn vị.</p>" +
                "<div class='nsn-loat-nut'><button type='button' class='nsn-nut chinh' data-loat-ap disabled><i class='fas fa-check'></i><span>Áp dụng</span></button></div><div class='nsn-loat-kq'></div>" +
                // 03/12: chuyển nhóm hàng loạt (thời vụ ↔ trả lương) — theo ngày, xem trước, hoàn tác
                (o.sua ? "<div class='nsn-loat-nut'><button type='button' class='nsn-nut' data-loat-cn><i class='fas fa-exchange-alt'></i><span>Chuyển nhóm " + n.toLocaleString("vi-VN") + " người…</span></button></div>" : "") +
                // 03/12: gắn hàng loạt vào DỰ ÁN (nhân sự ngoài không có tài khoản vẫn gắn được)
                (o.sua ? "<label>Dự án<select data-loat-da-chon><option value=''>Chọn dự án…</option>" + opt("DUAN", loc.DonViId) + "</select></label>" +
                    "<div class='nsn-loat-nut'><button type='button' class='nsn-nut' data-loat-da='gan'><i class='fas fa-link'></i><span>Gắn vào dự án</span></button><button type='button' class='nsn-nut' data-loat-da='bo'><i class='fas fa-unlink'></i><span>Bỏ gắn</span></button></div>" : "") + "</div>");
        }
        $r.on("change", "[data-loat-cot]", function () {
            var f = dm.truong.find(function (x) { return x.Cot === this.value; }, this);
            if (!f) { $r.find("[data-loat-o]").html("<input type='text' disabled>"); $r.find("[data-loat-ap]").prop("disabled", true); return; }
            var cha = null;
            if (f.Cot === "PhongBanId") { var dv = {}; Object.keys(chon).forEach(function (id) { dv[dvOf[id] == null ? "?" : dvOf[id]] = 1; }); var k = Object.keys(dv); cha = k.length === 1 && k[0] && k[0] !== "?" ? k[0] : "__khac"; }
            $r.find("[data-loat-o]").html(oNhap($.extend({}, f, { GiaTri: null, ChoSua: true })).replace("data-cot=", "data-loat-v data-x="));
            if (cha) $r.find("[data-loat-o] select").html("<option value=''>—</option>" + (cha === "__khac" ? "" : opt("PHONGBAN", cha)));
            if (cha === "__khac") $r.find(".nsn-loat-kq").html("<span class='nsn-canh'><i class='fas fa-exclamation-triangle'></i>Người đã chọn thuộc nhiều đơn vị (hoặc ngoài trang đang xem) — lọc theo 1 đơn vị rồi chọn lại.</span>");
            $r.find("[data-loat-ap]").prop("disabled", false);
        }).on("click", "[data-loat-ap]", function () {
            var cot = $r.find("[data-loat-cot]").val(), i = $r.find("[data-loat-v]")[0], v = i.type === "checkbox" ? (i.checked ? "1" : "0") : i.value, n = Object.keys(chon).length;
            var f = dm.truong.find(function (x) { return x.Cot === cot; });
            if (!confirm("Đặt «" + f.Nhan + "» = «" + (hienGT(f, v) || "trống") + "» cho " + n + " người?")) return;
            var b = $(this).prop("disabled", true);
            api("luu", { Ids: Object.keys(chon).join(","), Cot: cot, GiaTri: v }).then(function (k) {
                $r.find(".nsn-loat-kq").html("<span class='nsn-ok'><i class='fas fa-check-circle'></i>Đã đổi " + k.SoDoi + "/" + k.SoChon + " người" + (k.SoBoPhongBan ? " · bỏ phòng ban của " + k.SoBoPhongBan + " người (không thuộc đơn vị mới)" : "") + ".</span>" +
                    "<button type='button' class='nsn-nut' data-hoantac='" + k.LoId + "'><i class='fas fa-undo'></i><span>Hoàn tác lô</span></button>");
                tai(true);
            }, function (m) { $r.find(".nsn-loat-kq").html("<span class='nsn-canh'><i class='fas fa-times-circle'></i>" + E(m) + "</span>"); }).always(function () { b.prop("disabled", false); });
        }).on("click", "[data-hoantac]", function () {
            var lo = this.getAttribute("data-hoantac"), b = $(this).prop("disabled", true);
            api("phuchoi", { LoId: lo }).then(function (k) { bao("Đã hoàn tác " + k.SoPhucHoi + " thay đổi" + (k.SoBoQua ? " (bỏ qua " + k.SoBoQua + " ô đã có sửa đổi khác sau đó)" : "") + "."); b.remove(); tai(true); }, function (m) { b.prop("disabled", false); bao(m, true); });
        });

        // ---- nhật ký + phục hồi ----
        function lichSu(id) {
            var w = $("<div class='nsn-pop'></div>").appendTo("body").kendoWindow({ title: "Nhật ký sửa nhanh", modal: true, width: Math.min(820, $(window).width() - 24), maxHeight: $(window).height() - 80, actions: ["Close"], close: function () { this.destroy(); } }).data("kendoWindow");
            w.content("<div class='nsn-trong'><i class='fas fa-circle-notch fa-spin'></i></div>"); w.center().open();
            function ve() {
                api("lichsu", { Id: id }).then(function (ls) {
                    w.content(ls.length ? "<table class='nsn-ls'><thead><tr><th>Lúc</th><th>Trường</th><th>Cũ</th><th>Mới</th><th>Người sửa</th><th></th></tr></thead><tbody>" + ls.map(function (l) {
                        var f = { Kieu: l.Kieu, Nguon: l.Nguon };
                        return "<tr" + (l.DaPhucHoi ? " class='nsn-ph'" : "") + "><td>" + kendo.toString(kendo.parseDate(l.NgaySua), "dd/MM/yy HH:mm") + "</td><td>" + E(l.Nhan || l.Cot) + (l.SoTrongLo > 1 ? " <small>(lô " + l.SoTrongLo + ")</small>" : "") + (l.GhiChu ? "<br><small>" + E(l.GhiChu) + "</small>" : "") + "</td>" +
                            "<td>" + E(hienGT(f, l.GiaTriCu)) + "</td><td>" + E(hienGT(f, l.GiaTriMoi)) + "</td><td>" + E(l.NguoiSua) + "</td><td>" +
                            (l.DaPhucHoi ? "<small>đã phục hồi</small>" : o.sua ? "<button type='button' class='nsn-nut-nho' data-ph='" + l.Id + "'>Phục hồi</button>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table>" : "<div class='nsn-trong'>Chưa có lần sửa nhanh nào.</div>");
                    w.element.find("[data-ph]").on("click", function () {
                        var b = $(this).prop("disabled", true);
                        api("phuchoi", { LsId: +this.getAttribute("data-ph") }).then(function (k) { bao(k.SoPhucHoi ? "Đã phục hồi." : "Không phục hồi: ô này đã có thay đổi khác sau lần sửa đó.", !k.SoPhucHoi); ve(); if (mo === id) moNguoi(id); }, function (m) { b.prop("disabled", false); bao(m, true); });
                    });
                }, function (m) { w.content("<div class='nsn-trong'>" + E(m) + "</div>"); });
            }
            ve();
        }

        // ---- cơ cấu đơn vị → phòng ban ----
        function coCau() {
            var cc = $r.data("coCau") || [], dv = {}, thu = [];
            cc.forEach(function (x) { if (!dv[x.DonViId]) { dv[x.DonViId] = { ten: x.DonVi, mst: x.MaSoThue, thieu: x.DonViThieuPB, p: [] }; thu.push(x.DonViId); } if (x.PhongBanId) dv[x.DonViId].p.push(x); });
            var w = $("<div class='nsn-pop'></div>").appendTo("body").kendoWindow({ title: "Cơ cấu đơn vị · phòng ban", modal: true, width: Math.min(860, $(window).width() - 24), maxHeight: $(window).height() - 80, actions: ["Close"], close: function () { this.destroy(); } }).data("kendoWindow");
            w.content("<div class='nsn-cc'>" + thu.map(function (k) {
                var d = dv[k], tongNS = d.p.reduce(function (s, x) { return s + x.TongNS; }, 0);
                return "<section><h4><i class='fas fa-building'></i>" + E(d.ten) + (d.mst ? " <small>MST " + E(d.mst) + "</small>" : "") + " <span>" + d.p.length + " phòng · " + tongNS + " người" + (d.thieu ? " · <a href='javascript:void(0)' data-cc-thieu='" + k + "'>" + d.thieu + " người chưa có phòng ban</a>" : "") + "</span></h4>" +
                    (d.p.length ? "<table class='nsn-ls'><thead><tr><th>Mã</th><th>Phòng ban</th><th>Đang làm</th><th>Tổng</th><th>Định biên</th><th></th></tr></thead><tbody>" + d.p.map(function (x) {
                        var vuot = x.SoLuongDinhBien && x.DangLam > x.SoLuongDinhBien;
                        return "<tr><td class='sb-ma'>" + E(x.Ma || "") + "</td><td>" + E(x.PhongBan) + (x.PhongHoatDong ? "" : " <small>(ngừng)</small>") + "</td><td>" + x.DangLam + "</td><td>" + x.TongNS + "</td><td" + (vuot ? " class='nsn-vuot' title='Vượt định biên'" : "") + ">" + (x.SoLuongDinhBien || "—") + "</td>" +
                            "<td><a href='javascript:void(0)' data-cc-pb='" + x.PhongBanId + "' data-cc-dv='" + k + "'>Xem người</a></td></tr>";
                    }).join("") + "</tbody></table>" : "<p class='nsn-ghi'>Chưa có phòng ban.</p>") + "</section>";
            }).join("") + "<p class='nsn-ghi'>Thêm / sửa đơn vị, phòng ban: Danh mục Đơn vị, Phòng ban hoặc Khai báo tổ chức. Phòng ban luôn gắn 1 đơn vị; mã phòng ban không trùng trong cùng đơn vị.</p></div>");
            w.center().open();
            w.element.on("click", "[data-cc-pb], [data-cc-thieu]", function () {
                var dvId = this.getAttribute("data-cc-dv") || this.getAttribute("data-cc-thieu"), pb = this.getAttribute("data-cc-pb");
                $r.find("[data-l=DonViId]").val(dvId).trigger("change");
                if (pb) { loc.PhongBanId = pb; $r.find("[data-l=PhongBanId]").val(pb); loc.Loi = null; } else { loc.Loi = "THIEU_PB"; }
                loc.TrangThai = null; $r.find("[data-l=TrangThai]").val(""); tai(true); w.close();
            });
        }

        $(document).on("keydown.nsnKhoi", function (e) { if (!e.altKey || !$r.is(":visible")) return; var k = { "0": "TATCA", "1": "CHINHTHUC", "2": "CTV", "3": "THOIVU", "4": "CHUAXAC" }[e.key]; if (k) { e.preventDefault(); doiKhoi(k); } });
        function css() {
            if (document.getElementById("sbNsnCss")) return;
            var s = document.createElement("style"); s.id = "sbNsnCss";
            s.textContent =
                ".nsn{display:flex;flex-direction:column;gap:10px;padding:12px 13px 26px}" +
                ".nsn-khoi{display:flex;gap:8px;flex-wrap:nowrap;overflow-x:auto}.nsn-khoi{padding:2px}.nsn-khoi button{flex:1 1 0;min-width:170px;height:48px;border:1px solid var(--border-color,#e2e7ee);border-radius:12px;background:var(--color-white,#fff);display:flex;align-items:center;gap:8px;padding:0 14px;outline:none;transition:background .15s,border-color .15s;font-size:14px;font-weight:600;color:var(--text-color,#4c5768);cursor:pointer}" +
                ".nsn-khoi button i{font-size:18px;color:var(--font-color,#8a94a3)}.nsn-khoi button span{flex:1 1 auto;min-width:0;text-align:left;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.nsn-khoi button b,.nsn-khoi button small{flex:none}.nsn-khoi button b{font-size:18px;color:var(--text-title-color,#35445c)}.nsn-khoi button small{font-weight:400;color:var(--font-color,#8a94a3)}" +
                ".nsn-khoi button:hover{border-color:color-mix(in srgb,var(--primary-color,#3166b3) 40%,transparent)}.nsn-khoi button:focus,.nsn-khoi button:focus-visible{outline:none;box-shadow:none}.nsn-khoi button:focus-visible{box-shadow:0 0 0 2px color-mix(in srgb,var(--primary-color,#3166b3) 25%,transparent)}.nsn-khoi button[aria-selected=true]{border-color:var(--primary-color,#3166b3);background:color-mix(in srgb,var(--primary-color,#3166b3) 7%,var(--color-white,#fff));color:var(--primary-color,#3166b3)}.nsn-khoi button[aria-selected=true] i,.nsn-khoi button[aria-selected=true] b{color:var(--primary-color,#3166b3)}" +
                ".nsn[data-khoi=THOIVU] .nsn-chi-tl{display:none}.nsn:not([data-khoi=THOIVU]) .nsn-chi-tv{display:none}.nsn-tv{grid-template-columns:1fr!important}.nsn-cb legend{display:flex;align-items:center;gap:10px}.nsn-cb-than{display:flex;flex-direction:column;gap:6px}.nsn-cb-dong{display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-size:13px;color:var(--text-color,#4c5768);padding:6px 0;border-bottom:1px solid var(--border-color-grid,#f1f4f8)}.nsn-cb-dong>span{flex:1 1 260px;min-width:0}.nsn-cb-dong>i{width:16px;text-align:center}.nsn-cb-bad>i{color:var(--color-danger,#d9534f)}.nsn-cb-warn>i{color:var(--color-warning,#d48806)}.nsn-cb-info>i{color:var(--primary-color,#3166b3)}.nsn-cb-anh small{display:block;font-size:12px;color:var(--font-color,#8a94a3);margin-bottom:4px}.nsn-cb-anh div{display:flex;gap:8px;flex-wrap:wrap}.nsn-cb-anh img{height:110px;border:1px solid var(--border-color,#e2e7ee);border-radius:6px;object-fit:cover}.nsn-cb-hang{display:flex;gap:8px;align-items:center;flex-wrap:wrap;padding-top:4px}.nsn-cb-hang small{color:var(--font-color,#8a94a3)}.nsn-da-them{display:flex;gap:8px;margin-top:8px}.nsn-da-them select{flex:1;min-width:0;height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13px}.nsn-loat-nut{display:flex;gap:8px;flex-wrap:wrap}.nsn-tv-than{display:flex;flex-direction:column;gap:10px;overflow:auto}" +
                ".nsn-loc{display:flex;gap:8px;flex-wrap:nowrap;overflow-x:auto;scrollbar-width:thin}.nsn-loc>*{flex:0 0 auto}.nsn-loc select{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13px;background:var(--color-white,#fff);color:var(--text-color,#4c5768);max-width:220px}" +
                ".nsn-tim{position:relative;margin:0;display:flex;align-items:center}.nsn-tim i{position:absolute;left:12px;color:var(--font-color,#8a94a3);font-size:13px}.nsn-tim input{height:41px;width:100%;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px 0 34px;font-size:13px}" +
                ".nsn-loc .nsn-tim{flex:1 0 260px}" +
                ".nsn-loi{display:flex;gap:6px;flex-wrap:nowrap;overflow-x:auto;align-items:center;scrollbar-width:thin}.nsn-loi-nhan{flex:none;font-size:13px;font-weight:600;color:var(--text-title-color,#35445c);display:inline-flex;gap:6px;align-items:center;margin-right:4px}.nsn-loi-nhan i{color:var(--primary-color,#3166b3)}" +
                ".nsn-chip{flex:none;height:34px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:17px;padding:0 12px;font-size:13px;color:var(--text-color,#4c5768);display:inline-flex;gap:6px;align-items:center;cursor:pointer}" +
                ".nsn-chip i{color:var(--primary-color,#3166b3)}.nsn-chip.nsn-bad i,.nsn-chip.nsn-bad b{color:var(--color-danger,#d9534f)}.nsn-chip.nsn-warn i,.nsn-chip.nsn-warn b{color:var(--color-warning,#d48806)}.nsn-chip.nsn-0{opacity:.55}" +
                ".nsn-chip.on{border-color:var(--primary-color,#3166b3);box-shadow:inset 0 0 0 1px var(--primary-color,#3166b3)}" +
                ".nsn-than{display:grid;grid-template-columns:minmax(300px,400px) minmax(0,1fr);gap:12px;min-height:calc(100vh - 290px)}" +
                "@media (max-width:991.98px){.nsn-than{grid-template-columns:1fr}.nsn-ds-than{max-height:46vh}}" +
                /* 06/12 nhóm C: điện thoại — hàng nút danh sách chia đều một hàng, vùng bấm 40px */ "@media (max-width:767.98px){section.nsn-ds>.nsn-ds-dau{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}section.nsn-ds>.nsn-ds-dau>.nsn-ck,section.nsn-ds>.nsn-ds-dau>.nsn-dem{grid-row:1}section.nsn-ds>.nsn-ds-dau>.nsn-ck{grid-column:1;justify-self:start}section.nsn-ds>.nsn-ds-dau>.nsn-dem{grid-column:1/-1;padding-left:32px}section.nsn-ds>.nsn-ds-dau>.nsn-nut-nho{height:40px;min-width:0;padding:0 6px;overflow:hidden;text-overflow:ellipsis}}" +
                ".nsn-ds,.nsn-hs{background:var(--color-white,#fff);border:1px solid var(--border-color-grid,#ecf0f5);border-radius:12px;display:flex;flex-direction:column;min-width:0;overflow:hidden}" +
                ".nsn-ds-dau{display:flex;align-items:center;gap:8px;padding:8px 10px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);font-size:13px}.nsn-dem{flex:1;color:var(--text-title-color,#35445c)}" +
                ".nsn-ds-dau{flex-wrap:wrap;row-gap:6px}.nsn-dem{white-space:nowrap}.nsn-nut-nho{white-space:nowrap;flex:0 0 auto}" +   /* 04/12: điện thoại — chữ không rớt khỏi nút */
                ".nsn-nut-nho{height:30px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:8px;padding:0 10px;font-size:12px;color:var(--primary-color,#3166b3);cursor:pointer}" +
                ".nsn-ds-than{flex:1;overflow:auto;max-height:calc(100vh - 330px);outline:0}" +
                /* 03/12/2026: khi fit (màn ≥ 768px) đặt chiều cao .nsn-than → 2 khung cao đúng phần còn lại, danh sách / hồ sơ cuộn bên trong */
                "html[data-fit-content] .nsn-than[data-fit-fill]{min-height:0;grid-template-rows:minmax(0,1fr)}html[data-fit-content] .nsn-than[data-fit-fill] .nsn-ds-than{max-height:none;min-height:0}html[data-fit-content] .nsn-than[data-fit-fill] .nsn-hs{overflow:auto;min-height:0}" +
                ".nsn-nhom{display:flex;align-items:center;gap:8px;padding:8px 10px;cursor:pointer;background:color-mix(in srgb,var(--primary-color,#3166b3) 9%,var(--color-white,#fff));border-bottom:1px solid color-mix(in srgb,var(--primary-color,#3166b3) 22%,transparent);border-left:4px solid var(--primary-color,#3166b3);position:sticky;top:0;z-index:1}" +
                ".nsn-nhom i{color:var(--primary-color,#3166b3);transition:transform .15s;width:14px}.nsn-nhom[aria-expanded=false] i{transform:rotate(-90deg)}.nsn-nhom b{color:var(--primary-color,#3166b3);flex:1 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.nsn-nhom span{font-size:12px;color:var(--text-title-color,#35445c);white-space:nowrap}" +
                ".nsn-nhom:focus-visible{outline:2px solid var(--primary-color,#3166b3);outline-offset:-2px}.nsn-an{display:none!important}" +
                ".nsn-dong{display:flex;align-items:center;gap:8px;padding:7px 10px;border-bottom:1px solid var(--border-color-grid,#f1f4f8);cursor:pointer;min-height:52px}" +
                ".nsn-dong:hover{background:var(--bg-color,#f7f9fd)}.nsn-dong.on{background:var(--primary-color-soft,color-mix(in srgb,var(--primary-color,#3166b3) 9%,#fff));box-shadow:inset 3px 0 0 var(--primary-color,#3166b3)}" +
                ".nsn-ck{margin:0;display:inline-flex;align-items:center;justify-content:center;min-width:24px}.nsn-dong-nd{flex:1;min-width:0}.nsn-dong-ten{display:flex;gap:6px;align-items:baseline;min-width:0}" +
                ".nsn-dong-ten b{font-size:13px;color:var(--text-title-color,#35445c);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.nsn-dong small{display:block;font-size:11.5px;color:var(--font-color,#8a94a3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
                ".nsn-nghi{font-style:normal;font-size:11px;color:var(--color-danger,#d9534f)}" +
                ".nsn-dodu{flex:none;width:42px;height:5px;border-radius:3px;background:var(--border-color-grid,#ecf0f5);overflow:hidden}.nsn-dodu i{display:block;height:100%}.nsn-dodu .du{background:var(--color-success,#28a745)}.nsn-dodu .vua{background:var(--color-warning,#f0ad4e)}.nsn-dodu .thap{background:var(--color-danger,#d9534f)}" +
                ".nsn-them{padding:10px;text-align:center;font-size:12px;color:var(--font-color,#8a94a3)}" +
                ".nsn-trong{padding:28px 16px;text-align:center;color:var(--font-color,#8a94a3);font-size:13px;line-height:1.7}.nsn-trong>i{font-size:22px;color:var(--primary-color,#3166b3)}" +
                ".nsn-hs-dau{display:flex;align-items:center;gap:10px;padding:10px 13px;border-bottom:1px solid var(--border-color-grid,#ecf0f5);flex-wrap:wrap}.nsn-av{font-size:30px;color:var(--primary-color,#3166b3)}" +
                /* 08/12: tên 1 hàng; nhóm nút xuống hàng riêng, CHIA ĐỀU lấp đầy (chuẩn hàng nút) cho cân đối, hết cảnh nút lẻ dồn phải */
                ".nsn-hs-ten{flex:1 1 200px;min-width:0}.nsn-hs-nut{display:flex;flex-wrap:wrap;gap:8px;flex:1 1 100%;margin-top:4px}.nsn-hs-nut .nsn-nut{flex:1 1 auto;justify-content:center;min-width:max-content}.nsn-hs-ten b{display:block;font-size:14.5px;color:var(--text-title-color,#35445c)}.nsn-hs-ten small{display:block;font-size:12px;color:var(--font-color,#8a94a3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
                ".nsn-nut{height:41px;border:1px solid var(--border-color,#e2e7ee);background:var(--color-white,#fff);border-radius:10px;padding:0 12px;font-size:13px;color:var(--text-color,#4c5768);display:inline-flex;gap:6px;align-items:center;cursor:pointer;flex:none}.nsn-nut i{color:var(--primary-color,#3166b3)}" +
                ".nsn-nut.chinh{background:var(--primary-color,#3166b3);border-color:var(--primary-color,#3166b3);color:var(--button-primary-text,#fff)}.nsn-nut.chinh i{color:var(--button-primary-text,#fff)}@media (max-width:575.98px){.nsn-nut span{display:none}}" +
                ".nsn-hs-cong{display:flex;gap:10px;align-items:center;padding:8px 13px;flex-wrap:nowrap;overflow-x:auto}.nsn-hs-cong .nsn-tim{flex:1 0 220px}.nsn-bat{margin:0;display:inline-flex;gap:6px;align-items:center;font-size:13px;white-space:nowrap;color:var(--text-color,#4c5768)}" +
                ".nsn-canh{font-size:13px;color:var(--color-warning,#d48806);display:inline-flex;gap:6px;align-items:center;white-space:nowrap}.nsn-ok{font-size:13px;color:var(--color-success,#28a745);display:inline-flex;gap:6px;align-items:center}" +
                ".nsn-nhomnav{display:flex;gap:4px;padding:0 13px 6px;overflow-x:auto;flex-wrap:nowrap;border-bottom:1px solid var(--border-color-grid,#ecf0f5)}.nsn-nhomnav a{flex:none;font-size:13px;padding:6px 10px;border-radius:8px;color:var(--primary-color,#3166b3);white-space:nowrap}.nsn-nhomnav a:hover{background:var(--bg-color,#f7f9fd);text-decoration:none}.nsn-nhomnav small{color:var(--font-color,#8a94a3)}" +
                /* 08/12: vùng sửa trường tối thiểu 413px HOẶC lấp đầy màn hình (chuẩn dự án) — cao theo màn, nội dung nhiều thì cuộn trong */
                ".nsn-truong{flex:1;overflow:auto;padding:4px 13px 13px;min-height:max(413px,calc(100vh - 320px));max-height:calc(100vh - 120px)}" +
                ".nsn-truong fieldset{margin:10px 0 0;padding:0;border:0}.nsn-truong legend{font-size:14.5px;font-weight:700;color:var(--text-title-color,#35445c);margin:0 0 6px;width:auto;padding:0}" +
                /* 08/12: auto-fit (không phải auto-fill) để ô nở lấp đầy khi nhóm chỉ còn 1 ô — tránh lề phải trống */
                /* 08/12: lưới chỉ bọc các ô (legend ra NGOÀI lưới) để auto-fit thu được cột trống — nhóm 1 ô sẽ lấp đầy, không còn lề phải trống */
                ".nsn-truong .nsn-o-luoi{display:grid;grid-template-columns:repeat(auto-fit,minmax(230px,1fr));gap:8px 14px}" +
                ".nsn-o-luoi .nsn-o[data-dai]{grid-column:1/-1}" +
                ".nsn-o{display:flex;flex-direction:column;gap:3px;min-width:0;position:relative}.nsn-o label{margin:0;font-size:12px;color:var(--font-color,#6b7686);font-weight:500;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}" +
                ".nsn-o input[type=text],.nsn-o input[type=date],.nsn-o select,.nsn-o textarea{height:38px;border:1px solid var(--border-color,#e2e7ee);border-radius:8px;padding:0 9px;font-size:13px;color:var(--text-color,#4c5768);background:var(--color-white,#fff);width:100%;min-width:0}" +
                ".nsn-o textarea{height:auto;min-height:38px;padding:8px 9px;resize:vertical}.nsn-o :focus{outline:0;border-color:var(--primary-color,#3166b3);box-shadow:0 0 0 2px color-mix(in srgb,var(--primary-color,#3166b3) 18%,transparent)}" +
                ".nsn-o.nsn-thieu input,.nsn-o.nsn-thieu select{border-color:color-mix(in srgb,var(--color-warning,#f0ad4e) 70%,#fff)}" +
                ".nsn-xem{min-height:38px;display:flex;align-items:center;font-size:13px;color:var(--text-color,#4c5768);padding:0 2px}.nsn-mo{color:var(--font-color,#b0b7c3)}" +
                ".nsn-bb{color:var(--color-danger,#d9534f);font-style:normal}.nsn-khoa,.nsn-dasua{font-size:10.5px;color:var(--font-color,#9aa3af)}.nsn-dasua{color:var(--primary-color,#3166b3)}" +
                ".nsn-tt{position:absolute;right:8px;top:24px;font-size:12px;pointer-events:none}.nsn-tt.ok{color:var(--color-success,#28a745)}.nsn-tt.loi{position:static;color:var(--color-danger,#d9534f);font-size:11.5px}.nsn-tt.dang{color:var(--primary-color,#3166b3)}" +
                ".nsn-loat{padding:13px;display:flex;flex-direction:column;gap:12px;max-width:640px}.nsn-loat label{margin:0;display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--font-color,#6b7686)}" +
                ".nsn-loat select,.nsn-loat input[type=text],.nsn-loat input[type=date]{height:41px;border:1px solid var(--border-color,#e2e7ee);border-radius:10px;padding:0 10px;font-size:13px;width:100%}.nsn-loat-kq{display:flex;gap:10px;align-items:center;flex-wrap:wrap}" +
                ".nsn-ghi{font-size:12px;color:var(--font-color,#8a94a3);margin:0;line-height:1.5}" +
                ".nsn-ls{width:100%;border-collapse:collapse;font-size:13px}.nsn-ls th{font-weight:600;color:var(--font-color,#6b7686);text-align:left;padding:6px 8px;border-bottom:1px solid var(--border-color,#e2e7ee);white-space:nowrap}.nsn-ls td{padding:6px 8px;border-bottom:1px solid var(--border-color-grid,#f1f4f8);vertical-align:top}" +
                ".nsn-ls tr.nsn-ph td{color:var(--font-color,#9aa3af);text-decoration:line-through}.nsn-ls tr.nsn-ph td:last-child{text-decoration:none}.nsn-vuot{color:var(--color-danger,#d9534f);font-weight:600}" +
                ".nsn-cc section{margin-bottom:16px}.nsn-cc h4{font-size:14.5px;font-weight:700;color:var(--text-title-color,#35445c);display:flex;gap:8px;align-items:baseline;flex-wrap:wrap;margin:0 0 6px}.nsn-cc h4 i{color:var(--primary-color,#3166b3)}.nsn-cc h4 span,.nsn-cc h4 small{font-size:12px;font-weight:400;color:var(--font-color,#8a94a3)}";
            document.head.appendChild(s);
        }
    }
    window.SBNsNhanh = { mount: mount };
})(jQuery);
