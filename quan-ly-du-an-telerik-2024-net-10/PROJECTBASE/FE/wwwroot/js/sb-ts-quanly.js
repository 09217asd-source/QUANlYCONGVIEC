/* 06/12/2026 — BẢNG QUẢN LÝ TÀI SẢN 360° (SP dbo.sp_TS_QUANLY qua /ThongTinTaiSan/QuanLyApi/{lệnh}).
   SBTSQL.mo(el, { toi: false })  — tab «Quản lý» màn Thông tin tài sản (toàn công ty, quyền Xem màn).
   SBTSQL.mo(el, { toi: true })   — «Tài sản của tôi» (người giữ / người được giao quản lý, vd trưởng phòng → bàn giao cho nhân viên).
   Một chỗ trả lời: ai quản lý · ai đang dùng · còn bao nhiêu · mua ở đâu, khi nào · bảo hành · bảo trì · đang ở đâu · dự án nào.
   Kiểm soát: bàn giao phải được người nhận bấm «Đã nhận»; xác nhận định kỳ; nghỉ việc → cần thu hồi; hỏng / mất phải ghi lý do. */
(function (w, $) {
    "use strict";
    var E = function (s) { return s == null ? "" : String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
    function bao(m, loi) { if (w.toastr) toastr[loi ? "error" : "success"](m); else if (loi && typeof showErrorNotify === "function") showErrorNotify(m); else if (!loi && typeof showSuccessNotify === "function") showSuccessNotify(m); else alert(m); }
    function ngay(v) { if (!v) return ""; var d = new Date(String(v).length <= 10 ? v + "T00:00:00" : v); return isNaN(d) ? "" : ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear(); }
    function tien(v) { v = Number(v || 0); return v ? v.toLocaleString("vi-VN") + " đ" : ""; }
    function so(v) { return Number(v || 0).toLocaleString("vi-VN"); }
    function maps(x) { return x && x.Lat != null && x.Lon != null ? "https://www.google.com/maps?q=" + x.Lat + "," + x.Lon : x && x.DiaChi ? "https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(x.DiaChi) : ""; }
    var NGUON = { RIENG: "Vị trí riêng", DUAN: "Theo dự án", CONGTY: "Tại công ty" };
    var KQ = { TOT: ["Còn tốt", "ok"], HONG: ["Hỏng", "warn"], MAT: ["Mất", "bad"], KHONGGIU: ["Không còn giữ", "bad"] };
    var NGUONXN = { DINHKY: "Người giữ xác nhận", KIEMKE: "Kiểm kê", NHAN: "Nhận tài sản", THUHOI: "Thu hồi" };
    var TTSD = ["Chờ nhận", "Đang dùng", "Đã chuyển", "Từ chối", "Thu hồi", "Huỷ"];

    function SBTSQL(el, o) {
        this.el = el; this.toi = !!o.toi; this.st = { Loc: this.toi ? "TONG" : "TONG", NhomKieu: "", NhomId: "", Tim: "", Trang: 1, SoDong: 50 };
        this.xem = "DS"; this.chon = {}; this.tong = null; this.ds = [];
        this.ve(); this.taiTong(); this.taiDs();
    }
    SBTSQL.prototype.api = function (lenh, d, lan) {
        var s = this;
        // 06/12: màn «của tôi» — danh sách cùng phạm vi với ô số (SP đếm «cuatoi» theo CUATOI, còn «ds» không gửi Pham
        // thì người quản lý / ceo mặc định TATCA → ô ghi 0 mà danh sách hiện mọi tài sản công ty)
        if (this.toi && lenh === "ds" && (!d || d.Pham == null)) d = $.extend({}, d, { Pham: "CUATOI" });
        return fetch("/ThongTinTaiSan/QuanLyApi/" + lenh + "?toi=" + (this.toi ? 1 : 0), {
            method: "POST", credentials: "same-origin", headers: { "Content-Type": "application/json", "X-Requested-With": "XMLHttpRequest" }, body: JSON.stringify(d || {})
        }).then(function (r) { return r.json(); }).then(function (r) {
            // lỗi kết nối thoáng qua (kết nối giữ sống bị đóng) → thử lại một lần
            if ((!r || !r.IsSuccess) && !lan && /kết nối|sending the request/i.test((r && r.Message) || "")) return s.api(lenh, d, 1);
            if (!r || !r.IsSuccess) throw new Error((r && r.Message) || "Lỗi máy chủ."); return r.Data;
        });
    };
    SBTSQL.prototype.ve = function () {
        var toi = this.toi;
        this.el.classList.add("tsq");
        this.el.classList.toggle("tsq--toi", !!toi); // khối «Tài sản của tôi» nằm trên nội dung khác: danh sách co theo số tài sản
        this.el.innerHTML =
            "<div class='tsq-kpi' data-k></div>" +
            "<div class='tsq-thanh'>" +
              "<label class='tsq-tim'><i class='fas fa-search' aria-hidden='true'></i><input type='search' class='form-control' data-tim placeholder='Tìm mã, tên, người giữ, dự án, nơi mua…' autocomplete='off'></label>" +
              "<div class='tsq-gat' role='group' aria-label='Xem theo' data-gat>" +
                [["DS", "Danh sách", "list"], ["NGUOI", "Người giữ", "user-tie"], ["DUAN", "Dự án", "project-diagram"], ["VITRI", "Vị trí", "map-marker-alt"], ["LOAI", "Loại", "tags"]].concat(toi ? [] : [["PHONGBAN", "Phòng ban", "sitemap"], ["NHUCAU", "Nhu cầu dự án", "clipboard-list"]])
                .map(function (x, i) { return "<button type='button' data-xem='" + x[0] + "' aria-pressed='" + (i === 0) + "'><i class='fas fa-" + x[2] + "' aria-hidden='true'></i>" + x[1] + "</button>"; }).join("") +
              "</div>" +
              "<div class='tsq-thanh__phai'>" + (toi ? "<button type='button' class='btn btn-light' data-quet title='Quét tem QR trên tài sản để mở hồ sơ, xác nhận đang giữ'><i class='fas fa-qrcode' aria-hidden='true'></i><span>Quét tem</span></button>" : "") + "<button type='button' class='btn btn-light' data-xuat title='Xuất toàn bộ theo bộ lọc đang chọn ra Excel'><i class='fas fa-file-excel' aria-hidden='true'></i><span>Xuất Excel</span></button>" + (toi ? "" : "<button type='button' class='btn btn-light' data-nhapbh hidden title='Điền nơi mua, hoá đơn, ngày mua, bảo hành cho nhiều tài sản bằng Excel'><i class='fas fa-file-import' aria-hidden='true'></i><span>Nhập mua / BH</span></button>") + (toi ? "" : "<button type='button' class='btn btn-light' data-cauhinh title='Chu kỳ xác nhận, người nhận nhắc'><i class='fas fa-sliders-h' aria-hidden='true'></i><span>Cấu hình</span></button>") +
                "<button type='button' class='btn btn-light' data-tailai title='Tải lại'><i class='fas fa-sync-alt' aria-hidden='true'></i></button></div>" +
            "</div>" +
            "<div class='tsq-nhom' data-nhom hidden></div>" +
            "<div class='tsq-hang' data-hang hidden></div>" +
            "<div class='tsq-ds' data-ds" + (toi ? "" : " data-fit-fill") + "><div class='tsq-rong'>Đang tải…</div></div>" +   // tab Quản lý: danh sách lấp đầy màn, cách chân trang 26px (layout-2.js), cuộn bên trong
            "<div class='tsq-trang' data-trang></div>";
        var s = this, $e = $(this.el), hen;
        $e.on("input", "[data-tim]", function () { clearTimeout(hen); var v = this.value; hen = setTimeout(function () { s.st.Tim = v.trim(); s.st.Trang = 1; s.taiDs(); }, 300); });
        $e.on("click", "[data-xem]", function () { s.xem = this.getAttribute("data-xem"); $e.find("[data-xem]").attr("aria-pressed", false); this.setAttribute("aria-pressed", true); s.st.NhomKieu = s.xem === "DS" || s.xem === "NHUCAU" ? "" : s.xem; s.st.NhomId = ""; s.st.Trang = 1; s.veNhom(); s.taiDs(); });
        $e.on("click", "[data-nhomid]", function () { var v = this.getAttribute("data-nhomid"); s.st.NhomId = s.st.NhomId === v ? "" : v; s.st.Trang = 1; s.veNhom(); s.taiDs(); });
        $e.on("click", "[data-nc]", function () { s.ncLenh(this.getAttribute("data-nc"), this.getAttribute("data-dong"), this.getAttribute("data-dn")); });
        $e.on("click", "[data-loc]", function () { if (s.xem === "NHUCAU") { s.xem = "DS"; $e.find("[data-xem]").each(function () { this.setAttribute("aria-pressed", this.getAttribute("data-xem") === "DS"); }); } var v = this.getAttribute("data-loc"); s.st.Loc = s.st.Loc === v ? "TONG" : v; s.st.Trang = 1; s.veKpi(); s.taiDs(); });
        $e.on("click", "[data-tailai]", function () { s.taiTong(); s.taiDs(); });
        $e.on("click", "[data-cauhinh]", function () { s.moCauHinh(); });
        $e.on("click", "[data-trangso]", function () { s.st.Trang = +this.getAttribute("data-trangso"); s.taiDs(); s.el.scrollIntoView({ block: "start", behavior: "smooth" }); });
        $e.on("change", "[data-chon]", function () { var id = this.getAttribute("data-chon"); if (this.checked) s.chon[id] = s.ds.find(function (x) { return x.Id === id; }); else delete s.chon[id]; s.veHang(); });
        $e.on("change", "[data-chontat]", function () { var c = this.checked; s.ds.forEach(function (x) { if (c) s.chon[x.Id] = x; else delete s.chon[x.Id]; }); $e.find("[data-chon]").prop("checked", c); s.veHang(); });
        $e.on("click", "[data-hang-lenh]", function () { s.lenh(this.getAttribute("data-hang-lenh"), Object.keys(s.chon).map(function (k) { return s.chon[k]; })); });
        $e.on("click", "[data-xuat]", function () { var b = this; b.disabled = true; s.xuat().then(function () { b.disabled = false; }, function (er) { b.disabled = false; bao(er.message, true); }); });
        $e.on("click", "[data-xnnhanh]", function () { var b = this; b.disabled = true; s.xnNhanh().then(function () { b.disabled = false; }, function (er) { b.disabled = false; bao(er.message, true); }); });
        $e.on("click", "[data-vtda]", function () { s.moVtDa(); });
        $e.on("click", "[data-nhapbh]", function () { s.nhapBh(); });
        $e.on("click", "[data-quet]", function () { s.quet(); });
        $e.on("click", "[data-tiendo]", function () { s.moTienDo(); });
        $e.on("click", "[data-bochon]", function () { s.chon = {}; $e.find("[data-chon],[data-chontat]").prop("checked", false); s.veHang(); });
        $e.on("click", "[data-mo]", function (ev) { if ($(ev.target).closest("a,button,input,label").length && !$(ev.target).closest("[data-mo-nut]").length) return; s.moHoSo(this.getAttribute("data-mo")); });
        $e.on("click", "[data-dong-lenh]", function (ev) { ev.stopPropagation(); var id = this.getAttribute("data-id"), x = s.ds.find(function (r) { return r.Id === id; }); s.lenh(this.getAttribute("data-dong-lenh"), [x]); });
    };
    SBTSQL.prototype.taiTong = function () {
        var s = this;
        return this.api(this.toi ? "cuatoi" : "tong", {}).then(function (d) { s.tong = d; s.veKpi(); s.veNhom(); if (!s.toi) s.taiVtDa(); $(s.el).find("[data-nhapbh]").prop("hidden", !s.laQL()); }).catch(function (e) { $(s.el).find("[data-k]").html("<div class='tsq-rong tsq-rong--loi' role='alert'><i class='fas fa-exclamation-circle' aria-hidden='true'></i><span>" + E(e.message) + "</span><button type='button' class='btn btn-light border' data-tailai><i class='fas fa-sync-alt mr-2' aria-hidden='true'></i>Thử lại</button></div>"); });   // 06/12: lỗi trải cả hàng (trước bị ép vào một ô số)
    };
    SBTSQL.prototype.veKpi = function () {
        var d = this.tong; if (!d) return;
        var k = d.Kpi || {}, c = d.CuaToi || {}, L = this.st.Loc, n = function (v) { return Number(v || 0); };
        var o = function (loc, ten, v, phu, kieu, icon) {
            return "<button type='button' class='tsq-o" + (kieu ? " is-" + kieu : "") + (n(v) ? "" : " is-0") + "' data-loc='" + loc + "' aria-pressed='" + (L === loc) + "'><i class='fas fa-" + icon + "' aria-hidden='true'></i><span>" + ten + "</span><strong>" + so(v) + "</strong>" + (phu ? "<small>" + phu + "</small>" : "") + "</button>";
        };
        var h = this.toi
            ? o("TONG", "Trong phạm vi của tôi", k.Tong, "", "", "boxes") + o("CUATOI", "Tôi đang giữ", c.DangGiu, "", "", "hand-holding") +
              o("CANXACNHAN", "Cần tôi xác nhận", c.CanXacNhan, "chu kỳ " + d.ChuKy + " ngày", n(c.CanXacNhan) ? "warn" : "", "clipboard-check") +
              o("TOINHAN", "Chờ tôi nhận", c.ChoNhan, "", n(c.ChoNhan) ? "warn" : "", "inbox") +
              o("DUOCGIAOQL", "Tôi được giao quản lý", c.DuocGiaoQL, "", "", "user-shield") + o("DAGIAONV", "Đã giao nhân viên dùng", c.DaGiaoNV, "", "", "people-arrows") +
              o("THUHOI", "Cần thu hồi (đã nghỉ)", k.ThuHoi, "", n(k.ThuHoi) ? "bad" : "", "undo-alt")
            : o("TONG", "Tổng tài sản", k.Tong, so(k.SoLuong) + " đơn vị", "", "boxes") + o("DANGDUNG", "Có người giữ", k.DangDung, "", "", "user-check") +
              o("THUHOI", "Cần thu hồi", k.ThuHoi, "người giữ đã nghỉ", n(k.ThuHoi) ? "bad" : "", "undo-alt") +
              o("QUAHAN", "Quá hạn xác nhận", k.QuaHan, "> " + (d.ChuKy + d.HanNgay) + " ngày", n(k.QuaHan) ? "bad" : "", "clipboard-check") +
              o("MAT", "Mất / không còn giữ", k.Mat, "", n(k.Mat) ? "bad" : "", "exclamation-triangle") +
              o("CHONHAN", "Chờ người nhận xác nhận", k.ChoNhan, "", n(k.ChoNhan) ? "warn" : "", "inbox") +
              o("CHUAGIAO", "Chưa giao ai", k.ChuaGiao, "", n(k.ChuaGiao) ? "warn" : "", "user-slash") +
              o("HONG", "Hỏng / cần sửa", k.Hong, "", n(k.Hong) ? "warn" : "", "tools") +
              o("BAOHANH", "Sắp hết bảo hành", k.BaoHanh, "≤ 30 ngày · còn BH " + so(k.ConBaoHanh), n(k.BaoHanh) ? "warn" : "", "shield-alt") +
              o("BAOTRI", "Đến hạn bảo trì", k.BaoTri, "≤ 7 ngày", n(k.BaoTri) ? "warn" : "", "wrench") +
              o("TAIDUAN", "Đang ở dự án", k.TaiDuAn, "", "", "project-diagram") +
              o("CHUAVITRI", "Chưa có vị trí", k.ChuaViTri, "", n(k.ChuaViTri) ? "warn" : "", "map-marker-alt");
        // 06/12: ô số chia hàng cân đối (không để 1 ô lẻ một hàng): ≤8 ô → một hàng ở màn rộng, nhiều hơn → 2 hàng bằng nhau; màn vừa 2–3 hàng đều
        var soO = (h.match(/class='tsq-o/g) || []).length, kk = $(this.el).find("[data-k]");
        kk[0].style.setProperty("--tsq-cot-lon", String(soO <= 8 ? soO : Math.ceil(soO / 2)));
        kk[0].style.setProperty("--tsq-cot-vua", String(soO <= 8 ? Math.ceil(soO / 2) : Math.ceil(soO / 3)));
        kk.html(h);
        // 06/12: điện thoại (3 cột, ẩn ô bằng 0 trừ ô chính) — hàng cuối thiếu ô thì các ô còn lại giãn đều (không hở chỗ)
        var hien = kk.children(".tsq-o").filter(function () { return !($(this).hasClass("is-0") && !/^(TONG|DANGDUNG|CUATOI)$/.test(this.getAttribute("data-loc")) && this.getAttribute("aria-pressed") !== "true"); });
        var du = hien.length % 3;
        if (du === 1) hien.last().attr("data-dt-gian", "6"); else if (du === 2) hien.slice(-2).attr("data-dt-gian", "3");
        // 06/12: người giữ nhiều tài sản (PROD có người giữ 120) → xác nhận MỘT LẦN mọi tài sản đến hạn (mọi trang), mặc định «Còn tốt»
        $(this.el).find(".tsq-xnnhanh").not(".tsq-vtda").remove();   // 06/12: thanh vị trí dự án vẽ riêng (veVtDa), không xoá ở đây
        if (this.toi && n(c.CanXacNhan)) kk.after("<div class='tsq-xnnhanh' role='status'><i class='fas fa-clipboard-check' aria-hidden='true'></i><span>Bạn có <b>" + so(c.CanXacNhan) +
            "</b> tài sản đến hạn xác nhận định kỳ.</span><button type='button' class='btn btn-light' data-xnnhanh><i class='fas fa-check-double' aria-hidden='true'></i><span>Xác nhận tất cả</span></button></div>");
        if (this.vtDa) this.veVtDa();
        this.veTienDo();
    };
    // 06/12: Xuất Excel toàn bộ theo bộ lọc + nhóm + ô tìm đang chọn (đọc mọi trang, 500 dòng/lần) — bộ xuất dùng chung sbXuatSo (site.js)
    SBTSQL.prototype.xuat = function () {
        var s = this, tat = [], q = $.extend({}, this.st, { Trang: 1, SoDong: 500 });
        function lay() {
            return s.api("ds", q).then(function (d) {
                tat = tat.concat(d.Ds || []);
                if (tat.length < (d.Tong || 0) && (d.Ds || []).length && q.Trang < 20) { q.Trang++; return lay(); }
            });
        }
        if (!w.sbXuatSo || !w.kendo || !kendo.ooxml) return $.Deferred().reject(new Error("Chưa nạp được bộ xuất Excel.")).promise();
        return lay().then(function () {
            if (!tat.length) { bao("Không có tài sản để xuất.", true); return; }
            var C = function (t, k, r) { return { Ten: t, Kieu: k || "chu", Rong: r || 120 }; },
                NG = { RIENG: "Cập nhật riêng", DUAN: "Theo dự án", CONGTY: "Mặc định công ty" },
                canh = function (x) { return [x.CanThuHoi && "Cần thu hồi", x.Mat && "Mất", x.Hong && "Hỏng", x.QuaHanXN && "Quá hạn xác nhận", !x.QuaHanXN && x.DenHanXN && "Đến hạn xác nhận", x.ChoNhanTT && "Chờ nhận", x.ChuaGiao && "Chưa giao", x.BHSapHet && "Sắp hết bảo hành", x.BTDenHan && "Đến hạn bảo trì", x.ChuaViTri && "Chưa có vị trí"].filter(Boolean).join("; "); };
            w.sbXuatSo([{ Ten: s.toi ? "Tài sản của tôi" : "Quản lý tài sản",
                Cot: [C("Mã", "chu", 110), C("Tên tài sản", "chu", 220), C("Loại", "chu", 120), C("SL", "so", 50), C("Nguyên giá", "tien", 110), C("Phòng ban", "chu", 140),
                      C("Người quản lý", "chu", 150), C("Người dùng", "chu", 150), C("Người giữ", "chu", 150), C("Dự án", "chu", 220), C("Nguồn vị trí", "chu", 110), C("Đang ở đâu", "chu", 240),
                      C("Nơi mua", "chu", 160), C("Ngày mua", "ngay", 90), C("Hết bảo hành", "ngay", 90), C("Bảo trì kế tiếp", "ngay", 90), C("Xác nhận gần nhất", "ngay", 100), C("Kết quả", "chu", 100),
                      C("Số ngày từ mốc XN", "so", 80), C("Cảnh báo", "chu", 240)],
                Dong: tat.map(function (x) { return { O: [x.Ma, x.Ten, x.Loai, x.SoLuong, x.NguyenGia, x.PhongBan, x.NguoiQL, x.NguoiDung, x.NguoiGiu,
                    [x.MaDuAn, x.DuAn].filter(Boolean).join(" · "), NG[x.NguonViTri] || "", x.DiaChi, x.NhaCungCap, x.NgayMua, x.HetBH, x.BaoTriKeTiep, x.LanXN,
                    x.KetQuaXN ? (KQ[x.KetQuaXN] || [x.KetQuaXN])[0] : "", x.SoNgayXN, canh(x)] }; }) }],
                "TaiSan_QuanLy_" + kendo.toString(new Date(), "yyyyMMdd_HHmm"), "Xuất lúc " + kendo.toString(new Date(), "dd/MM/yyyy HH:mm") + " · " + tat.length + " tài sản");
        });
    };
    /* 06/12: NHẬP EXCEL MUA / BẢO HÀNH — chỉ quản lý tài sản. Tải mẫu (danh sách đang lọc, điền sẵn số đang có) → điền → chọn tệp → xem trước → lưu.
       Khớp theo cột «Mã»; ô trống giữ số cũ; mỗi tài sản đọc hồ sơ rồi ghép, KHÔNG đổi thì bỏ qua (không sinh lịch sử thừa); lưu bằng hoso-luu sẵn có (lịch sử + phục hồi từng tài sản).
       PROD 06/12: 251/251 tài sản chưa có nơi mua / bảo hành. Không SQL, không quyền mới. */
    var BH_COT = [["Ma", "Mã"], ["Ten", "Tên tài sản"], ["NguoiGiu", "Người giữ"], ["NhaCungCap", "Nơi mua"], ["SoHoaDon", "Số hoá đơn"], ["NgayMua", "Ngày mua"],
                  ["ThangBaoHanh", "Bảo hành (tháng)"], ["NgayHetBaoHanh", "Hết bảo hành"], ["NoiBaoHanh", "Nơi bảo hành"], ["LienHeBaoHanh", "Liên hệ bảo hành"]];
    var BH_GHI = ["NhaCungCap", "SoHoaDon", "NgayMua", "ThangBaoHanh", "NgayHetBaoHanh", "NoiBaoHanh", "LienHeBaoHanh"];
    function boDau(v) { return String(v || "").normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/đ/gi, "d").toLowerCase().replace(/[^a-z0-9]+/g, " ").trim(); }
    function ngayIso(v) {   // ô ngày Excel: số sê-ri / dd/MM/yyyy / yyyy-MM-dd → yyyy-MM-dd; "" nếu trống; null nếu sai
        v = String(v == null ? "" : v).trim(); if (!v) return "";
        var d, m;
        if (/^\d+(\.\d+)?$/.test(v)) { d = new Date(Date.UTC(1899, 11, 30) + Math.floor(+v) * 864e5); return +v > 1 && +v < 80000 ? d.toISOString().slice(0, 10) : null; }
        if ((m = v.match(/^(\d{1,2})[\/.\-](\d{1,2})[\/.\-](\d{4})$/))) d = new Date(Date.UTC(+m[3], +m[2] - 1, +m[1]));
        else if ((m = v.match(/^(\d{4})-(\d{1,2})-(\d{1,2})/))) d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3]));
        if (!d || isNaN(d) || d.getUTCDate() !== +(m[3].length === 4 ? m[1] : m[3])) return null;
        return d.toISOString().slice(0, 10);
    }
    function docXlsxTs(file) {   // trang tính đầu của .xlsx → mảng dòng {A:..,B:..} (JSZip của Kendo — không thêm thư viện)
        return file.arrayBuffer().then(function (b) {
            var z = new JSZip(b), txt = function (n) { var f = z.file(n); return f ? f.asText() : ""; };
            var xml = function (t) { return new DOMParser().parseFromString(t || "<x/>", "application/xml"); }, ds = function (n, t) { return Array.prototype.slice.call(n.getElementsByTagName(t)); };
            var sh = ds(xml(txt("xl/workbook.xml")), "sheet")[0]; if (!sh) throw new Error("Tệp không có trang tính.");
            var rel = {}; ds(xml(txt("xl/_rels/workbook.xml.rels")), "Relationship").forEach(function (r) { rel[r.getAttribute("Id")] = r.getAttribute("Target"); });
            var rid = sh.getAttribute("r:id") || sh.getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships", "id");
            var chuoi = ds(xml(txt("xl/sharedStrings.xml")), "si").map(function (x) { return ds(x, "t").map(function (t) { return t.textContent; }).join(""); });
            return ds(xml(txt("xl/" + (rel[rid] || "worksheets/sheet1.xml").replace(/^\/?(xl\/)?/, ""))), "row").map(function (r) {
                var o = {};
                ds(r, "c").forEach(function (c) {
                    var cot = (c.getAttribute("r") || "").replace(/\d+/g, ""), k = c.getAttribute("t"), v = c.getElementsByTagName("v")[0];
                    var g = k === "s" ? chuoi[Number(v && v.textContent)] : k === "inlineStr" ? ds(c, "t").map(function (x) { return x.textContent; }).join("") : v ? v.textContent : "";
                    if (g != null && String(g).trim()) o[cot] = String(g).trim();
                });
                return o;
            });
        });
    }
    SBTSQL.prototype.layTatCa = function (q0) {   // mọi trang (500 dòng / lần) theo bộ lọc q0
        var s = this, tat = [], q = $.extend({}, q0, { Trang: 1, SoDong: 500 });
        function lay() { return s.api("ds", q).then(function (d) { tat = tat.concat(d.Ds || []); if (tat.length < (d.Tong || 0) && (d.Ds || []).length && q.Trang < 40) { q.Trang++; return lay(); } }); }
        return lay().then(function () { return tat; });
    };
    SBTSQL.prototype.nhapBh = function () {
        var s = this;
        if (!s.laQL()) return bao("Chỉ người quản lý tài sản được nhập mua / bảo hành.", true);
        if (!w.JSZip || !w.sbXuatSo || !w.kendo || !kendo.ooxml) return bao("Chưa nạp được bộ đọc / xuất Excel.", true);
        var $m = $("<div class='tsq-form tsq-nhapbh'>" +
            "<ol class='tsq-buoc'><li><b>Tải mẫu</b> — danh sách tài sản đang lọc, điền sẵn thông tin đang có. <button type='button' class='btn btn-light' data-bhmau><i class='fas fa-file-download' aria-hidden='true'></i><span>Tải mẫu Excel</span></button></li>" +
            "<li><b>Điền</b> nơi mua, số hoá đơn, ngày mua (dd/mm/yyyy), số tháng bảo hành… Giữ nguyên cột «Mã» và dòng tiêu đề; ô để trống = giữ thông tin cũ.</li>" +
            "<li><b>Chọn tệp</b> đã điền: <input type='file' accept='.xlsx' class='form-control' data-bhtep></li></ol>" +
            "<div data-bhxem></div><p class='tsq-goiy' data-tienDo hidden></p></div>"), ok = [];
        var $h = hop("Nhập Excel mua / bảo hành", $m, "Lưu", function ($h) {
            if (!ok.length) { bao("Chọn tệp Excel có dòng hợp lệ trước.", true); return false; }
            var $td = $h.find("[data-tienDo]").prop("hidden", false), xong = 0, giu = 0, loi = [], i = 0, ten = ($h.find("[data-bhtep]")[0].files[0] || {}).name || "Excel";
            $h.find("input,button[data-bhmau]").prop("disabled", true);
            function mot(x) {
                return s.api("hoso", { Id: x.Id }).then(function (d) {
                    var hs = d.HoSo || {}, t = d.Ts || {}, g = {}, doi = false;
                    ["NhaCungCap", "SoHoaDon", "NgayMua", "ThangBaoHanh", "NgayHetBaoHanh", "NoiBaoHanh", "LienHeBaoHanh", "GhiChu"].forEach(function (k) { var v = hs[k]; g[k] = v == null ? "" : String(v).slice(0, /^Ngay/.test(k) ? 10 : 1000); });
                    if (!g.NgayMua && t.NgayMua) g.NgayMua = String(t.NgayMua).slice(0, 10);
                    if (!g.NhaCungCap && t.NhaCungCap) g.NhaCungCap = t.NhaCungCap;
                    BH_GHI.forEach(function (k) { if (x.Moi[k] !== undefined && String(x.Moi[k]) !== String(g[k])) { g[k] = x.Moi[k]; doi = true; } });
                    if (!doi) { giu++; return; }
                    if ((x.Moi.ThangBaoHanh !== undefined || x.Moi.NgayMua !== undefined) && x.Moi.NgayHetBaoHanh === undefined && +g.ThangBaoHanh > 0) g.NgayHetBaoHanh = "";   // SP tự tính lại từ ngày mua + số tháng
                    return s.api("hoso-luu", $.extend(g, { TaiSanId: x.Id, LyDo: "Nhập Excel mua / bảo hành (" + ten.slice(0, 80) + ")" })).then(function () { xong++; });
                }).then(null, function (e) { loi.push(x.Ma + ": " + e.message); });
            }
            function tiep() { $td.text("Đang lưu " + i + " / " + ok.length + "…"); return i >= ok.length ? Promise.resolve() : mot(ok[i++]).then(tiep); }
            return tiep().then(function () {
                if (xong) { s.taiTong(); s.taiDs(); }
                var kq = "Đã lưu <b>" + xong + "</b> tài sản" + (giu ? ", <b>" + giu + "</b> không đổi (bỏ qua)" : "") + (loi.length ? ", lỗi <b>" + loi.length + "</b>:<br>" + loi.slice(0, 5).map(E).join("<br>") : ".");
                if (loi.length) { $td.html(kq); ok = []; $h.find("[data-luu]").text("Xong"); return false; }
                bao(xong ? kq.replace(/<[^>]+>/g, "") + " Mỗi tài sản có lịch sử, phục hồi được trong hồ sơ." : "Không có gì thay đổi — " + giu + " tài sản đã đúng như tệp.");
            });
        });
        $h.find(".tsq-hop__khung").css("max-width", "760px");
        $h.on("click", "[data-bhmau]", function () {
            var b = this; b.disabled = true;
            s.layTatCa(s.st).then(function (ds) {
                b.disabled = false; if (!ds.length) return bao("Danh sách đang lọc không có tài sản.", true);
                var K = { Ten: 220, NhaCungCap: 180, NoiBaoHanh: 160, LienHeBaoHanh: 160, NguoiGiu: 150 };
                w.sbXuatSo([{ Ten: "Mua bao hanh", GhiChu: "Giữ cột Mã và dòng tiêu đề; ô trống = giữ thông tin cũ",
                    Cot: BH_COT.map(function (c) { return { Ten: c[1], Kieu: /^Ngay/.test(c[0]) ? "ngay" : c[0] === "ThangBaoHanh" ? "so" : "chu", Rong: K[c[0]] || 110 }; }),
                    Dong: ds.map(function (x) { return { O: [x.Ma, x.Ten, x.NguoiGiu, x.NhaCungCap, "", x.NgayMua, "", "", "", ""] /* «Hết bảo hành» để trống: đổi số tháng thì máy chủ tự tính lại */ }; }) }],
                    "TaiSan_MuaBaoHanh_" + kendo.toString(new Date(), "yyyyMMdd_HHmm"), "Mẫu nhập mua / bảo hành · " + ds.length + " tài sản · " + kendo.toString(new Date(), "dd/MM/yyyy HH:mm"));
            }, function (e) { b.disabled = false; bao(e.message, true); });
        });
        $h.on("change", "[data-bhtep]", function () {
            var f = this.files && this.files[0], $x = $h.find("[data-bhxem]"); ok = [];
            if (!f) return $x.empty();
            if (!/\.xlsx$/i.test(f.name)) return $x.html("<p class='tsq-loi'>Chỉ nhận tệp .xlsx (Excel 2007 trở lên).</p>");
            $x.html("<p class='tsq-goiy'>Đang đọc tệp…</p>");
            Promise.all([docXlsxTs(f), s.layTatCa({ Loc: "TONG", NhomKieu: "", NhomId: "", Tim: "" })]).then(function (a) {
                var dong = a[0], tat = a[1], theoMa = {}, iDau = -1, cot = {};
                tat.forEach(function (x) { var k = boDau(x.Ma); if (k) (theoMa[k] = theoMa[k] || []).push(x); });
                for (var i = 0; i < Math.min(dong.length, 15) && iDau < 0; i++) {
                    var c = {}; Object.keys(dong[i]).forEach(function (L) { var t = boDau(dong[i][L]); BH_COT.forEach(function (b) { if (t === boDau(b[1])) c[b[0]] = L; }); });
                    if (c.Ma && BH_GHI.some(function (k) { return c[k]; })) { iDau = i; cot = c; }
                }
                if (iDau < 0) return $x.html("<p class='tsq-loi'>Không thấy dòng tiêu đề có cột «Mã» và ít nhất một cột mua / bảo hành — hãy dùng tệp mẫu.</p>");
                var sai = [], khongMa = [], trung = [], daGap = {};
                dong.slice(iDau + 1).forEach(function (d, j) {
                    var so = iDau + j + 2, ma = (d[cot.Ma] || "").trim(); if (!ma) return;
                    var tim = theoMa[boDau(ma)];
                    if (!tim) return khongMa.push(ma); if (tim.length > 1) return trung.push(ma); if (daGap[tim[0].Id]) return trung.push(ma + " (lặp dòng " + so + ")");
                    var moi = {}, loiDong = [];
                    BH_GHI.forEach(function (k) {
                        if (!cot[k]) return; var v = (d[cot[k]] || "").trim(); if (!v) return;
                        if (/^Ngay/.test(k)) { var n = ngayIso(v); if (n === null) loiDong.push("ngày «" + v + "» sai"); else moi[k] = n; }
                        else if (k === "ThangBaoHanh") { if (!/^\d{1,3}$/.test(v) || +v > 240) loiDong.push("bảo hành «" + v + "» phải là số tháng 0–240"); else moi[k] = String(+v); }
                        else moi[k] = v.slice(0, 500);
                    });
                    if (moi.NgayMua && moi.NgayHetBaoHanh && moi.NgayHetBaoHanh < moi.NgayMua) loiDong.push("hết bảo hành trước ngày mua");
                    if (loiDong.length) return sai.push("Dòng " + so + " (" + ma + "): " + loiDong.join("; "));
                    if (!Object.keys(moi).length) return;
                    daGap[tim[0].Id] = 1; ok.push({ Id: tim[0].Id, Ma: tim[0].Ma, Ten: tim[0].Ten, Moi: moi });
                });
                var tom = function (ten, ds, lop) { return ds.length ? "<details class='tsq-nhapbh__ds'><summary class='" + (lop || "") + "'>" + ten + " (" + ds.length + ")</summary><div>" + ds.slice(0, 50).map(E).join("<br>") + (ds.length > 50 ? "<br>…" : "") + "</div></details>" : ""; };
                $x.html("<p class='tsq-goiy'><b>" + ok.length + "</b> tài sản có ô cần ghi" + (sai.length + khongMa.length + trung.length ? " · bỏ qua " + (sai.length + khongMa.length + trung.length) + " dòng (xem bên dưới)" : "") +
                    ". Khi lưu, tài sản nào số giống hệt hồ sơ sẽ được bỏ qua.</p>" +
                    (ok.length ? "<div class='tsq-nhapbh__bang'><table class='table'><thead><tr><th>Mã</th><th>Tài sản</th><th>Sẽ ghi</th></tr></thead><tbody>" + ok.slice(0, 30).map(function (x) {
                        return "<tr><td>" + E(x.Ma) + "</td><td>" + E(x.Ten) + "</td><td>" + BH_GHI.filter(function (k) { return x.Moi[k] !== undefined; }).map(function (k) {
                            var v = x.Moi[k]; return E((BH_COT.find(function (c) { return c[0] === k; }) || [k, k])[1]) + ": <b>" + E(/^Ngay/.test(k) ? ngay(v) : v) + "</b>"; }).join(" · ") + "</td></tr>";
                    }).join("") + "</tbody></table>" + (ok.length > 30 ? "<p class='tsq-goiy'>… và " + (ok.length - 30) + " tài sản khác.</p>" : "") + "</div>" : "") +
                    tom("Dòng sai dữ liệu", sai, "tsq-loi") + tom("Mã không có trong danh sách tài sản", khongMa, "tsq-loi") + tom("Mã trùng / lặp", trung, "tsq-loi"));
                $h.find("[data-luu]").text(ok.length ? "Lưu " + ok.length + " tài sản" : "Lưu");
            }).catch(function (e) { ok = []; $x.html("<p class='tsq-loi'>" + E(e.message || "Không đọc được tệp.") + "</p>"); });
        });
    };
    /* 06/12: DỰ ÁN CÓ TÀI SẢN NHƯNG CHƯA CÓ VỊ TRÍ — tài sản phân bổ dự án lấy vị trí dự án; dự án chưa đặt toạ độ thì tài sản rơi về vị trí công ty
       (PROD 06/12: 0 dự án có vị trí → 167 tài sản ở dự án đều hiện «Mặc định công ty»). Thanh nhắc + hộp đặt vị trí từng dự án ngay tại đây
       (endpoint sẵn có /QuanLyCongViec/ViTriDanhSach|ViTriLuuMuc loai DUAN, quyền như danh sách Dự án; sửa tại dòng bằng sbVtTaiCho của view). */
    SBTSQL.prototype.taiVtDa = function () {
        var s = this;
        $.ajax({ url: "/QuanLyCongViec/ViTriDanhSach", data: { loai: "DUAN" }, dataType: "json", cache: false, global: false }).done(function (r) {
            if (!(r && r.IsSuccess && r.Data)) return;
            var m = {}; (r.Data.DiaDiem || []).forEach(function (x) { m[String(x.RefId).toLowerCase()] = x; });
            s.vtDa = m; s.veVtDa();
        });
    };
    SBTSQL.prototype.daThieuVt = function () {
        var m = this.vtDa, d = this.tong; if (!m || !d) return [];
        return (d.TheoDuAn || []).filter(function (x) { var v = m[String(x.Id).toLowerCase()]; return x.Id && !(v && v.LAT != null); })
            .map(function (x) { var v = m[String(x.Id).toLowerCase()] || {}; return $.extend({}, x, { DiaChiGoc: v.DiaChiGoc, TenDuAn: v.Ten }); });
    };
    SBTSQL.prototype.veVtDa = function () {
        var $e = $(this.el), ds = this.daThieuVt(), ts = ds.reduce(function (a, x) { return a + Number(x.So || 0); }, 0);
        var coCu = $e.find(".tsq-vtda").remove().length;
        if (this.toi || !ds.length) { if (coCu) this.canLai(); return; }
        $e.find("[data-k]").after("<div class='tsq-xnnhanh tsq-vtda' role='status'><i class='fas fa-map-marked-alt' aria-hidden='true'></i><span><b>" + so(ds.length) + "</b> dự án đang có <b>" + so(ts) +
            "</b> tài sản chưa đặt vị trí — tài sản đang hiện vị trí công ty.</span><button type='button' class='btn btn-light' data-vtda><i class='fas fa-map-marker-alt' aria-hidden='true'></i><span>Đặt vị trí dự án</span></button></div>");
        this.canLai();
    };
    SBTSQL.prototype.moVtDa = function () {
        var s = this, $t = $("<div class='tsq-vtda-hop'><p class='tsq-goiy'>Dán link Google Maps của nơi triển khai từng dự án. Đặt xong, tài sản đang phân bổ cho dự án tự lấy vị trí dự án (vẫn cập nhật riêng được khi xác nhận / kiểm kê).</p><div class='tsq-vtda-ds'></div></div>");
        function ve() {
            var ds = s.daThieuVt();
            $t.find(".tsq-vtda-ds").html(ds.length ? ds.map(function (x) {
                return "<div class='tsq-vtda-dong sbvt-cho'><div class='tsq-vtda-ten'><b>" + E(x.Ten || x.TenDuAn || "—") + "</b><small>" + so(x.So) + " tài sản" + (x.DiaChiGoc ? " · " + E(x.DiaChiGoc) : "") + "</small></div>" +
                    (w.sbVtTaiCho ? "<button type='button' class='btn btn-light' data-vtda-sua data-id='" + E(x.Id) + "' data-ten='" + E(x.TenDuAn || x.Ten || "dự án") + "'><i class='fas fa-map-marker-alt' aria-hidden='true'></i><span>Thêm vị trí</span></button>" : "") +
                    "<button type='button' class='btn btn-light' data-vtda-bd data-id='" + E(x.Id) + "' title='Chọn trên bản đồ'><i class='fas fa-map-marked-alt' aria-hidden='true'></i></button></div>";
            }).join("") : "<div class='tsq-rong'><i class='fas fa-check-circle' aria-hidden='true'></i> Mọi dự án đang có tài sản đã có vị trí.</div>");
        }
        $t.on("click", "[data-vtda-sua]", function () {
            w.sbVtTaiCho(this, { loai: "DUAN", ten: "dự án", khongXoa: true, bo: function () { return s.vtDa; }, ve: function () { ve(); s.veVtDa(); s.doiVt = true; } });
        });
        $t.on("click", "[data-vtda-bd]", function () {
            // 17/12/2026 P1: cửa sổ chung đặt vị trí dự án (không mở tab mới)
            if (w.SBBanDo && w.SBBanDo.moViTriDuAn) return w.SBBanDo.moViTriDuAn(this.getAttribute("data-id"), { dong: function (luu) { if (luu) { s.doiVt = true; s.taiVtDa(); setTimeout(ve, 800); } } });
            w.open("/QuanLyCongViec/ViTriBanDo?loai=DUAN&id=" + encodeURIComponent(this.getAttribute("data-id")), "_blank", "noopener");
            $(w).one("focus", function () { s.doiVt = true; s.taiVtDa(); setTimeout(ve, 800); });
        });
        ve();
        var $h = hop("Đặt vị trí dự án đang có tài sản", $t, "Xong", function () { if (s.doiVt) { s.doiVt = false; s.taiDs(); } });
        $h.find("[data-huy]").remove();
        $h.find(".tsq-hop__dong").on("click", function () { if (s.doiVt) { s.doiVt = false; s.taiDs(); } });
    };
    /* 06/12: QUÉT TEM QR → mở hồ sơ 360 (xác nhận / đã nhận / báo hỏng ngay tại tài sản). Dùng ở «Tài sản của tôi» — ai cũng vào được,
       SP chỉ mở tài sản trong phạm vi của người quét. Tem: link ?ts=<Id> (cũ /ThongTinTaiSan, mới /TaiSanDangQuanLy), «SMARTBEE-TS:<Id>», mã vạch Id. */
    function maTem(t) { var m = /([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})/i.exec(String(t || "")); return m ? m[1] : ""; }
    SBTSQL.prototype.quet = function () {
        var s = this, sc = null, xong = false, idKhung = "tsqQuet" + Date.now();
        var $t = $("<div class='tsq-quet'><div class='tsq-quet__cam' id='" + idKhung + "'></div><p class='tsq-goiy' data-tt>Đưa tem QR trên tài sản vào khung.</p>" +
            "<label class='tsq-nhan2'>Hoặc nhập / dán mã trên tem</label><input class='form-control' data-ma autocomplete='off' placeholder='Mã tài sản (Id) hoặc link trên tem'></div>");
        function dung() { if (sc) { var c = sc; sc = null; try { c.stop().catch(function () { }).then(function () { try { c.clear(); } catch (e) { } }); } catch (e) { } } }
        function mo(id) { if (xong) return; xong = true; dung(); $h.remove(); $(document).off("keydown.tsqhop"); s.moHoSo(id); }
        var $h = hop("Quét tem tài sản", $t, "Mở", function ($h) {
            var id = maTem($h.find("[data-ma]").val()); if (!id) { bao("Mã trên tem không đúng dạng.", true); return false; }
            mo(id); return false;
        });
        // đóng hộp (✕ / Esc / nền / Huỷ) → tắt camera
        var canh = setInterval(function () { if (!document.body.contains($h[0])) { clearInterval(canh); dung(); } }, 400);
        $t.find("[data-ma]").on("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); $h.find("[data-luu]").trigger("click"); } });
        function chay() {
            if (!w.Html5Qrcode) return $t.find(".tsq-quet__cam").hide(), $t.find("[data-tt]").text("Máy này không mở được camera — nhập mã trên tem bên dưới.");
            sc = new Html5Qrcode(idKhung);
            sc.start({ facingMode: "environment" }, { fps: 10, qrbox: function (wd, ht) { var m = Math.floor(Math.min(wd, ht) * 0.7); return { width: m, height: m }; } },
                function (t) { var id = maTem(t); if (id) { try { navigator.vibrate && navigator.vibrate(60); } catch (e) { } mo(id); } else $t.find("[data-tt]").text("Mã vừa quét không phải tem tài sản."); },
                function () { }).catch(function () { $t.find(".tsq-quet__cam").hide(); $t.find("[data-tt]").text("Chưa mở được camera — cho phép dùng camera hoặc nhập mã bên dưới."); sc = null; });
        }
        if (w.Html5Qrcode) chay();
        else { var sx = document.createElement("script"); sx.src = "/lib/html5-qrcode/html5-qrcode.min.js"; sx.onload = chay; sx.onerror = chay; document.head.appendChild(sx); }
    };
    /* 06/12: TIẾN ĐỘ XÁC NHẬN ĐỊNH KỲ (màn quản lý) — % tài sản có người giữ đã xác nhận trong chu kỳ + ai còn nợ; bấm → danh sách người giữ,
       lọc tài sản chưa xác nhận của từng người, «Nhắc tất cả» gửi một thông báo gộp mỗi người (lệnh nhac sẵn có). Số lấy từ Kpi/TheoNguoi, không gọi thêm. */
    SBTSQL.prototype.veTienDo = function () {
        var $e = $(this.el), d = this.tong; $e.find(".tsq-tiendo").remove();
        if (this.toi || !d) return;
        var k = d.Kpi || {}, tong = Number(k.DangDung || 0), no = Number(k.DenHan || 0), qh = Number(k.QuaHan || 0);
        if (!tong) return;
        var xong = Math.max(0, tong - no), pt = Math.round(xong * 100 / tong),
            nguoi = (d.TheoNguoi || []).filter(function (x) { return Number(x.DenHan || 0) > 0; }).length;
        var $b = $("<button type='button' class='tsq-tiendo' data-tiendo title='Xem từng người giữ, nhắc người chưa xác nhận'>" +
            "<span class='tsq-tiendo__chu'><i class='fas fa-tasks' aria-hidden='true'></i><b>Xác nhận định kỳ: " + so(xong) + " / " + so(tong) + " tài sản (" + pt + "%)</b>" +
            (nguoi ? "<small>" + so(nguoi) + " người giữ còn " + so(no) + " tài sản chưa xác nhận" + (qh ? " · " + so(qh) + " quá hạn" : "") + "</small>" : "<small>Mọi người giữ đã xác nhận trong chu kỳ " + d.ChuKy + " ngày</small>") +
            "</span><b class='tsq-tiendo__thanh' aria-hidden='true'><i style='width:" + pt + "%'></i></b><span class='tsq-tiendo__xem'>Xem từng người <i class='fas fa-chevron-right' aria-hidden='true'></i></span></button>");
        var $sau = $e.find(".tsq-vtda, .tsq-xnnhanh").last(); ($sau.length ? $sau : $e.find("[data-k]")).after($b);
        this.canLai();
    };
    SBTSQL.prototype.moTienDo = function () {
        var s = this, d = this.tong || {}, ds = (d.TheoNguoi || []).slice().sort(function (a, b) { return (b.QuaHan - a.QuaHan) || (b.DenHan - a.DenHan) || (b.So - a.So); });
        var $t = $("<div class='tsq-td'><p class='tsq-goiy'>Chu kỳ xác nhận " + d.ChuKy + " ngày, hạn thêm " + d.HanNgay + " ngày. Hệ thống tự nhắc người giữ 3 ngày / lần; «Nhắc tất cả» gửi ngay một thông báo gộp cho mỗi người còn nợ.</p>" +
            "<div class='tsq-td__ds'>" + (ds.length ? ds.map(function (x) {
                var c = Number(x.DenHan || 0), pt = x.So ? Math.round((x.So - c) * 100 / x.So) : 100;
                return "<div class='tsq-td__d" + (x.Nghi ? " is-bad" : x.QuaHan ? " is-warn" : "") + "'><div class='tsq-td__ten'><b>" + E(x.Ten || "—") + "</b><small>" +
                    (x.Nghi ? "Đã nghỉ việc — cần thu hồi · " : "") + so(x.So - c) + " / " + so(x.So) + " đã xác nhận" + (x.QuaHan ? " · " + so(x.QuaHan) + " quá hạn" : "") + "</small>" +
                    "<b class='tsq-tiendo__thanh' aria-hidden='true'><i style='width:" + pt + "%'></i></b></div>" +
                    (c ? "<button type='button' class='btn btn-light' data-td-xem='" + E(x.Id) + "'><i class='fas fa-list' aria-hidden='true'></i><span>Xem " + so(c) + "</span></button>" : "<em class='tsq-chip is-ok'>Đủ</em>") + "</div>";
            }).join("") : "<div class='tsq-rong'>Chưa có người giữ tài sản.</div>") + "</div></div>");
        var con = ds.filter(function (x) { return Number(x.DenHan || 0) > 0; }).length;
        var $h = hop("Tiến độ xác nhận theo người giữ", $t, con ? "Nhắc tất cả (" + con + " người)" : "Đóng", function () {
            if (!con) return;
            var tat = [], q = { Loc: "DENHAN", Trang: 1, SoDong: 500 };
            function lay() { return s.api("ds", q).then(function (r) { tat = tat.concat(r.Ds || []); if (tat.length < (r.Tong || 0) && (r.Ds || []).length && q.Trang < 20) { q.Trang++; return lay(); } }); }
            return lay().then(function () {
                if (!tat.length) { bao("Không còn tài sản chưa xác nhận."); return; }
                return s.api("nhac", { TaiSanIds: tat.map(function (x) { return x.Id; }) }).then(function (r) { bao("Đã gửi nhắc xác nhận tới " + r.So + " người giữ (" + tat.length + " tài sản)."); });
            });
        });
        $t.on("click", "[data-td-xem]", function () {
            s.st.NhomKieu = "NGUOI"; s.st.NhomId = this.getAttribute("data-td-xem"); s.st.Loc = "DENHAN"; s.st.Trang = 1; s.xem = "NGUOI";
            $(s.el).find("[data-xem]").attr("aria-pressed", false).filter("[data-xem='NGUOI']").attr("aria-pressed", true);
            $h.remove(); $(document).off("keydown.tsqhop");
            s.veKpi(); s.veNhom(); s.taiDs(); s.el.scrollIntoView({ block: "start", behavior: "smooth" });
        });
    };
    SBTSQL.prototype.xnNhanh = function () {
        var s = this;
        return this.api("ds", { Loc: "CANXACNHAN", Trang: 1, SoDong: 500 }).then(function (d) {
            var ds = (d.Ds || []).filter(function (x) { return x.LaNguoiGiu; });
            if (!ds.length) { s.taiTong(); s.taiDs(); return; }
            s.lenh("xacnhan", ds);
        });
    };
    SBTSQL.prototype.veNhom = function () {
        var $n = $(this.el).find("[data-nhom]"), d = this.tong, k = this.st.NhomKieu;
        if (!k || !d) { $n.prop("hidden", true).empty(); return; }
        var ds = { NGUOI: d.TheoNguoi, DUAN: d.TheoDuAn, VITRI: d.TheoViTri, LOAI: d.TheoLoai, PHONGBAN: d.TheoPhongBan }[k] || [], id = this.st.NhomId;
        $n.prop("hidden", false).html(ds.length ? ds.map(function (x) {
            return "<button type='button' data-nhomid='" + E(x.Id) + "' aria-pressed='" + (id === x.Id) + "'" + (x.Nghi ? " class='is-bad' title='Người giữ đã nghỉ việc — cần thu hồi'" : x.QuaHan ? " class='is-warn' title='Có tài sản quá hạn xác nhận'" : "") + ">" +
                (x.Nghi ? "<i class='fas fa-user-times' aria-hidden='true'></i>" : "") + "<span>" + E(x.Ten || "—") + "</span><b>" + so(x.So) + "</b></button>";
        }).join("") : "<span class='tsq-mo'>Chưa có nhóm nào.</span>");
    };
    /* 16/12/2026 — «Nhu cầu dự án»: máy trong kế hoạch dự án ĐÃ DUYỆT (sp_TS_NHUCAU, đặc tả Kế hoạch thực hiện 8.6).
       Duyệt kế hoạch không có nghĩa máy đã cấp / đã thuê: người quản lý tài sản lập đề nghị, cấp phát máy cụ thể vẫn ở «Phân bổ dự án» / quét QR. */
    var LDN = { CAPPHAT: "Cấp phát", DIEUCHUYEN: "Điều chuyển", THUE: "Thuê" }, KYNC = { GIO: "giờ", NGAY: "ngày", TUAN: "tuần", THANG: "tháng" };
    SBTSQL.prototype.taiNhuCau = function (kq) {
        var s = this, $d = $(this.el).find("[data-ds]"), ve = function (d) { if (s.xem === "NHUCAU") s.veNhuCau(d || {}); };
        $(this.el).find("[data-trang]").empty(); this.chon = {}; this.veHang();
        if (kq) { ve(kq); return Promise.resolve(); }
        return this.api("nhucau-ds", {}).then(ve).catch(function (e) { $d.html("<div class='tsq-rong'>" + E(e.message) + "</div>"); });
    };
    SBTSQL.prototype.veNhuCau = function (d) {
        var s = this, tim = (this.st.Tim || "").toLowerCase(), bd = function (v) { v = String(v || "").toLowerCase(); return w.sbBoDau ? sbBoDau(v) : v; };
        this.nc = d.Ds || [];
        var ds = this.nc.filter(function (x) { return !tim || bd([x.MaDuAn, x.TenDuAn, x.NoiDung, x.Loai].join(" ")).indexOf(bd(tim)) >= 0; });
        var ky = function (x) { return x.DvThoiGian && KYNC[x.DvThoiGian] ? " / " + KYNC[x.DvThoiGian] : ""; };
        var h = !ds.length ? "<div class='tsq-rong'><i class='fas fa-clipboard-list' aria-hidden='true'></i><div>Chưa có nhu cầu máy từ kế hoạch dự án đã duyệt.</div></div>" :
            "<div class='tsq-ncb'><table class='table'><thead><tr><th>Dự án · thiết bị</th><th>Nhu cầu</th><th>Tình trạng máy</th><th>Đề nghị</th></tr></thead><tbody>" + ds.map(function (x) {
                var da = 0; (x.DeNghi || []).forEach(function (g) { da += g.SoLuong || 0; });
                var con = Math.max(0, (x.KhoiLuong || 0) - da), nut = function (l, t) { return "<button type='button' class='btn btn-light' data-nc='" + l + "' data-dong='" + x.DongId + "'>" + t + "</button>"; };
                return "<tr><td data-nhan='Dự án'><b>" + E(x.NoiDung) + "</b><div class='tsq-phu'>" + E(x.MaDuAn + " · " + x.TenDuAn) + "</div></td>" +
                    "<td data-nhan='Nhu cầu'><b>" + so(x.KhoiLuong) + " " + E(x.DVT || "máy") + "</b> <em class='tsq-chip'>" + (x.Thue ? "Thuê ngoài" : "Máy công ty") + "</em><div class='tsq-phu'>" + (x.TuNgay ? ngay(x.TuNgay) + " – " + ngay(x.DenNgay) : "Chưa có ngày") + "</div>" + (x.DonGia ? "<div class='tsq-phu'>Đơn giá kế hoạch " + tien(x.DonGia) + ky(x) + "</div>" : "") + "</td>" +
                    "<td data-nhan='Tình trạng máy'>" + (x.TaiDuAn == null ? "<span class='tsq-mo'>" + (x.Thue ? "Máy thuê" : "Chưa chọn loại tài sản") + "</span>" : "Đang ở dự án <b>" + so(x.TaiDuAn) + "</b>" + (x.HongDuAn ? " <em class='tsq-chip is-warn'>" + so(x.HongDuAn) + " hư hỏng / lỗi</em>" : "") + "<div class='tsq-phu'>Sẵn sàng tại công ty " + so(x.SanSang) + " · ở dự án khác " + so(x.DuAnKhac) + "</div>") + "</td>" +
                    "<td data-nhan='Đề nghị'>" + (x.DeNghi || []).map(function (g) {
                        var lech = g.DonGia != null && x.DonGia ? g.DonGia - x.DonGia : null;
                        return "<div class='tsq-ncd'><b>" + LDN[g.Loai] + " " + so(g.SoLuong) + "</b> <em class='tsq-chip " + (g.TrangThai === "XONG" ? "is-ok'>Đã thực hiện" : "is-warn'>Đang đề nghị") + "</em>" +
                            (g.Loai === "THUE" && g.TrangThai === "XONG" && g.ConNgay != null && g.ConNgay <= 7 ? "<em class='tsq-chip is-bad'>" + (g.ConNgay < 0 ? "Quá hạn thuê " + -g.ConNgay + " ngày" : "Hạn thuê còn " + g.ConNgay + " ngày") + "</em>" : "") +
                            "<div class='tsq-phu'>" + E([g.BenChoThue, g.DenNgay ? "đến " + ngay(g.DenNgay) : "", g.DonGia != null ? "giá thuê thực tế " + tien(g.DonGia) : "", lech ? (lech > 0 ? "cao hơn" : "thấp hơn") + " kế hoạch " + tien(Math.abs(lech)) : "", g.GhiChu].filter(Boolean).join(" · ")) + "</div>" +
                            (d.LaQuanLy && g.TrangThai === "DENGHI" ? "<button type='button' class='btn btn-light' data-nc='xong' data-dong='" + x.DongId + "' data-dn='" + g.Id + "'>Đã thực hiện</button><button type='button' class='btn btn-light' data-nc='huy' data-dong='" + x.DongId + "' data-dn='" + g.Id + "'>Huỷ đề nghị</button>" : "") + "</div>";
                    }).join("") + (d.LaQuanLy && con > 0 ? "<div class='tsq-ncn'>" + (x.Thue ? nut("THUE", "Đề nghị thuê") : nut("CAPPHAT", "Đề nghị cấp phát") + nut("DIEUCHUYEN", "Đề nghị điều chuyển") + nut("THUE", "Đề nghị thuê")) + "</div>" : "") + "</td></tr>";
            }).join("") + "</tbody></table></div>";
        $(this.el).find("[data-ds]").html(h); this.canLai();
    };
    SBTSQL.prototype.ncLenh = function (l, dong, dn) {
        var s = this, x = (this.nc || []).filter(function (y) { return y.DongId === dong; })[0]; if (!x) return;
        var g = (x.DeNghi || []).filter(function (y) { return y.Id === dn; })[0], da = 0; (x.DeNghi || []).forEach(function (y) { da += y.SoLuong || 0; });
        var thue = g ? g.Loai === "THUE" : l === "THUE", o = function (n, t) { return "<label class='tsq-nhan2'>" + n + "</label>" + t; }, gt = function ($h, k) { return $.trim($h.find("[data-o='" + k + "']").val() || ""); };
        var gui = function (lenh, dl) { return s.api("nhucau-" + lenh, dl).then(function (d) { bao(lenh === "denghi" ? "Đã lập đề nghị." : lenh === "xong" ? "Đã ghi nhận thực hiện." : "Đã huỷ đề nghị."); s.taiNhuCau(d); }); };
        if (l === "huy") return void hop("Huỷ đề nghị " + LDN[g.Loai].toLowerCase(), $("<p>" + E(x.NoiDung) + " — " + E(x.MaDuAn) + "</p>"), "Huỷ đề nghị", function () { return gui("huy", { Id: dn }); });
        var $t = $("<div><p class='tsq-goiy'>" + E(x.NoiDung + " — " + x.MaDuAn) + "</p>" + (g ? "" : o("Số lượng", "<input class='form-control' type='number' min='1' step='any' data-o='SoLuong' value='" + ((x.KhoiLuong || 0) - da) + "'>")) +
            (thue ? o("Đơn vị cho thuê", "<input class='form-control' data-o='BenChoThue' value='" + E((g && g.BenChoThue) || x.BenChoThue || "") + "'>") : "") +
            (g && thue ? o("Đơn giá thuê thực tế (đồng" + (KYNC[x.DvThoiGian] ? " / " + KYNC[x.DvThoiGian] : "") + ")", "<input class='form-control' type='number' min='0' data-o='DonGia' value='" + (x.DonGia || "") + "'>") : "") +
            (!g || thue ? o("Từ ngày", "<input class='form-control' type='date' data-o='TuNgay' value='" + ((g && g.TuNgay) || x.TuNgay || "") + "'>") + o("Đến ngày", "<input class='form-control' type='date' data-o='DenNgay' value='" + ((g && g.DenNgay) || x.DenNgay || "") + "'>") : "") +
            o("Ghi chú", "<input class='form-control' data-o='GhiChu' value='" + E((g && g.GhiChu) || "") + "'>") + "</div>");
        hop(g ? "Đã thực hiện: " + LDN[g.Loai].toLowerCase() : "Đề nghị " + LDN[l].toLowerCase(), $t, g ? "Lưu" : "Lập đề nghị", function ($h) {
            var dl = { Id: dn, DongId: dong, Loai: l, GhiChu: gt($h, "GhiChu") }; ["SoLuong", "BenChoThue", "DonGia", "TuNgay", "DenNgay"].forEach(function (k) { if ($h.find("[data-o='" + k + "']").length) dl[k] = gt($h, k); });
            return gui(g ? "xong" : "denghi", dl);
        });
    };
    SBTSQL.prototype.taiDs = function () {
        if (this.xem === "NHUCAU") return this.taiNhuCau();
        var s = this, $d = $(this.el).find("[data-ds]");
        $d.attr("aria-busy", "true");
        return this.api("ds", this.st).then(function (d) {
            s.ds = d.Ds || []; s.veDs(d);
        }).catch(function (e) { $d.html("<div class='tsq-rong'>" + E(e.message) + "</div>"); }).then(function () { $d.removeAttr("aria-busy"); });
    };
    SBTSQL.prototype.nguoiHtml = function (x) {
        var h = "";
        if (x.NguoiQL) h += "<div class='tsq-ng'><span class='tsq-nhan'>Quản lý</span><b>" + E(x.NguoiQL) + "</b>" + (x.QLDangLam === false ? "<em class='tsq-chip is-bad'>Đã nghỉ</em>" : x.QLDaNhan ? "" : "<em class='tsq-chip is-warn'>Chưa xác nhận nhận</em>") + "</div>";
        else h += "<div class='tsq-ng'><em class='tsq-chip is-warn'>Chưa giao ai quản lý</em></div>";
        if (x.NguoiDung) h += "<div class='tsq-ng'><span class='tsq-nhan'>Đang dùng</span><b>" + E(x.NguoiDung) + "</b>" + (x.NDDangLam === false ? "<em class='tsq-chip is-bad'>Đã nghỉ</em>" : "") + "</div>";
        if (x.ChoNhan) h += "<div class='tsq-ng'><span class='tsq-nhan'>Chờ nhận</span><b>" + E(x.ChoNhan) + "</b><em class='tsq-chip is-warn'>từ " + ngay(x.ChoNhanNgay) + "</em></div>";
        return h;
    };
    SBTSQL.prototype.oDuAn = function (x) {
        var u = maps(x);
        return (x.DuAn ? "<div class='tsq-da'><i class='fas fa-project-diagram' aria-hidden='true'></i>" + E((x.MaDuAn ? x.MaDuAn + " · " : "") + x.DuAn) + "</div>" : "<div class='tsq-mo'>Không ở dự án</div>") +
            (x.NguonViTri ? "<div class='tsq-vt'>" + (u ? "<a href='" + u + "' target='_blank' rel='noopener' title='Mở Google Maps'><i class='fas fa-map-marker-alt' aria-hidden='true'></i>" + E(x.DiaChi || "Google Maps") + "</a>" : E(x.DiaChi || "")) +
                "<em class='tsq-chip'>" + NGUON[x.NguonViTri] + "</em></div>" : "<div class='tsq-vt'><em class='tsq-chip is-warn'>Chưa có vị trí</em></div>");
    };
    SBTSQL.prototype.oMua = function (x) {
        var bh = x.HetBH ? (x.ConBH < 0 ? "<em class='tsq-chip'>Hết BH " + ngay(x.HetBH) + "</em>" : "<em class='tsq-chip " + (x.ConBH <= 30 ? "is-warn" : "is-ok") + "'>BH còn " + x.ConBH + " ngày</em>") : "";
        return "<div>" + (x.NhaCungCap ? E(x.NhaCungCap) : "<span class='tsq-mo'>Chưa rõ nơi mua</span>") + "</div><div class='tsq-phu'>" + (x.NgayMua ? "Mua " + ngay(x.NgayMua) : "") + (x.NguyenGia ? " · " + tien(x.NguyenGia) : "") + "</div>" + bh +
            (x.BaoTriKeTiep ? "<em class='tsq-chip " + (x.BTDenHan ? "is-warn" : "") + "'>Bảo trì " + ngay(x.BaoTriKeTiep) + "</em>" : "") + (x.PhieuMo ? "<em class='tsq-chip is-warn'>" + x.PhieuMo + " phiếu sửa mở</em>" : "");
    };
    SBTSQL.prototype.oXN = function (x) {
        var k = x.KetQuaXN && KQ[x.KetQuaXN];
        return (x.LanXN ? "<div>" + ngay(x.LanXN) + (k ? " <em class='tsq-chip is-" + k[1] + "'>" + k[0] + "</em>" : "") + "</div>" : "<div class='tsq-mo'>Chưa xác nhận lần nào</div>") +
            (x.ChoToiNhan ? "" : x.QuaHanXN ? "<em class='tsq-chip is-bad'>Quá hạn " + x.SoNgayXN + " ngày</em>" : x.DenHanXN ? "<em class='tsq-chip is-warn'>Đến hạn xác nhận</em>" : "");
    };
    SBTSQL.prototype.nutDong = function (x) {
        var n = [], b = function (l, i, t, kieu) { n.push("<button type='button' class='btn btn-light tsq-nut" + (kieu ? " is-" + kieu : "") + "' data-dong-lenh='" + l + "' data-id='" + x.Id + "' title='" + t + "'><i class='fas fa-" + i + "' aria-hidden='true'></i><span>" + t + "</span></button>"); };
        if (x.ChoToiNhan) b("nhan", "check", "Đã nhận", "ok");
        var ql = x.QuanLyTS || this.laQL();
        if (x.CanThuHoi && (x.LaNguoiQL || ql)) b("thuhoi", "undo-alt", "Thu hồi", "bad");
        if (x.LaNguoiGiu && !x.ChoToiNhan) b("xacnhan", "clipboard-check", "Xác nhận", x.DenHanXN ? "warn" : "");
        if (x.LaNguoiQL || ql) { b("bangiao", "hand-holding", "Bàn giao"); if (x.QuanLyTS !== undefined) { b("phanbo", "project-diagram", "Phân bổ dự án"); if (!x.LaNguoiGiu) b("xacnhan", "clipboard-list", "Kiểm kê"); } }
        return "<div class='tsq-nuts'>" + n.join("") + "</div>";
    };
    SBTSQL.prototype.laQL = function () { return !!(this.tong && this.tong.LaQuanLy); };
    // 06/12: danh sách vẽ xong (dữ liệu về sau lần căn khung của layout-2.js) → nhờ layout căn lại để đáy cách chân trang đúng 26px
    SBTSQL.prototype.canLai = function () {
        if (this.toi) return; clearTimeout(this.__can);
        this.__can = setTimeout(function () { $(window).trigger("resize"); }, 120);
    };
    SBTSQL.prototype.veDs = function (d) { var kq = this.veDs0(d); this.canLai(); return kq; };
    SBTSQL.prototype.veDs0 = function (d) {
        var s = this, $d = $(this.el).find("[data-ds]");
        if (!this.ds.length) { $d.html("<div class='tsq-rong'><i class='fas fa-box-open' aria-hidden='true'></i><div>Không có tài sản phù hợp.</div></div>"); $(this.el).find("[data-trang]").empty(); return; }
        var h = "<div class='tsq-bang' role='table'><div class='tsq-r tsq-r--dau' role='row'><label class='tsq-c tsq-c--chon'><input type='checkbox' data-chontat aria-label='Chọn tất cả'></label>" +
            "<div class='tsq-c tsq-c--ts'>Tài sản</div><div class='tsq-c'>Ai quản lý · ai dùng</div><div class='tsq-c'>Dự án · đang ở đâu</div><div class='tsq-c'>Mua · bảo hành · bảo trì</div><div class='tsq-c'>Xác nhận gần nhất</div><div class='tsq-c tsq-c--nut'></div></div>";
        h += this.ds.map(function (x) {
            var canh = x.CanThuHoi ? " is-bad" : x.Mat ? " is-bad" : x.QuaHanXN ? " is-warn" : "";
            return "<div class='tsq-r" + canh + "' role='row' data-mo='" + x.Id + "' tabindex='0'>" +
                "<label class='tsq-c tsq-c--chon'><input type='checkbox' data-chon='" + x.Id + "'" + (s.chon[x.Id] ? " checked" : "") + " aria-label='Chọn'></label>" +
                "<div class='tsq-c tsq-c--ts'><b class='tsq-ten'>" + E(x.Ten) + "</b><div class='tsq-phu'>" + E([x.Ma, x.Loai, x.SoLuong > 1 ? "SL " + so(x.SoLuong) : ""].filter(Boolean).join(" · ")) + "</div>" +
                    (x.CanThuHoi ? "<em class='tsq-chip is-bad'><i class='fas fa-user-times' aria-hidden='true'></i> Cần thu hồi</em>" : "") + (x.Hong ? "<em class='tsq-chip is-warn'>" + E(x.TrangThai && x.TrangThaiId !== 1 ? x.TrangThai : "Hỏng") + "</em>" : "") + (x.Mat ? "<em class='tsq-chip is-bad'>Báo mất / không giữ</em>" : "") + "</div>" +
                "<div class='tsq-c'>" + s.nguoiHtml(x) + "</div><div class='tsq-c'>" + s.oDuAn(x) + "</div><div class='tsq-c'>" + s.oMua(x) + "</div><div class='tsq-c'>" + s.oXN(x) + "</div>" +
                (function (n) { return "<div class='tsq-c tsq-c--nut" + (n.indexOf("<button") < 0 ? " is-trong" : "") + "'>" + n + "</div>"; })(s.nutDong(x)) + "</div>";
        }).join("") + "</div>";
        $d.html(h);
        var tong = d.Tong || 0, soTrang = Math.max(1, Math.ceil(tong / this.st.SoDong)), t = this.st.Trang, p = [];
        for (var i = Math.max(1, t - 2); i <= Math.min(soTrang, t + 2); i++) p.push("<button type='button' data-trangso='" + i + "' aria-current='" + (i === t) + "'>" + i + "</button>");
        $(this.el).find("[data-trang]").html("<span>" + so(tong) + " tài sản</span>" + (soTrang > 1 ? (t > 1 ? "<button type='button' data-trangso='" + (t - 1) + "' aria-label='Trang trước'>‹</button>" : "") + p.join("") + (t < soTrang ? "<button type='button' data-trangso='" + (t + 1) + "' aria-label='Trang sau'>›</button>" : "") : ""));
        this.veHang();
    };
    SBTSQL.prototype.veHang = function () {
        var ds = Object.keys(this.chon).map(function (k) { return this.chon[k]; }, this), $h = $(this.el).find("[data-hang]");
        if (!ds.length) { $h.prop("hidden", true).empty(); return; }
        var ql = this.laQL(), dsQL = ds.every(function (x) { return x.LaNguoiQL; }), giu = ds.every(function (x) { return x.LaNguoiGiu; }), nhan = ds.some(function (x) { return x.ChoToiNhan; });
        var n = function (l, i, t) { return "<button type='button' class='btn btn-light' data-hang-lenh='" + l + "'><i class='fas fa-" + i + "' aria-hidden='true'></i><span>" + t + "</span></button>"; };
        $h.prop("hidden", false).html("<span class='tsq-hang__so'>Đã chọn <b>" + ds.length + "</b></span>" +
            (nhan ? n("nhan", "check", "Đã nhận") : "") + (giu || ql ? n("xacnhan", giu ? "clipboard-check" : "clipboard-list", giu ? "Xác nhận" : "Kiểm kê") : "") +
            (ql || dsQL ? n("bangiao", "hand-holding", "Bàn giao") + n("thuhoi", "undo-alt", "Thu hồi") + n("phanbo", "project-diagram", "Phân bổ dự án") + n("nhac", "bell", "Nhắc xác nhận") : "") +
            (ql ? n("muabh", "file-invoice", "Mua / bảo hành") : "") +
            (ql || dsQL ? n("intem", "qrcode", "In tem QR") : "") + (ql || dsQL || giu ? n("bienban", "file-signature", "In biên bản") : "") +
            "<button type='button' class='btn btn-light' data-bochon><i class='fas fa-times' aria-hidden='true'></i><span>Bỏ chọn</span></button>");
    };

    /* 06/12: BIÊN BẢN BÀN GIAO / THU HỒI tài sản (in A4, hai bên ký) — mở cửa sổ in NGAY khi bấm (tránh chặn cửa sổ bật lên), điền sau khi lưu xong.
       o = { loai: "GIAO" | "THUHOI" | "HIENTRANG", ds, benGiao, benNhan, ghiChu, tinhTrang } */
    function moCuaSoIn() { var cs = w.open("", "_blank"); if (cs) cs.document.write("<p style='font:14px sans-serif;padding:24px'>Đang chuẩn bị biên bản…</p>"); return cs; }
    function inBienBan(cs, o) {
        if (!cs || cs.closed) return bao("Trình duyệt chặn cửa sổ in — cho phép cửa sổ bật lên rồi bấm lại.", true);
        var d = new Date(), tieu = o.loai === "THUHOI" ? "BIÊN BẢN THU HỒI TÀI SẢN" : o.loai === "HIENTRANG" ? "BIÊN BẢN XÁC NHẬN TÀI SẢN ĐANG GIỮ" : "BIÊN BẢN BÀN GIAO TÀI SẢN";
        var ben = function (nhan, ten) { return "<tr><td style='width:34%'><b>" + nhan + ":</b></td><td>" + (ten ? E(ten) : "…………………………………………") + "</td></tr><tr><td>Chức vụ / bộ phận:</td><td>…………………………………………</td></tr>"; };
        var tong = 0, dong = o.ds.map(function (x, i) { tong += +x.SoLuong || 1;
            return "<tr><td class='c'>" + (i + 1) + "</td><td>" + E(x.Ma || "") + "</td><td>" + E(x.Ten || "") + "</td><td>" + E(x.Loai || "") + "</td><td class='c'>" + (x.SoLuong || 1) + "</td><td>" + E(o.tinhTrang || x.TrangThai || "") + "</td><td>" + E([x.MaDuAn, x.DuAn].filter(Boolean).join(" · ")) + "</td></tr>"; }).join("");
        var nhanA = o.loai === "THUHOI" ? "Bên giao lại (người đang giữ)" : o.loai === "HIENTRANG" ? "Người quản lý / kiểm tra" : "Bên giao", nhanB = o.loai === "THUHOI" ? "Bên nhận lại (thu hồi)" : o.loai === "HIENTRANG" ? "Người đang giữ" : "Bên nhận";
        cs.document.open();
        cs.document.write("<!DOCTYPE html><html lang='vi'><head><meta charset='utf-8'><title>" + tieu + "</title><style>@page{size:A4;margin:14mm}body{font:13px/1.5 'Times New Roman',serif;color:#000}" +
            ".qh{display:flex;justify-content:space-between;text-align:center;font-size:12.5px}.qh b{display:block}h1{text-align:center;font-size:18px;margin:18px 0 2px}.ngay{text-align:center;font-style:italic;margin-bottom:12px}" +
            "table{width:100%;border-collapse:collapse}.ben td{padding:2px 4px;vertical-align:top}.ds th,.ds td{border:1px solid #000;padding:4px 6px;vertical-align:top}.ds th{background:#eee}.c{text-align:center}" +
            ".ky{display:flex;justify-content:space-around;text-align:center;margin-top:22px}.ky div{width:42%}.ky i{display:block;font-size:12px}.ky .t{height:80px}</style></head><body>" +
            "<div class='qh'><div><b>ĐƠN VỊ: ……………………</b>Số: ……/BB-TS</div><div><b>CỘNG HOÀ XÃ HỘI CHỦ NGHĨA VIỆT NAM</b><u>Độc lập – Tự do – Hạnh phúc</u></div></div>" +
            "<h1>" + tieu + "</h1><div class='ngay'>Hôm nay, ngày " + d.getDate() + " tháng " + (d.getMonth() + 1) + " năm " + d.getFullYear() + ", tại ……………………………</div>" +
            "<p><b>Chúng tôi gồm:</b></p><table class='ben'>" + ben(nhanA, o.benGiao) + ben(nhanB, o.benNhan) + "</table>" +
            "<p style='margin-top:10px'><b>Cùng " + (o.loai === "HIENTRANG" ? "xác nhận hiện trạng" : o.loai === "THUHOI" ? "tiến hành thu hồi" : "tiến hành bàn giao") + " các tài sản sau (" + o.ds.length + " tài sản, tổng số lượng " + tong + "):</b></p>" +
            "<table class='ds'><thead><tr><th style='width:32px'>STT</th><th>Mã</th><th>Tên tài sản</th><th>Loại</th><th style='width:40px'>SL</th><th>Tình trạng</th><th>Dự án</th></tr></thead><tbody>" + dong + "</tbody></table>" +
            "<p style='margin-top:10px'><b>Ghi chú:</b> " + (o.ghiChu ? E(o.ghiChu) : "………………………………………………………………………………………………") + "</p>" +
            "<p>Biên bản lập thành 02 bản, mỗi bên giữ 01 bản có giá trị như nhau. " + (o.loai === "GIAO" ? "Bên nhận chịu trách nhiệm bảo quản, sử dụng đúng mục đích và hoàn trả khi được yêu cầu hoặc khi nghỉ việc." : "") + "</p>" +
            "<div class='ky'><div><b>" + nhanA.toUpperCase() + "</b><i>(Ký, ghi rõ họ tên)</i><div class='t'></div>" + E(o.benGiao || "") + "</div><div><b>" + nhanB.toUpperCase() + "</b><i>(Ký, ghi rõ họ tên)</i><div class='t'></div>" + E(o.benNhan || "") + "</div></div>" +
            "<p style='font-size:11px;color:var(--color-label, #555);margin-top:24px'>In từ SmartBee lúc " + d.toLocaleString("vi-VN") + " — đối chiếu lịch sử giao nhận trong hồ sơ tài sản.</p></body></html>");
        cs.document.close();
        setTimeout(function () { try { cs.focus(); cs.print(); } catch (e) { } }, 400);
    }
    function nguoiChung(ds, k) { var v = ds[0] && ds[0][k]; return v && ds.every(function (x) { return x[k] === v; }) ? v : ""; }

    /* ---------------- hộp thoại dùng chung (có nút ✕, Esc, bấm nền) ---------------- */
    function hop(tieuDe, than, nutChinh, khiLuu) {
        var $h = $("<div class='tsq-hop' role='dialog' aria-modal='true'><div class='tsq-hop__khung'><div class='tsq-hop__dau'><strong></strong><button type='button' class='tsq-hop__dong' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div>" +
            "<div class='tsq-hop__than'></div><div class='tsq-hop__chan'><button type='button' class='btn btn-light' data-huy>Huỷ</button><button type='button' class='btn btn-primary' data-luu></button></div></div></div>");
        $h.find(".tsq-hop__dau strong").text(tieuDe); $h.find(".tsq-hop__than").append(than); $h.find("[data-luu]").text(nutChinh);
        var dong = function () { $(document).off("keydown.tsqhop"); $h.remove(); };
        $h.on("click", function (e) { if (e.target === $h[0]) dong(); });
        $h.find(".tsq-hop__dong,[data-huy]").on("click", dong);
        $(document).on("keydown.tsqhop", function (e) { if (e.key === "Escape") { e.stopPropagation(); dong(); } });
        $h.find("[data-luu]").on("click", function () {
            var b = this; b.disabled = true;
            Promise.resolve(khiLuu($h)).then(function (ok) { if (ok !== false) dong(); else b.disabled = false; }).catch(function (e) { bao(e.message, true); b.disabled = false; });
        });
        $("body").append($h); setTimeout(function () { $h.find("input,select,textarea").first().trigger("focus"); }, 30);
        return $h;
    }
    function dsTen(ds) { return "<div class='tsq-hop__ts'>" + ds.slice(0, 6).map(function (x) { return "<span>" + E(x.Ten) + (x.Ma ? " <small>" + E(x.Ma) + "</small>" : "") + "</span>"; }).join("") + (ds.length > 6 ? "<span>+" + (ds.length - 6) + " tài sản</span>" : "") + "</div>"; }
    /* ô chọn có tìm (nhân sự / dự án) */
    SBTSQL.prototype.oChon = function (lenh, nhan, tuyChon) {
        var s = this, $o = $("<div class='tsq-chon'><input type='search' class='form-control' placeholder='" + nhan + "' autocomplete='off'><div class='tsq-chon__ds' role='listbox'></div></div>"), hen, gt = null;
        function tai(q) {
            s.api(lenh, { Tim: q }).then(function (ds) {
                ds = ds || [];
                $o.find(".tsq-chon__ds").html((tuyChon || "") + ds.map(function (x) {
                    return "<button type='button' role='option' data-v='" + x.Id + "' aria-selected='" + (gt === x.Id) + "'><b>" + E(x.HoTen || x.TenDuAn) + "</b><small>" + E(x.HoTen ? [x.MaNhanSu, x.PhongBan, x.CungPhong ? "cùng phòng" : ""].filter(Boolean).join(" · ") : [x.MaDuAn, x.CoViTri ? "có vị trí triển khai" : "chưa có vị trí"].join(" · ")) + "</small></button>";
                }).join("") || "<span class='tsq-mo'>Không tìm thấy.</span>");
            }).catch(function (e) { $o.find(".tsq-chon__ds").html("<span class='tsq-mo'>" + E(e.message) + "</span>"); });
        }
        $o.on("input", "input", function () { clearTimeout(hen); var v = this.value; hen = setTimeout(function () { tai(v.trim()); }, 250); });
        $o.on("click", "[data-v]", function () { gt = this.getAttribute("data-v"); $o.find("[data-v]").attr("aria-selected", false); this.setAttribute("aria-selected", true); $o.data("ten", $(this).find("b").text()); });
        $o.data("gt", function () { return gt; });
        tai("");
        return $o;
    };
    SBTSQL.prototype.xong = function (m) { bao(m); this.chon = {}; this.taiTong(); this.taiDs(); if (this.hsId && (w.SBNganKeo ? SBNganKeo.dangMo() : $(".tsq-ngan").length)) this.moHoSo(this.hsId); };
    /* ngăn kéo phải riêng khi trang chưa nạp SBNganKeo (sb-khung.js): nút ✕, Esc, bấm nền */
    function ngan(tieuDe) {
        var $n = $(".tsq-ngan");
        if (!$n.length) {
            $n = $("<div class='tsq-ngan' role='dialog' aria-modal='true'><div class='tsq-ngan__nen'></div><aside class='tsq-ngan__khung'><div class='tsq-hop__dau'><strong></strong><button type='button' class='tsq-hop__dong' aria-label='Đóng' title='Đóng (Esc)'><i class='fas fa-times' aria-hidden='true'></i></button></div><div class='tsq-ngan__than'></div></aside></div>");
            var dong = function () { $(document).off("keydown.tsqngan"); $n.remove(); };
            $n.on("click", ".tsq-ngan__nen,.tsq-hop__dong", dong);
            $(document).on("keydown.tsqngan", function (e) { if (e.key === "Escape" && !$(".tsq-hop").length) dong(); });
            $("body").append($n);
        }
        $n.find(".tsq-hop__dau strong").text(tieuDe);
        setTimeout(function () { $n.find(".tsq-hop__dong").trigger("focus"); }, 0);
        return $n.find(".tsq-ngan__than")[0];
    }

    SBTSQL.prototype.lenh = function (l, ds) {
        var s = this, ids = ds.map(function (x) { return x.Id; });
        if (!ds.length) return;
        /* 09/12: IN TEM QR — QR trỏ URL TĨNH /assets/scan/<QrToken> (token RIÊNG, ngẫu nhiên, đổi/thu hồi được; KHÔNG dùng MaTaiSan); khổ 70×32 mm.
           Lấy QrToken theo lô qua lệnh qr-ma (grid không mang token). Trang quét công khai xem cơ bản; thao tác cần đăng nhập + quyền. */
        if (l === "intem") {
            if (!$.fn.kendoQRCode) { bao("Trang này chưa nạp được bộ tạo mã QR.", true); return; }
            var cs = w.open("", "_blank");
            if (!cs) { bao("Trình duyệt đang chặn cửa sổ in — cho phép cửa sổ bật lên rồi thử lại.", true); return; }
            cs.document.write("<p style='font:14px Arial;padding:16px'>Đang tạo " + ds.length + " tem…</p>");
            s.api("qr-ma", { Ids: ids.join(",") }).then(function (mm) {
                var tok = {}; (mm || []).forEach(function (m) { tok[String(m.Id).toLowerCase()] = m.QrToken; });
                $.when.apply($, ds.map(function (x) {
                    var qt = tok[String(x.TaiSanId || x.Id).toLowerCase()] || "";
                    var urlTem = location.origin + "/assets/scan/" + encodeURIComponent(qt || x.Ma || x.MaTaiSan || (x.TaiSanId || x.Id));
                    var $q = $("<div>").css({ position: "absolute", left: -9999 }).appendTo(document.body)
                        .kendoQRCode({ value: urlTem, size: 150, errorCorrection: "M", renderAs: "svg" });
                    return $q.data("kendoQRCode").exportImage({ width: 300, height: 300 }).always(function () { $q.remove(); });
                })).done(function () {
                    var anh = ds.length === 1 ? [arguments[0]] : arguments;
                    var h = ds.map(function (x, i) {
                        var ngay = (x.NgayMua || x.NgayViTri || ""); ngay = ngay ? String(ngay).slice(0, 10).split("-").reverse().join("/") : "";
                        return "<div class='t'><img src='" + anh[i] + "' alt=''><div><b>" + E(x.Ten || "Tài sản") + "</b><span>" + E([x.Ma, x.Loai].filter(Boolean).join(" · ")) + "</span><span>QL: " + E(x.NguoiQL || x.PhongBan || "—") + "</span>" +
                            (ngay ? "<span>Ngày: " + E(ngay) + "</span>" : "") + "<i>Quét để điều chuyển / kiểm kê</i></div></div>";
                    }).join("");
                    cs.document.open();
                    cs.document.write("<!doctype html><html lang='vi'><head><meta charset='utf-8'><title>Tem tài sản (" + ds.length + ")</title><style>@page{margin:8mm}body{margin:0;font:11px/1.35 Arial,sans-serif;display:grid;grid-template-columns:repeat(auto-fill,minmax(70mm,1fr));gap:4mm}" +
                        ".t{display:flex;gap:3mm;align-items:center;border:.3mm solid #999;border-radius:2mm;padding:2mm;break-inside:avoid;height:32mm;box-sizing:border-box;overflow:hidden}.t img{width:27mm;height:27mm;flex:none}" +
                        ".t b,.t span,.t i{display:block;overflow:hidden;text-overflow:ellipsis;max-height:2.7em}.t b{font-size:12px}.t i{font-weight:bold;color:var(--primary-color, #2b4a93)}</style></head><body>" + h + "</body></html>");
                    cs.document.close();
                    setTimeout(function () { try { cs.focus(); cs.print(); } catch (e) { } }, 600);
                }).fail(function () { cs.close(); bao("Không tạo được mã QR.", true); });
            }, function (e) { cs.close(); bao((e && e.message) || "Không lấy được mã QR tài sản.", true); });
            return;
        }
        /* 06/12: HỒ SƠ MUA / BẢO HÀNH HÀNG LOẠT — tài sản mua cùng đợt (cùng nơi mua, hoá đơn, ngày, bảo hành) điền MỘT LẦN.
           Chỉ ô có nhập mới ghi; ô để trống giữ số cũ từng tài sản (đọc hồ sơ từng cái rồi ghép) — mỗi tài sản một dòng lịch sử, phục hồi được. Lệnh sẵn có hoso / hoso-luu. */
        if (l === "muabh") {
            var o2 = function (k, nhan, kieu, ph) { return "<div><label class='tsq-nhan2'>" + nhan + "</label><input class='form-control' data-f='" + k + "' type='" + (kieu || "text") + "'" + (ph ? " placeholder='" + ph + "'" : "") + "></div>"; };
            var $m = $("<div class='tsq-form'>" + dsTen(ds) + "<p class='tsq-goiy'>Chỉ ô có nhập mới được ghi; ô để trống giữ thông tin cũ của từng tài sản. Mỗi tài sản lưu một dòng lịch sử, phục hồi được trong hồ sơ tài sản.</p>" +
                o2("NhaCungCap", "Nơi mua (nhà cung cấp)") + "<div class='tsq-form__2'>" + o2("NgayMua", "Ngày mua", "date") + o2("SoHoaDon", "Số hoá đơn") + "</div>" +
                "<div class='tsq-form__2'>" + o2("ThangBaoHanh", "Bảo hành (tháng)", "number", "vd 12") + o2("NgayHetBaoHanh", "Hết bảo hành", "date", "") + "</div>" +
                "<div class='tsq-form__2'>" + o2("NoiBaoHanh", "Nơi bảo hành") + o2("LienHeBaoHanh", "Liên hệ bảo hành", "text", "SĐT, người liên hệ") + "</div>" +
                "<p class='tsq-goiy' data-tienDo hidden></p></div>");
            hop("Mua / bảo hành — " + ds.length + " tài sản", $m, "Lưu cho " + ds.length + " tài sản", function ($h) {
                var moi = {}; $h.find("[data-f]").each(function () { var v = this.value.trim(); if (v) moi[this.getAttribute("data-f")] = v; });
                if (!Object.keys(moi).length) { bao("Chưa nhập ô nào.", true); return false; }
                if (+moi.ThangBaoHanh < 0) { bao("Số tháng bảo hành không hợp lệ.", true); return false; }
                var $td = $h.find("[data-tienDo]").prop("hidden", false), xong = 0, loi = [], i = 0;
                $h.find("input").prop("disabled", true);
                function mot(x) {
                    var id = x.TaiSanId || x.Id;
                    return s.api("hoso", { Id: id }).then(function (d) {
                        var hs = d.HoSo || {}, t = d.Ts || {}, g = {}, K = ["NhaCungCap", "SoHoaDon", "NgayMua", "ThangBaoHanh", "NgayHetBaoHanh", "NoiBaoHanh", "LienHeBaoHanh", "GhiChu"];
                        K.forEach(function (k) { var v = hs[k]; g[k] = v == null ? "" : String(v).slice(0, /^Ngay/.test(k) ? 10 : 1000); });
                        if (!g.NgayMua && t.NgayMua) g.NgayMua = String(t.NgayMua).slice(0, 10);
                        if (!g.NhaCungCap && t.NhaCungCap) g.NhaCungCap = t.NhaCungCap;
                        $.extend(g, moi);
                        if ((moi.ThangBaoHanh || moi.NgayMua) && !moi.NgayHetBaoHanh && +g.ThangBaoHanh > 0) g.NgayHetBaoHanh = "";   // tính lại từ ngày mua + số tháng (SP tự tính)
                        return s.api("hoso-luu", $.extend(g, { TaiSanId: id, LyDo: "Cập nhật mua / bảo hành hàng loạt (" + ds.length + " tài sản)" }));
                    }).then(function () { xong++; }, function (e) { loi.push((x.Ten || x.Ma || "") + ": " + e.message); });
                }
                function tiep() {
                    $td.text("Đang lưu " + (xong + loi.length) + " / " + ds.length + "…");
                    if (i >= ds.length) return Promise.resolve();
                    return mot(ds[i++]).then(tiep);
                }
                return tiep().then(function () {
                    if (loi.length) { $td.html("Đã lưu <b>" + xong + "</b>, lỗi <b>" + loi.length + "</b>:<br>" + loi.slice(0, 5).map(E).join("<br>")); $h.find("input").prop("disabled", false); if (xong) { s.taiTong(); s.taiDs(); } return false; }
                    s.xong("Đã lưu mua / bảo hành cho " + xong + " tài sản (có lịch sử từng tài sản).");
                });
            });
            return;
        }
        if (l === "nhan") {
            var $t = $("<div><p>Bạn xác nhận <b>đã nhận đủ, đúng tình trạng</b> các tài sản sau?</p>" + dsTen(ds) + "<label class='tsq-nhan2'>Ghi chú (nếu có)</label><textarea class='form-control' rows='2' data-gc></textarea>" +
                "<label class='tsq-kiem'><input type='checkbox' data-tuchoi> Không nhận (trả lại người giao)</label></div>");
            hop("Xác nhận đã nhận tài sản", $t, "Đã nhận", function ($h) {
                var tc = $h.find("[data-tuchoi]").prop("checked"), gc = $h.find("[data-gc]").val().trim();
                if (tc && !gc) { bao("Ghi lý do không nhận.", true); return false; }
                return s.api("nhan", { TaiSanIds: ids, DongY: !tc, GhiChu: gc }).then(function (r) { s.xong(tc ? "Đã từ chối nhận " + r.So + " tài sản." : "Đã nhận " + ds.length + " tài sản."); });
            });
            return;
        }
        if (l === "bienban") {   // 06/12: in biên bản bất kỳ lúc nào — xác nhận hiện trạng tài sản đang giữ (vd kiểm kê, bàn giao đã làm trên hệ thống từ trước)
            var cs0 = moCuaSoIn(); inBienBan(cs0, { loai: "HIENTRANG", ds: ds, benGiao: (s.tong && s.tong.MeTen) || "", benNhan: nguoiChung(ds, "NguoiGiu") }); return;
        }
        if (l === "bangiao") {
            var ql = s.laQL();
            var $b = $("<div>" + dsTen(ds) + (ql ? "<div class='tsq-gat tsq-gat--day' role='group'><button type='button' data-kieu='SUDUNG' aria-pressed='true'>Giao nhân viên sử dụng</button><button type='button' data-kieu='QUANLY' aria-pressed='false'>Giao quyền quản lý</button></div>" : "") +
                "<p class='tsq-goiy' data-goiy>Người quản lý vẫn chịu trách nhiệm; nhân viên phải bấm «Đã nhận». Nhân viên nghỉ việc → hệ thống nhắc thu hồi.</p><label class='tsq-nhan2'>Người nhận</label></div>");
            var $c = s.oChon("chon-ns", "Tìm tên, mã nhân viên, phòng ban…"); $b.append($c).append("<label class='tsq-nhan2'>Ghi chú bàn giao (tình trạng, phụ kiện kèm theo)</label><textarea class='form-control' rows='2' data-gc></textarea>" +
                "<label class='tsq-kiem'><input type='checkbox' data-inbb checked> In biên bản bàn giao (2 bên ký) sau khi lưu</label>");
            $b.on("click", "[data-kieu]", function () { $b.find("[data-kieu]").attr("aria-pressed", false); this.setAttribute("aria-pressed", true);
                $b.find("[data-goiy]").text(this.getAttribute("data-kieu") === "QUANLY" ? "Người nhận trở thành người quản lý (vd trưởng phòng) — được bàn giao tiếp cho nhân viên, chịu trách nhiệm tài sản." : "Người quản lý vẫn chịu trách nhiệm; nhân viên phải bấm «Đã nhận». Nhân viên nghỉ việc → hệ thống nhắc thu hồi."); });
            hop("Bàn giao " + ds.length + " tài sản", $b, "Bàn giao", function ($h) {
                var nhan = $c.data("gt")(); if (!nhan) { bao("Chọn người nhận.", true); return false; }
                var kieu = $h.find("[data-kieu][aria-pressed='true']").attr("data-kieu") || "SUDUNG";
                var cs = $h.find("[data-inbb]").prop("checked") ? moCuaSoIn() : null, gc = $h.find("[data-gc]").val().trim();
                return s.api("bangiao", { TaiSanIds: ids, NguoiNhanId: nhan, Kieu: kieu, GhiChu: gc })
                    .then(function (r) { s.xong("Đã bàn giao " + r.So + " tài sản cho " + ($c.data("ten") || "người nhận") + " — chờ người nhận xác nhận.");
                        if (cs) inBienBan(cs, { loai: "GIAO", ds: ds, benGiao: (s.tong && s.tong.MeTen) || "", benNhan: $c.data("ten") || "", ghiChu: gc }); },
                          function (e) { if (cs) cs.close(); throw e; });
            });
            return;
        }
        if (l === "thuhoi") {
            var $r = $("<div>" + dsTen(ds) + "<label class='tsq-nhan2'>Tình trạng khi thu hồi</label><div class='tsq-gat tsq-gat--day' role='group'>" +
                ["TOT", "HONG", "MAT"].map(function (k, i) { return "<button type='button' data-kq='" + k + "' aria-pressed='" + (i === 0) + "'>" + KQ[k][0] + "</button>"; }).join("") + "</div>" +
                "<label class='tsq-nhan2'>Ghi chú</label><textarea class='form-control' rows='2' data-gc placeholder='vd: thu về kho, đủ sạc…'></textarea>" +
                "<label class='tsq-kiem'><input type='checkbox' data-inbb checked> In biên bản thu hồi (2 bên ký) sau khi lưu</label></div>");
            var $g = null;
            if (s.laQL()) { $r.append("<label class='tsq-kiem'><input type='checkbox' data-giaolai> Giao lại quyền quản lý cho người khác</label>"); $g = s.oChon("chon-ns", "Người quản lý mới…"); $g.hide(); $r.append($g); $r.on("change", "[data-giaolai]", function () { $g.toggle(this.checked); }); }
            $r.on("click", "[data-kq]", function () { $r.find("[data-kq]").attr("aria-pressed", false); this.setAttribute("aria-pressed", true); });
            hop("Thu hồi " + ds.length + " tài sản", $r, "Thu hồi", function ($h) {
                var kq = $h.find("[data-kq][aria-pressed='true']").attr("data-kq"), gc = $h.find("[data-gc]").val().trim(), ng = $g && $h.find("[data-giaolai]").prop("checked") ? $g.data("gt")() : null;
                if (kq !== "TOT" && !gc) { bao("Tài sản hỏng / mất: ghi rõ lý do.", true); return false; }
                if ($g && $h.find("[data-giaolai]").prop("checked") && !ng) { bao("Chọn người quản lý mới.", true); return false; }
                var cs = $h.find("[data-inbb]").prop("checked") ? moCuaSoIn() : null;
                return s.api("thuhoi", { TaiSanIds: ids, KetQua: kq, GhiChu: gc, NguoiNhanId: ng }).then(function () { s.xong("Đã thu hồi " + ds.length + " tài sản.");
                    if (cs) inBienBan(cs, { loai: "THUHOI", ds: ds, benGiao: nguoiChung(ds, "NguoiGiu"), benNhan: (s.tong && s.tong.MeTen) || "", ghiChu: gc, tinhTrang: KQ[kq][0] }); },
                    function (e) { if (cs) cs.close(); throw e; });
            });
            return;
        }
        if (l === "phanbo") {
            var $p = $("<div>" + dsTen(ds) + "<p class='tsq-goiy'>Vị trí tài sản tự lấy theo vị trí triển khai dự án (cập nhật lại được ở hồ sơ tài sản). «Về công ty» → vị trí công ty.</p><label class='tsq-nhan2'>Dự án</label></div>");
            var $da = s.oChon("chon-duan", "Tìm mã, tên dự án…", "<button type='button' role='option' data-v='CONGTY' aria-selected='false'><b>Về công ty</b><small>không thuộc dự án nào</small></button>");
            $p.append($da);
            hop("Phân bổ " + ds.length + " tài sản cho dự án", $p, "Phân bổ", function () {
                var v = $da.data("gt")(); if (!v) { bao("Chọn dự án.", true); return false; }
                return s.api("phanbo-duan", { TaiSanIds: ids, DuAnId: v === "CONGTY" ? null : v }).then(function (r) { s.xong("Đã phân bổ " + r.So + " tài sản."); });
            });
            return;
        }
        if (l === "nhac") {
            return s.api("nhac", { TaiSanIds: ids }).then(function (r) { bao("Đã gửi nhắc xác nhận tới " + r.So + " người giữ."); }).catch(function (e) { bao(e.message, true); });
        }
        if (l === "xacnhan") {
            var giu = ds.every(function (x) { return x.LaNguoiGiu; });
            var $x = $("<div><p class='tsq-goiy'>" + (giu ? "Xác nhận tài sản bạn đang giữ: còn không, tình trạng, đang ở đâu. Hỏng / mất phải ghi lý do — quản lý tài sản nhận thông báo ngay." : "Kiểm kê: ghi nhận tình trạng thực tế khi kiểm.") + "</p>" +
                "<button type='button' class='btn btn-light tsq-gps' data-gps><i class='fas fa-location-arrow' aria-hidden='true'></i><span>Lấy vị trí hiện tại cho tất cả</span></button><div class='tsq-xn'></div></div>");
            ds.forEach(function (x) {
                $x.find(".tsq-xn").append("<div class='tsq-xn__d' data-id='" + x.Id + "'><b>" + E(x.Ten) + "</b><small>" + E(x.Ma || "") + "</small>" +
                    "<div class='tsq-gat' role='group'>" + ["TOT", "HONG", "MAT", "KHONGGIU"].map(function (k, i) { return "<button type='button' data-kq='" + k + "' aria-pressed='" + (i === 0) + "'>" + KQ[k][0] + "</button>"; }).join("") + "</div>" +
                    "<input type='text' class='form-control' data-gc placeholder='Ghi chú / lý do (bắt buộc nếu hỏng, mất)'><input type='text' class='form-control' data-dc placeholder='Đang ở đâu (trống = giữ nguyên)' title='Địa chỉ hiện tại của tài sản — để trống nếu không đổi'><input type='hidden' data-lat><input type='hidden' data-lon></div>");
            });
            if (ds.length > 5) { $x.find(".tsq-xn").addClass("tsq-xn--gon"); $x.find(".tsq-xn__d").attr("data-tot", ""); $x.find(".tsq-goiy").append(" <b>Mặc định tất cả «" + KQ.TOT[0] + "»</b> — chỉ bấm vào tài sản có vấn đề."); }
            $x.on("click", "[data-kq]", function () { $(this).siblings().attr("aria-pressed", false); this.setAttribute("aria-pressed", true); $(this).closest(".tsq-xn__d").attr("data-tot", this.getAttribute("data-kq") === "TOT" ? "" : null); });
            $x.on("click", "[data-gps]", function () {
                var b = this; if (!navigator.geolocation) { bao("Trình duyệt không lấy được vị trí.", true); return; }
                b.disabled = true;
                navigator.geolocation.getCurrentPosition(function (p) {
                    $x.find("[data-lat]").val(p.coords.latitude.toFixed(6)); $x.find("[data-lon]").val(p.coords.longitude.toFixed(6));
                    $x.find("[data-dc]").each(function () { if (!this.value) this.value = "GPS " + p.coords.latitude.toFixed(5) + ", " + p.coords.longitude.toFixed(5); });
                    b.disabled = false; bao("Đã lấy vị trí hiện tại.");
                }, function () { b.disabled = false; bao("Không lấy được vị trí (chưa cho phép định vị).", true); }, { enableHighAccuracy: true, timeout: 8000 });
            });
            hop((giu ? "Xác nhận " : "Kiểm kê ") + ds.length + " tài sản", $x, giu ? "Gửi xác nhận" : "Lưu kiểm kê", function ($h) {
                var dl = [], thieu = false;
                $h.find(".tsq-xn__d").each(function () {
                    var $d = $(this), kq = $d.find("[data-kq][aria-pressed='true']").attr("data-kq"), gc = $d.find("[data-gc]").val().trim();
                    if (kq !== "TOT" && !gc) thieu = true;
                    dl.push({ TaiSanId: $d.attr("data-id"), KetQua: kq, GhiChu: gc, DiaChi: $d.find("[data-dc]").val().trim(), Lat: $d.find("[data-lat]").val() || null, Lon: $d.find("[data-lon]").val() || null });
                });
                if (thieu) { bao("Tài sản hỏng / mất / không còn giữ: ghi rõ lý do.", true); return false; }
                return s.api("xacnhan", { Ds: dl }).then(function (r) { s.xong("Đã ghi nhận " + r.So + " tài sản."); });
            });
        }
    };

    /* ---------------- hồ sơ 360° (ngăn kéo phải) ---------------- */
    SBTSQL.prototype.moHoSo = function (id) {
        var s = this; this.hsId = id;
        var than = w.SBNganKeo ? SBNganKeo.mo({ tieuDe: "Hồ sơ tài sản", rong: 720 }) : ngan("Hồ sơ tài sản");
        than.innerHTML = "<div class='tsq-rong'>Đang tải…</div>";
        this.api("hoso", { Id: id }).then(function (d) { s.veHoSo(than, d); }).catch(function (e) { than.innerHTML = "<div class='tsq-rong'>" + E(e.message) + "</div>"; });
    };
    SBTSQL.prototype.veHoSo = function (than, d) {
        var s = this, t = d.Ts || {}, q = d.Quyen || {}, hs = d.HoSo || {}, x = $.extend({}, t, { Id: t.TaiSanId, LaNguoiQL: q.LaNguoiQL, LaNguoiGiu: q.LaNguoiGiu, ChoToiNhan: q.ChoToiNhan, QuanLyTS: !!q.QuanLyTS });
        var muc = function (icon, ten, noi, them) { return "<section class='tsq-hs__muc'><h3><i class='fas fa-" + icon + "' aria-hidden='true'></i>" + ten + (them || "") + "</h3>" + noi + "</section>"; };
        var dong = function (k, v) { return v ? "<div class='tsq-hs__dong'><span>" + k + "</span><b>" + v + "</b></div>" : ""; };
        var u = maps(t);
        var h = "<div class='tsq-hs'>" +
            "<div class='tsq-hs__dau'><div><b class='tsq-hs__ten'>" + E(t.Ten) + "</b><div class='tsq-phu'>" + E([t.Ma, t.Loai, t.SoLuong > 1 ? "SL " + so(t.SoLuong) : "", t.TrangThai].filter(Boolean).join(" · ")) + "</div></div>" +
            (t.CanThuHoi ? "<em class='tsq-chip is-bad'>Cần thu hồi — người giữ đã nghỉ</em>" : "") + (t.QuaHanXN ? "<em class='tsq-chip is-bad'>Quá hạn xác nhận " + t.SoNgayXN + " ngày</em>" : "") + (t.Mat ? "<em class='tsq-chip is-bad'>Báo mất / không giữ</em>" : "") + "</div>" +
            this.nutDong(x).replace("tsq-nuts", "tsq-nuts tsq-nuts--hs") +
            muc("user-shield", "Ai chịu trách nhiệm", this.nguoiHtml(t) + dong("Phòng ban", E(t.PhongBan)) + dong("Ngày giao quản lý", ngay(t.NgayDuocGiao))) +
            muc("map-marked-alt", "Đang ở đâu · dự án nào",
                dong("Dự án", t.DuAn ? E((t.MaDuAn ? t.MaDuAn + " · " : "") + t.DuAn) + " <small>từ " + ngay(t.NgayVaoDuAn) + "</small>" : "<span class='tsq-mo'>Không ở dự án (tại công ty)</span>") +
                dong("Vị trí", t.NguonViTri ? (u ? "<a href='" + u + "' target='_blank' rel='noopener'>" + E(t.DiaChi || "Mở Google Maps") + "</a>" : E(t.DiaChi)) + " <em class='tsq-chip'>" + NGUON[t.NguonViTri] + "</em>" : "<em class='tsq-chip is-warn'>Chưa có vị trí</em>") +
                "<p class='tsq-goiy'>Mặc định theo vị trí triển khai dự án; không thuộc dự án → vị trí công ty. Người giữ khai vị trí khi xác nhận, hoặc sửa trực tiếp ở danh sách tài sản.</p>" +
                ((d.DuAnLs || []).length ? "<details><summary>Lịch sử dự án (" + d.DuAnLs.length + ")</summary>" + d.DuAnLs.map(function (r) { return "<div class='tsq-hs__ls'>" + ngay(r.NgayApDung) + " · " + E(r.TenDuAn ? (r.MaDuAn ? r.MaDuAn + " · " : "") + r.TenDuAn : "Về công ty") + "</div>"; }).join("") + "</details>" : "")) +
            muc("shopping-cart", "Mua ở đâu · khi nào",
                dong("Nơi mua", E(t.NhaCungCap)) + dong("Ngày mua", ngay(t.NgayMua)) + dong("Số hoá đơn", E(t.SoHoaDon)) + dong("Nguyên giá", tien(t.NguyenGia)) +
                (d.Mua || []).map(function (m) { return "<div class='tsq-hs__ls'>" + ngay(m.NgayHoaDon) + " · " + E(m.NhaCungCap || "") + " · HĐ " + E(m.SoHoaDon || "—") + " · " + tien(m.TongThanhToan) + (m.SoSerial ? " · SN " + E(m.SoSerial) : "") + "</div>"; }).join("") +
                (t.NhaCungCap || t.NgayMua ? "" : "<p class='tsq-mo'>Chưa có thông tin mua.</p>")) +
            muc("shield-alt", "Bảo hành",
                (hs.NgayHetBaoHanh ? dong("Hết bảo hành", ngay(hs.NgayHetBaoHanh) + " " + (t.ConBH < 0 ? "<em class='tsq-chip'>đã hết</em>" : "<em class='tsq-chip " + (t.ConBH <= 30 ? "is-warn" : "is-ok") + "'>còn " + t.ConBH + " ngày</em>")) : "<p class='tsq-mo'>Chưa nhập bảo hành.</p>") +
                dong("Nơi bảo hành", E(hs.NoiBaoHanh)) + dong("Liên hệ", E(hs.LienHeBaoHanh)) + dong("Ghi chú", E(hs.GhiChu)),
                q.QuanLyTS ? "<button type='button' class='btn btn-light tsq-hs__sua' data-hs-sua><i class='fas fa-pen' aria-hidden='true'></i><span>Sửa mua / bảo hành</span></button>" : "") +
            muc("wrench", "Bảo trì · sửa chữa",
                ((d.KeHoach || []).map(function (k) { return dong(E(k.NoiDung || "Bảo trì định kỳ"), "kế tiếp " + ngay(k.NgayKeTiep) + (k.ChiPhiDuKien ? " · dự kiến " + tien(k.ChiPhiDuKien) : "")); }).join("") || "<p class='tsq-mo'>Chưa có kế hoạch bảo trì.</p>") +
                (d.BaoTri || []).map(function (p) { return "<div class='tsq-hs__ls'>" + ngay(p.NgayYeuCau) + " · " + E(p.TieuDe || p.Loai || "") + " · " + (["Chờ xử lý", "Đang sửa", "Xong", "Huỷ"][p.TrangThai] || "") + (p.ChiPhi ? " · " + tien(p.ChiPhi) : "") + "</div>"; }).join("") +
                dong("Tổng chi phí sửa", tien(d.ChiPhiBaoTri)) + "<a class='tsq-lk' href='/ThongTinTaiSan/BaoTri' target='_blank'>Mở Bảo trì tài sản <i class='fas fa-external-link-alt' aria-hidden='true'></i></a>") +
            muc("clipboard-check", "Xác nhận · kiểm kê",
                "<p class='tsq-goiy'>Người giữ xác nhận mỗi " + d.ChuKy + " ngày; quá " + (d.ChuKy + d.HanNgay) + " ngày quản lý tài sản nhận cảnh báo.</p>" +
                ((d.XacNhan || []).map(function (r) { var k = KQ[r.KetQua] || [r.KetQua, ""]; return "<div class='tsq-hs__ls'>" + ngay(r.NgayTao) + " · <em class='tsq-chip is-" + k[1] + "'>" + k[0] + "</em> " + E(NGUONXN[r.Nguon] || r.Nguon) + " · " + E(r.Nguoi || r.NguoiTao || "") + (r.GhiChu ? " — " + E(r.GhiChu) : "") + (r.DiaChi ? " · " + E(r.DiaChi) : "") + "</div>"; }).join("") || "<p class='tsq-mo'>Chưa xác nhận lần nào.</p>")) +
            muc("exchange-alt", "Lịch sử giao nhận",
                (d.GiaoNhan || []).map(function (r) { return "<div class='tsq-hs__ls'>" + ngay(r.Ngay) + " · " + E(r.Kieu) + ": <b>" + E(r.Nguoi || "") + "</b> · " + (r.Kieu === "Quản lý" ? (r.TrangThai ? "đã xác nhận" : "chưa xác nhận") : TTSD[r.TrangThai] || "") + (r.GhiChu ? " — " + E(r.GhiChu) : "") + (r.GhiChuNhan ? " · " + E(r.GhiChuNhan) : "") + "</div>"; }).join("") || "<p class='tsq-mo'>Chưa có.</p>") +
            muc("coins", "Kế toán", dong("Nguyên giá", tien(t.NguyenGia)) + dong("Tỷ lệ khấu hao / năm", t.TyLeKhauHao ? t.TyLeKhauHao + "%" : t.TyLeHaoMon ? t.TyLeHaoMon + "% (hao mòn)" : "") +
                "<a class='tsq-lk' href='/ThongTinTaiSan#gia-tri' target='_top'>Giá trị, khấu hao <i class='fas fa-external-link-alt' aria-hidden='true'></i></a>") +
            "</div>";
        than.innerHTML = h;
        var $t = $(than);
        $t.on("click", "[data-dong-lenh]", function () { s.lenh(this.getAttribute("data-dong-lenh"), [x]); });
        $t.on("click", "[data-hs-sua]", function () { s.suaHoSo(t, hs); });
    };
    SBTSQL.prototype.suaHoSo = function (t, hs) {
        var s = this;
        var o = function (k, nhan, kieu, ph) { return "<label class='tsq-nhan2'>" + nhan + "</label><input class='form-control' data-f='" + k + "' type='" + (kieu || "text") + "' value='" + E(hs[k] != null ? String(hs[k]).slice(0, kieu === "date" ? 10 : 300) : (k === "NgayMua" && t.NgayMua ? String(t.NgayMua).slice(0, 10) : k === "NhaCungCap" ? t.NhaCungCap || "" : "")) + "'" + (ph ? " placeholder='" + ph + "'" : "") + ">"; };
        var $f = $("<div class='tsq-form'>" + o("NhaCungCap", "Nơi mua (nhà cung cấp)") + "<div class='tsq-form__2'><div>" + o("NgayMua", "Ngày mua", "date") + "</div><div>" + o("SoHoaDon", "Số hoá đơn") + "</div></div>" +
            "<div class='tsq-form__2'><div>" + o("ThangBaoHanh", "Bảo hành (tháng)", "number", "vd 12") + "</div><div>" + o("NgayHetBaoHanh", "Hết bảo hành", "date") + "</div></div>" +
            o("NoiBaoHanh", "Nơi bảo hành") + o("LienHeBaoHanh", "Liên hệ bảo hành", "text", "SĐT, người liên hệ") + o("GhiChu", "Ghi chú") + o("LyDo", "Lý do sửa (lưu lịch sử)") +
            "<details class='tsq-ls' data-ls><summary>Lịch sử sửa · phục hồi</summary><div data-lsds>Đang tải…</div></details></div>");
        $f.on("change", "[data-f='ThangBaoHanh'],[data-f='NgayMua']", function () {
            var m = +$f.find("[data-f='ThangBaoHanh']").val(), n = $f.find("[data-f='NgayMua']").val();
            if (m > 0 && n) { var d = new Date(n + "T00:00:00"); d.setMonth(d.getMonth() + m); $f.find("[data-f='NgayHetBaoHanh']").val(d.toISOString().slice(0, 10)).trigger("change"); }
        });
        $f.on("toggle", "[data-ls]", function () {
            if (!this.open) return;
            s.api("hoso-ls", { Id: t.TaiSanId }).then(function (ds) {
                $f.find("[data-lsds]").html((ds || []).map(function (r) { var a = {}; try { a = JSON.parse(r.Truoc || "{}") || {}; } catch (e) { }
                    return "<div class='tsq-hs__ls'>" + ngay(r.NgaySua) + " · " + E(r.NguoiSua || "") + (r.LyDo ? " — " + E(r.LyDo) : "") + " <small>trước: " + E([a.NhaCungCap, a.NgayHetBaoHanh && "hết BH " + ngay(a.NgayHetBaoHanh)].filter(Boolean).join(", ") || "trống") + "</small>" +
                        "<button type='button' class='btn btn-light btn-sm' data-phuchoi='" + r.Id + "'>Phục hồi về trước lần này</button></div>"; }).join("") || "<span class='tsq-mo'>Chưa sửa lần nào.</span>");
            }).catch(function (e) { $f.find("[data-lsds]").text(e.message); });
        });
        var $h = hop("Mua / bảo hành — " + (t.Ten || ""), $f, "Lưu", function ($h) {
            var d = { TaiSanId: t.TaiSanId }; $h.find("[data-f]").each(function () { d[this.getAttribute("data-f")] = this.value.trim(); });
            return s.api("hoso-luu", d).then(function () { s.xong("Đã lưu hồ sơ mua / bảo hành (có lịch sử)."); });
        });
        $f.on("click", "[data-phuchoi]", function () {
            if (!confirm("Phục hồi hồ sơ mua / bảo hành về trước lần sửa này?")) return;
            s.api("hoso-phuchoi", { LsId: +this.getAttribute("data-phuchoi") }).then(function () { $h.remove(); $(document).off("keydown.tsqhop"); s.xong("Đã phục hồi."); }).catch(function (e) { bao(e.message, true); });
        });
    };
    SBTSQL.prototype.moCauHinh = function () {
        var s = this;
        this.api("cauhinh", {}).then(function (c) {
            var $c = $("<div class='tsq-form'><p class='tsq-goiy'>Người giữ tài sản được nhắc xác nhận định kỳ (còn giữ, tình trạng, vị trí). Quá hạn → người nhận dưới đây (và ceo) nhận cảnh báo hằng ngày, kèm danh sách cần thu hồi khi nhân viên nghỉ việc, bảo hành sắp hết, bảo trì đến hạn.</p>" +
                "<div class='tsq-form__2'><div><label class='tsq-nhan2'>Chu kỳ xác nhận (ngày)</label><input class='form-control' type='number' min='7' max='365' data-ck value='" + c.ChuKyNgay + "'></div>" +
                "<div><label class='tsq-nhan2'>Cho phép trễ (ngày)</label><input class='form-control' type='number' min='0' max='60' data-hn value='" + c.HanNgay + "'></div></div>" +
                "<label class='tsq-nhan2'>Người nhận cảnh báo (tài khoản, cách nhau dấu phẩy)</label><input class='form-control' data-nn value='" + E((c.NguoiNhan || []).join(", ")) + "' placeholder='vd ketoan, hanhchinh'></div>");
            hop("Cấu hình quản lý tài sản", $c, "Lưu", function ($h) {
                return s.api("cauhinh-luu", { ChuKyNgay: +$h.find("[data-ck]").val(), HanNgay: +$h.find("[data-hn]").val(), NguoiNhan: $h.find("[data-nn]").val().split(/[,;\s]+/).filter(Boolean) })
                    .then(function () { s.xong("Đã lưu cấu hình."); });
            });
        }).catch(function (e) { bao(e.message, true); });
    };

    w.SBTSQL = { mo: function (el, o) { if (!el) return null; if (el.__tsq) return el.__tsq; el.__tsq = new SBTSQL(el, o || {});
        // 06/12: tem QR mới trỏ /TaiSanDangQuanLy/Index?ts=<Id> → mở hồ sơ 360 ngay (người không có quyền màn Thông tin tài sản vẫn xác nhận được)
        if (el.__tsq.toi) { var id = maTem(new URLSearchParams(location.search).get("ts")); if (id) setTimeout(function () { el.__tsq.moHoSo(id); }, 300); }
        return el.__tsq; } };
})(window, jQuery);
