/* =====================================================================================================
   POPUP «GIAO VIỆC MỚI» (Mô tả smartbee 1.3, hình «+ Giao việc mới») — 12/12/2026
   Lãnh đạo / quản lý tạo công việc giao cho người khác, theo mục kế hoạch đã duyệt (hoặc giao tự do — chỉ cảnh báo, không chặn).
   Lưu = API thêm công việc sẵn có (như «Đăng ký việc mới», DUAN_QUANLYCONGVIEC) → gắn khối lượng kế hoạch + XÁC NHẬN ngay + nhắc người được giao.
   Máy chủ: FE QuanLyCongViecController.GiaoViecMoi.cs (GiaoViecMoiLuu) + /QuanLyCongViec/KhoiLuong lệnh gvm-khoitao · gvm-nhansu · kh · khanang
            (SQL DOCUMENTS/CongViec/qcv_giaoviec_moi_12-12.sql — sp_QCV_GiaoViecMoi, fn_QCV_GiaoViecMoi_CoQuyen).
   Dùng:
     SBGiaoViecMoi.mo({ duAnId, keHoachCvId, nguoiId, tenCongViec, tuNgay, denNgay, khiXong: function (kq) {} })
         keHoachCvId = DM_CONGVIEC.Id của dòng Dự trù công việc (cột DmCongViecId lệnh «kh» / fn_QCV_ChotKy_Tinh)
     SBGiaoViecMoi.coQuyen()  → Promise<bool>  (ẩn nút khi không có thẩm quyền)
     Nút khai báo: <button data-sb-giaoviec-moi [data-du-an-id] [data-ke-hoach-cv-id] [data-nguoi-id] hidden> — tự hiện khi có thẩm quyền, bấm là mở.
   Lưu xong phát sự kiện window «sb:giaoviec-moi» (detail = {CongViecId, DuAnId, NguoiId, ...}).
   ===================================================================================================== */
(function () {
    "use strict";
    if (window.SBGiaoViecMoi) return;
    var KL = "/QuanLyCongViec/KhoiLuong", LUU = "/QuanLyCongViec/GiaoViecMoiLuu", _khoiTao = null, _dangMo = null;

    function esc(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function bao(m, loai) {
        if (!m) return;
        if (window.toastr) return toastr[loai || "success"](m);
        if (loai === "error" && typeof showErrorNotify === "function") return showErrorNotify(m);
        if (typeof showSuccessNotify === "function" && loai !== "error") return showSuccessNotify(m);
        alert(m);
    }
    function klGoi(lenh, duLieu) {
        return $.ajax({ url: KL, type: "POST", dataType: "json", global: false, data: { lenh: lenh, congViecId: "", duLieu: duLieu == null ? "" : JSON.stringify(duLieu) } })
            .then(function (r) { return r && r.IsSuccess ? (r.Data || []) : $.Deferred().reject((r && r.Message) || "Không tải được dữ liệu.").promise(); },
                  function (x) { return $.Deferred().reject(x && (x.status === 401 || x.status === 403) ? "Phiên đăng nhập đã hết, vui lòng đăng nhập lại." : "Mất kết nối, hãy thử lại.").promise(); });
    }
    function bo(d, i) { return (d && Array.isArray(d[i])) ? d[i] : []; }   // bộ kết quả thứ i
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function docSo(s) { s = String(s == null ? "" : s).trim(); if (!s) return null; s = s.replace(/\s/g, ""); if (/,/.test(s)) s = s.replace(/\./g, "").replace(",", "."); var n = Number(s); return isFinite(n) ? n : NaN; }
    function vi(n, le) { return n == null || !isFinite(n) ? "—" : Number(n).toLocaleString("vi-VN", { minimumFractionDigits: le || 0, maximumFractionDigits: le == null ? 2 : le }); }
    function vgia(n) { return n == null || !isFinite(n) ? "—" : Number(n).toLocaleString("vi-VN", { maximumFractionDigits: 4 }); }
    function gio(n) { return vi(n, 1) + " h"; }
    function isoNgay(d) { var x = d instanceof Date ? d : new Date(d); if (isNaN(x)) return ""; return x.getFullYear() + "-" + ("0" + (x.getMonth() + 1)).slice(-2) + "-" + ("0" + x.getDate()).slice(-2); }
    function viNgay(s) { var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s || ""); return m ? m[3] + "/" + m[2] + "/" + m[1] : ""; }
    function uuid() { try { if (window.crypto && crypto.randomUUID) return crypto.randomUUID(); } catch (e) { } return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (c) { var r = Math.random() * 16 | 0; return (c === "x" ? r : (r & 3 | 8)).toString(16); }); }

    function khoiTao() {
        if (!_khoiTao) _khoiTao = klGoi("gvm-khoitao").then(function (d) {
            var a = bo(d, 0)[0] || {};
            return { coQuyen: !!a.CoQuyen, taiKhoanId: a.TaiKhoanId, duAn: bo(d, 1) };
        }).fail(function () { _khoiTao = null; });
        return _khoiTao;
    }

    /* ---------- CSS (biến theme, nút ≥41px, điện thoại full màn + chân ghim đáy) ---------- */
    function css() {
        if (document.getElementById("sbGvmCss")) return;
        var P = "var(--primary-color,#2563eb)", B = "var(--border-color,#dfe5ee)", W = "var(--bg-card,var(--color-white,#fff))", T = "var(--text-color,#334155)", M = "var(--text-muted,#64748b)", S = "var(--primary-color-soft,#eef3fb)";
        var s = document.createElement("style"); s.id = "sbGvmCss";
        s.textContent =
            ".sb-gvm-nen{position:fixed;inset:0;z-index:20040;background:rgba(15,23,42,.45);display:flex;align-items:center;justify-content:center;padding:16px}" +
            ".sb-gvm{background:var(--bg-body,#f5f7fb);color:" + T + ";width:min(1240px,100%);max-height:calc(100vh - 32px);display:flex;flex-direction:column;border-radius:var(--sb-bo-khung,10px);box-shadow:0 18px 48px rgba(15,23,42,.28);overflow:hidden}" +
            ".sb-gvm-dau{display:flex;align-items:center;gap:12px;padding:12px 16px;background:" + W + ";border-bottom:1px solid " + B + "}" +
            ".sb-gvm-dau .ic{width:44px;height:44px;border-radius:10px;background:" + S + ";color:" + P + ";display:flex;align-items:center;justify-content:center;font-size:20px;flex:0 0 auto}" +
            ".sb-gvm-dau .tt{flex:1 1 auto;min-width:0}.sb-gvm-dau h4{margin:0;font-size:19px;font-weight:700;color:" + T + "}.sb-gvm-dau .ph{font-size:13px;color:" + M + "}" +
            ".sb-gvm-x{width:41px;height:41px;border:0;background:transparent;font-size:24px;line-height:1;color:" + M + ";cursor:pointer;border-radius:8px;flex:0 0 auto}.sb-gvm-x:hover{background:" + S + "}" +
            ".sb-gvm-than{flex:1 1 auto;overflow:auto;padding:14px 16px;display:grid;grid-template-columns:minmax(0,1fr) 340px;gap:14px;align-items:start}" +
            ".sb-gvm-trai,.sb-gvm-phai{display:flex;flex-direction:column;gap:12px;min-width:0}" +
            ".sb-gvm-the{background:" + W + ";border:1px solid " + B + ";border-radius:var(--sb-bo-khung,10px);overflow:hidden}" +
            ".sb-gvm-the>h5{margin:0;padding:10px 14px;font-size:15px;font-weight:700;display:flex;align-items:center;gap:10px;background:" + S + ";color:" + T + "}" +
            ".sb-gvm-the>h5 .so{width:24px;height:24px;border-radius:50%;background:" + P + ";color:#fff;font-size:13px;display:inline-flex;align-items:center;justify-content:center;flex:0 0 auto}" +
            ".sb-gvm-the>h5 i{color:" + P + "}" +
            ".sb-gvm-nd{padding:12px 14px;display:flex;flex-direction:column;gap:12px}" +
            ".sb-gvm-l2{display:grid;grid-template-columns:1fr 1fr;gap:12px}.sb-gvm-l4{display:grid;grid-template-columns:1fr 1.2fr 1.1fr 1.4fr;gap:12px;align-items:start}" +
            ".sb-gvm-l3{display:grid;grid-template-columns:minmax(150px,1fr) minmax(150px,1fr) auto;gap:12px;align-items:start}" +
            ".sb-gvm label.n{display:block;font-size:13px;font-weight:600;margin:0 0 4px;color:" + T + "}.sb-gvm label.n .bb{color:var(--color-danger-text,#dc2626)}" +
            ".sb-gvm input[type=text],.sb-gvm input[type=number],.sb-gvm input[type=date],.sb-gvm select,.sb-gvm textarea{width:100%;min-height:41px;padding:0 12px;border:1px solid " + B + ";border-radius:var(--sb-bo-o,8px);background:" + W + ";color:inherit;font-size:14px}" +
            ".sb-gvm textarea{padding:8px 12px;min-height:64px;resize:vertical}" +
            ".sb-gvm input[readonly]{background:var(--bg-body,#f5f7fb);color:" + M + "}" +
            ".sb-gvm input:focus,.sb-gvm select:focus,.sb-gvm textarea:focus{outline:0;border-color:" + P + ";box-shadow:0 0 0 3px " + S + "}" +
            ".sb-gvm .phu{font-size:12px;color:" + M + ";margin-top:4px}.sb-gvm .phu.do{color:var(--color-danger-text,#dc2626);font-weight:600}.sb-gvm .phu.xanh{color:var(--color-success-text,#15803d)}" +
            ".sb-gvm-nsh{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:12px;align-items:end}" +
            ".sb-gvm-kn{display:flex;gap:10px;align-items:center;min-height:41px;padding:8px 12px;border-radius:8px;background:var(--color-success-soft,#ecfdf3);color:var(--color-success-text,#15803d);font-size:13px}" +
            ".sb-gvm-kn i{font-size:20px}.sb-gvm-kn b{font-size:14px}.sb-gvm-kn.do{background:var(--color-danger-soft,#fef2f2);color:var(--color-danger-text,#b91c1c)}.sb-gvm-kn.cho{background:var(--bg-body,#f5f7fb);color:" + M + "}" +
            ".sb-gvm-tong{border-radius:10px;background:" + S + ";padding:8px 12px;display:flex;gap:10px;align-items:center;min-height:62px}" +
            ".sb-gvm-tong i{font-size:22px;color:" + P + "}.sb-gvm-tong .t{font-size:12px;color:" + M + "}.sb-gvm-tong .g{font-size:24px;font-weight:800;color:" + P + ";line-height:1.1}.sb-gvm-tong .c{font-size:12px;color:" + M + "}" +
            ".sb-gvm-uu{display:flex;flex-wrap:wrap;gap:6px}.sb-gvm-l3 .sb-gvm-uu{flex-wrap:nowrap}.sb-gvm-uu label{display:inline-flex;align-items:center;gap:6px;min-height:41px;padding:0 12px;border:1px solid " + B + ";border-radius:8px;cursor:pointer;font-size:13px;margin:0;font-weight:500}" +
            ".sb-gvm-uu input{accent-color:" + P + ";width:16px;height:16px}.sb-gvm-uu label.on{border-color:" + P + ";color:" + P + ";background:" + S + "}" +
            ".sb-gvm-uu label.khan.on{border-color:var(--color-danger-text,#dc2626);color:var(--color-danger-text,#dc2626);background:var(--color-danger-soft,#fef2f2)}" +
            ".sb-gvm-tep{display:flex;flex-direction:column;gap:6px}.sb-gvm-tep .ds{display:flex;flex-wrap:wrap;gap:6px}.sb-gvm-tep .ds span{display:inline-flex;align-items:center;gap:6px;padding:4px 8px;border:1px solid " + B + ";border-radius:8px;font-size:12px;max-width:100%}" +
            ".sb-gvm-tep .ds button{border:0;background:transparent;color:" + M + ";cursor:pointer;min-width:28px;min-height:28px}" +
            ".sb-gvm-dong{display:flex;justify-content:space-between;align-items:center;gap:10px;padding:10px 14px;border-top:1px solid " + B + ";font-size:13px}.sb-gvm-dong:first-child{border-top:0}" +
            ".sb-gvm-dong b{font-size:15px;white-space:nowrap}.sb-gvm-dong .m{color:" + M + ";font-weight:400;font-size:12px}" +
            ".sb-gvm-dong.noi{background:var(--color-warning-soft,#fff7e0);font-weight:700}.sb-gvm-dong.xanh{background:var(--color-success-soft,#ecfdf3);font-weight:700;color:var(--color-success-text,#15803d)}" +
            ".sb-gvm-dong.do{background:var(--color-danger-soft,#fef2f2);font-weight:700;color:var(--color-danger-text,#b91c1c)}.sb-gvm-dong .cong{color:var(--color-success-text,#15803d)}" +
            ".sb-gvm-trong{padding:14px;font-size:13px;color:" + M + "}" +
            ".sb-gvm-canh{padding:8px 12px;border-radius:8px;background:var(--color-warning-soft,#fff7e0);color:var(--color-warning-text,#92400e);font-size:13px}" +
            ".sb-gvm-chan{display:flex;gap:10px;justify-content:flex-end;padding:12px 16px;background:" + W + ";border-top:1px solid " + B + "}" +
            ".sb-gvm-chan button{min-height:44px;min-width:max-content;padding:0 22px;border:1px solid " + B + ";border-radius:var(--sb-bo-o,8px);background:" + W + ";color:" + T + ";font-weight:600;cursor:pointer;display:inline-flex;align-items:center;justify-content:center;gap:8px}" +
            ".sb-gvm-chan button.chinh{background:" + P + ";border-color:" + P + ";color:#fff;min-width:180px}.sb-gvm-chan button:disabled{opacity:.55;cursor:default}" +
            ".sb-gvm-khoa{padding:28px;text-align:center;color:" + M + "}" +
            "@media (max-width:991.98px){.sb-gvm-than{grid-template-columns:1fr}.sb-gvm-l4{grid-template-columns:1fr 1fr}}" +
            "@media (max-width:767.98px){.sb-gvm-nen{padding:0;align-items:stretch}.sb-gvm{width:100%;max-height:none;height:100%;border-radius:0}" +
            ".sb-gvm-than{padding:10px;gap:10px}.sb-gvm-l2,.sb-gvm-nsh,.sb-gvm-l3{grid-template-columns:1fr}.sb-gvm-l3 .sb-gvm-uu{flex-wrap:wrap}.sb-gvm-uu label{flex:1 1 0;justify-content:center;min-width:max-content}.sb-gvm-dau{padding:8px 10px}.sb-gvm-dau .ic{display:none}" +
            ".sb-gvm-chan{padding:10px}.sb-gvm-chan button{flex:1 1 0;min-width:0}.sb-gvm-chan button.chinh{min-width:0}}";
        document.head.appendChild(s);
    }

    /* ---------- khung ---------- */
    function mo(opt) {
        opt = opt || {}; css();
        if (_dangMo) _dangMo.dong();
        var nen = document.createElement("div"); nen.className = "sb-gvm-nen";
        nen.innerHTML =
            "<div class='sb-gvm' role='dialog' aria-modal='true' aria-labelledby='sbGvmTieuDe'>" +
            "<div class='sb-gvm-dau'><span class='ic'><i class='fas fa-calendar-plus' aria-hidden='true'></i></span><div class='tt'><h4 id='sbGvmTieuDe'>Giao việc mới</h4><div class='ph'>Phân công công việc theo kế hoạch đã được phê duyệt</div></div>" +
            "<button type='button' class='sb-gvm-x' data-g='dong' title='Đóng (Esc)' aria-label='Đóng'>&times;</button></div>" +
            "<div class='sb-gvm-than' data-g='than'><div class='sb-gvm-khoa'><i class='fas fa-spinner fa-spin'></i> Đang tải…</div></div>" +
            "<div class='sb-gvm-chan'><button type='button' data-g='dong'>Huỷ bỏ</button><button type='button' class='chinh' data-g='luu' disabled><i class='fas fa-check' aria-hidden='true'></i>Giao việc</button></div></div>";
        document.body.appendChild(nen);
        var $n = $(nen), g = function (k) { return $n.find("[data-g='" + k + "']"); };
        var st = { kh: [], ns: [], mucKH: null, kn: null, tep: [], dangLuu: false, tuTen: "" };

        function dong() { $(document).off("keydown.sbgvm"); nen.remove(); if (_dangMo && _dangMo.nen === nen) _dangMo = null; }
        _dangMo = { nen: nen, dong: dong };
        $n.on("click", "[data-g=dong]", dong);
        $n.on("mousedown", function (e) { if (e.target === nen) dong(); });
        $(document).on("keydown.sbgvm", function (e) {
            if (e.key !== "Escape") return;
            if ($(".k-animation-container:visible .k-calendar, .k-list-container:visible").length) return;   // Esc đóng lịch chọn ngày trước
            e.preventDefault(); dong();
        });

        khoiTao().then(function (k) {
            if (!k.coQuyen) { g("than").html("<div class='sb-gvm-khoa' style='grid-column:1/-1'><i class='fas fa-lock fa-2x'></i><p class='mt-2'>Bạn chưa có thẩm quyền giao việc (lãnh đạo, quản lý, chủ trì hoặc quản lý chấm công dự án).<br>Việc của mình dùng «Đăng ký việc mới».</p></div>"); return; }
            veForm(k);
        }, function (m) { g("than").html("<div class='sb-gvm-khoa' style='grid-column:1/-1'>" + esc(m) + "</div>"); });

        function veForm(k) {
            var homNay = isoNgay(new Date()), han = isoNgay(new Date(Date.now() + 2 * 86400000));
            var duAnCo = (k.duAn || []).some(function (d) { return String(d.Id).toLowerCase() === String(opt.duAnId || "").toLowerCase(); });
            var opDa = "<option value=''>— Chọn dự án —</option>" + (k.duAn || []).map(function (d) {
                return "<option value='" + esc(d.Id) + "'>" + esc((d.MaDuAn ? d.MaDuAn + " – " : "") + d.TenDuAn) + (d.PhuTrach ? "" : " (cấp dưới tham gia)") + "</option>";
            }).join("");
            g("than").html(
                "<div class='sb-gvm-trai'>" +
                "<section class='sb-gvm-the'><h5><span class='so'>1</span>Chọn dự án và hạng mục kế hoạch</h5><div class='sb-gvm-nd'><div class='sb-gvm-l2'>" +
                "<div><label class='n' for='sbGvmDa'>Dự án <span class='bb'>*</span></label><select id='sbGvmDa' data-g='da'>" + opDa + "</select>" +
                (opt.duAnId && !duAnCo ? "<div class='phu do'>Dự án được chọn sẵn không thuộc phạm vi bạn được giao việc.</div>" : "") + "</div>" +
                "<div><label class='n' for='sbGvmKh'>Mục kế hoạch</label><select id='sbGvmKh' data-g='kh' disabled><option value=''>— Chọn dự án trước —</option></select><div class='phu' data-g='khphu'></div></div>" +
                "</div><div id='sbGvmCanhBao' data-g='cbda' class='mt-2' hidden></div></div></section>" +
                "<section class='sb-gvm-the'><div class='sb-gvm-nd'><label class='n' for='sbGvmLoai'>Loại công việc</label>" +
                "<select id='sbGvmLoai' data-g='loai'><option value=''>Theo người thực hiện</option></select>" +
                "<div data-g='tuyen' role='status' class='phu' style='margin-top:8px'></div></div></section>" +
                "<section class='sb-gvm-the'><h5><span class='so'>2</span>Nội dung giao việc</h5><div class='sb-gvm-nd'>" +
                "<div class='sb-gvm-nsh'><div><label class='n' for='sbGvmNs'>Nhân sự thực hiện <span class='bb'>*</span></label><div style='display:flex;gap:8px;align-items:center'><select id='sbGvmNs' data-g='ns' disabled style='flex:1 1 auto;min-width:0'><option value=''>— Chọn dự án trước —</option></select><span data-g='hs' data-sb-hs='' hidden></span></div></div>" +
                "<div class='sb-gvm-kn cho' data-g='kn'><i class='far fa-user-clock'></i><span>Chọn nhân sự để xem khả năng tiếp nhận</span></div></div>" +
                "<div><label class='n' for='sbGvmTen'>Tên công việc <span class='bb'>*</span></label><input type='text' id='sbGvmTen' data-g='ten' maxlength='500' autocomplete='off'></div>" +
                "<div class='sb-gvm-l4'>" +
                "<div><label class='n' for='sbGvmDv'>Đơn vị tính</label><input type='text' id='sbGvmDv' data-g='dv' maxlength='50' readonly></div>" +
                "<div><label class='n' for='sbGvmSl'>Số lượng giao <span class='bb' data-g='slbb' hidden>*</span></label><input type='number' id='sbGvmSl' data-g='sl' min='0' step='any' inputmode='decimal'><div class='phu' data-g='slphu'></div></div>" +
                "<div><label class='n' for='sbGvmDg'>Đơn giá công</label><input type='number' id='sbGvmDg' data-g='dg' min='0' step='any' inputmode='decimal' readonly title='Giờ công / 1 đơn vị — theo quy đổi danh mục Công việc'><div class='phu' data-g='dgphu'>h / đơn vị</div></div>" +
                "<div class='sb-gvm-tong'><i class='fas fa-calculator' aria-hidden='true'></i><div><div class='t'>Tổng giờ công giao</div><div class='g' data-g='tong'>—</div><div class='c' data-g='tongct'></div></div></div>" +
                "</div></div></section>" +
                "<section class='sb-gvm-the'><h5><span class='so'>3</span>Thời gian và yêu cầu</h5><div class='sb-gvm-nd'>" +
                "<div class='sb-gvm-l3'><div><label class='n' for='sbGvmTu'>Ngày bắt đầu <span class='bb'>*</span></label><input type='date' id='sbGvmTu' data-g='tu' value='" + esc(opt.tuNgay ? isoNgay(opt.tuNgay) : homNay) + "'></div>" +
                "<div><label class='n' for='sbGvmDen'>Hạn hoàn thành <span class='bb'>*</span></label><input type='date' id='sbGvmDen' data-g='den' value='" + esc(opt.denNgay ? isoNgay(opt.denNgay) : han) + "'></div>" +
                "<div><label class='n'>Phân loại</label><div data-g='uu'></div></div></div>" +
                "<div><label class='n' for='sbGvmKq'>Kết quả cần đạt <span class='bb'>*</span></label><textarea id='sbGvmKq' data-g='kq' maxlength='2000' rows='2' placeholder='Ví dụ: hoàn thành 200 hồ sơ, đủ thông tin và đúng tiêu chuẩn kỹ thuật.'></textarea></div>" +
                "<div class='sb-gvm-tep'><label class='n' for='sbGvmTep'><i class='fas fa-paperclip'></i> Đính kèm tài liệu (nếu có)</label><input type='file' id='sbGvmTep' data-g='tep' multiple><div class='ds' data-g='tepds'></div></div>" +
                "</div></section></div>" +
                "<div class='sb-gvm-phai'>" +
                "<section class='sb-gvm-the'><h5><i class='far fa-clipboard' aria-hidden='true'></i>Thông tin kế hoạch (đã duyệt)</h5><div data-g='pkh'><div class='sb-gvm-trong'>Chọn dự án và mục kế hoạch.</div></div></section>" +
                "<section class='sb-gvm-the'><h5><i class='far fa-user' aria-hidden='true'></i>Phân bổ cho nhân sự</h5><div data-g='pns'><div class='sb-gvm-trong'>Chọn nhân sự thực hiện.</div></div></section>" +
                "</div>");
            if (window.SBNgayVi && SBNgayVi.quet) try { SBNgayVi.quet(nen); } catch (e) { }

            g("da").on("change", napDuAn);
            g("da").add(g("ns")).add(g("loai")).on("change", duKienDuyet);
            $.getJSON("/LoaiCongViec/GetList_Combobox").done(function (ds) {
                (ds || []).forEach(function (x) { g("loai").append(new Option(x.Text, x.Value)); });
            }).fail(function () { bao("Không tải được loại công việc. Hãy mở lại biểu mẫu.", "error"); });
            g("kh").on("change", chonMuc);
            g("ns").on("change", napKhaNang);
            g("tu").add(g("den")).on("change input", function () { napKhaNang(); });
            g("sl").add(g("dg")).on("input change", tinh);
            g("ten").on("input", function () { st.tuTen = ""; kiemNut(); });
            g("kq").on("input", kiemNut);
            if (window.SBNhanDien) SBNhanDien.chonMoi(g("uu"));   // 15/12/2026: ưu tiên · độ khó · tác động (bấm để đổi)
            g("tep").on("change", function () { Array.prototype.forEach.call(this.files || [], function (f) { if (!st.tep.some(function (x) { return x.name === f.name && x.size === f.size; })) st.tep.push(f); }); this.value = ""; veTep(); });
            g("tepds").on("click", "button", function () { st.tep.splice(+$(this).attr("data-i"), 1); veTep(); });
            g("luu").on("click", luu);
            // 15/12/2026 — cảnh báo dự án (tiến độ · chi phí · dòng tiền) cho dự án / người / hạn đang chọn — chỉ lưu ý, không chặn «Giao việc»; khả năng tiếp nhận đã hiện ở bên phải nên bỏ cờ kín lịch
            if (window.sbCanhBaoDA) sbCanhBaoDA(function (cb) { cb.ganForm({ khung: "#sbGvmCanhBao", duAn: "#sbGvmDa", nguoi: "#sbGvmNs", tu: "#sbGvmTu", den: "#sbGvmDen", an: ["NGUOI_QUATAI"] }); });
            if (opt.tenCongViec) g("ten").val(opt.tenCongViec);
            if (opt.duAnId && duAnCo) g("da").val((k.duAn.filter(function (d) { return String(d.Id).toLowerCase() === String(opt.duAnId).toLowerCase(); })[0] || {}).Id).trigger("change");
            else if ((k.duAn || []).length === 1) g("da").val(k.duAn[0].Id).trigger("change");
            setTimeout(function () { (g("da").val() ? g("ns") : g("da")).trigger("focus"); }, 30);
        }

        function veTep() {
            g("tepds").html(st.tep.map(function (f, i) { return "<span><i class='far fa-file'></i>" + esc(f.name) + " · " + vi(f.size / 1024 / 1024, 1) + " MB<button type='button' data-i='" + i + "' title='Bỏ tệp' aria-label='Bỏ tệp'>&times;</button></span>"; }).join(""));
        }

        var phienXem = 0;
        function duKienDuyet() {
            var ma = ++phienXem, da = g("da").val(), ns = g("ns").val();
            var nhan = g("tuyen").text("");
            if (!da) return;
            nhan.text("Đang xác định quy trình duyệt…");
            $.ajax({
                url: "/QuyTrinhDong/DuKien", type: "POST", dataType: "json", global: false,
                data: { duAnId: da, nguoiThucHienId: ns, loaiCongViecId: g("loai").val(),
                    __RequestVerificationToken: $("#sbGvmToken input").val() || $("[name=__RequestVerificationToken]").first().val() }
            }).done(function (r) {
                if (ma === phienXem) nhan.text(r.IsSuccess ? "Duyệt hoàn thành · " + r.Data : r.Message);
            }).fail(function () {
                if (ma === phienXem) nhan.text("Không tải được quy trình dự kiến. Hệ thống kiểm tra lại khi lưu.");
            });
        }

        function napDuAn() {
            var da = g("da").val();
            st.kh = []; st.ns = []; st.mucKH = null; st.kn = null;
            g("kh").prop("disabled", true).html("<option value=''>" + (da ? "Đang tải…" : "— Chọn dự án trước —") + "</option>");
            g("ns").prop("disabled", true).html("<option value=''>" + (da ? "Đang tải…" : "— Chọn dự án trước —") + "</option>");
            chonMuc(); napKhaNang();
            if (!da) return;
            $.when(klGoi("kh", { DuAnId: da }), klGoi("gvm-nhansu", { DuAnId: da })).then(function (dKh, dNs) {
                if (g("da").val() !== da) return;
                st.kh = bo(dKh, 0); st.ns = bo(dNs, 0);
                g("kh").html("<option value=''>— Không theo mục kế hoạch (giao tự do) —</option>" + st.kh.map(function (m) {
                    return "<option value='" + esc(m.DmCongViecId) + "'>" + esc(m.TenGoi) + " · còn " + vi(m.ConDuocGiao) + " " + esc(m.DonVi || "") + "</option>";
                }).join("")).prop("disabled", false);
                var trong = st.ns.filter(function (n) { return n.TrongDuAn; }), ngoai = st.ns.filter(function (n) { return !n.TrongDuAn; });
                var op = function (n) { return "<option value='" + esc(n.Id) + "'>" + esc(n.Ten || n.UserName) + (n.PhongBan ? " — " + esc(n.PhongBan) : "") + "</option>"; };
                g("ns").html("<option value=''>— Chọn nhân sự —</option>" +
                    (trong.length ? "<optgroup label='Được phân công dự án'>" + trong.map(op).join("") + "</optgroup>" : "") +
                    (ngoai.length ? "<optgroup label='" + (trong.length ? "Nhân sự khác" : "Nhân sự") + "'>" + ngoai.map(op).join("") + "</optgroup>" : "")).prop("disabled", false);
                if (!st.ns.length) g("ns").html("<option value=''>Không có nhân sự trong thẩm quyền của bạn</option>");
                if (opt.keHoachCvId) { var m = st.kh.filter(function (x) { return String(x.DmCongViecId).toLowerCase() === String(opt.keHoachCvId).toLowerCase(); })[0]; if (m) g("kh").val(m.DmCongViecId); opt.keHoachCvId = null; }
                if (opt.nguoiId) { var n = st.ns.filter(function (x) { return String(x.Id).toLowerCase() === String(opt.nguoiId).toLowerCase(); })[0]; if (n) g("ns").val(n.Id); opt.nguoiId = null; }
                chonMuc(); napKhaNang();
            }, function (m) { bao(m, "error"); g("kh").html("<option value=''>Lỗi tải kế hoạch</option>"); g("ns").html("<option value=''>Lỗi tải nhân sự</option>"); });
        }

        function chonMuc() {
            var id = g("kh").val(), m = st.kh.filter(function (x) { return x.DmCongViecId === id; })[0] || null, tuDo = !m;
            if (tuDo && st.mucKH) { g("dv").val(""); g("dg").val(""); }   // đổi từ mục kế hoạch sang giao tự do: bỏ số của mục cũ
            st.mucKH = m;
            g("dv").prop("readonly", !tuDo); g("dg").prop("readonly", !tuDo);
            if (m) {
                g("dv").val(m.DonVi || ""); g("dg").val(m.GioMoiDonVi != null ? +Number(m.GioMoiDonVi).toFixed(4) : "");
                var ten = g("ten").val().trim();
                if (!ten || ten === st.tuTen) { g("ten").val(m.TenGoi); st.tuTen = m.TenGoi; }
                g("khphu").removeClass("do").text("");
            } else {
                g("khphu").text(g("da").val() && g("kh").prop("disabled") === false ? (st.kh.length ? "Giao tự do — không trừ vào kế hoạch (vẫn lưu được)." : "Dự án chưa có dự trù công việc — giao tự do.") : "");
                g("dgphu").text("h / đơn vị — nhập tay khi giao tự do");
            }
            if (m) g("dgphu").text("h / " + (m.DonVi || "đơn vị") + " — theo quy đổi danh mục Công việc");
            tinh();
        }

        function napKhaNang() {
            var ns = g("ns").val(), tu = g("tu").val(), den = g("den").val();
            st.kn = null;
            if (g("hs").attr("data-sb-hs") !== String(ns || "")) {   // 15/12/2026: 📈 xem hiệu suất người đang chọn (chỉ người mình được xem)
                g("hs").attr({ "data-sb-hs": ns || "", "data-sb-hs-ten": g("ns").find("option:selected").text().split(" — ")[0] }).empty().prop("hidden", !ns);
                if (ns && window.sbHieuSuatGan) sbHieuSuatGan(g("hs"));
            }
            if (!ns || !tu || !den) { veKn(); tinh(); return; }
            var khoa = ns + tu + den; st.khoaKn = khoa;
            g("kn").attr("class", "sb-gvm-kn cho").html("<i class='fas fa-spinner fa-spin'></i><span>Đang tính khả năng tiếp nhận…</span>");
            klGoi("khanang", { Nguoi: [ns], TuNgay: tu, DenNgay: den }).then(function (d) {
                if (st.khoaKn !== khoa) return;
                var r = bo(d, 0)[0]; st.kn = r ? { khaNang: so(r.KhaNang), daGiao: so(r.DaGiao), soViec: so(r.SoViec), tu: r.TuNgay, den: r.DenNgay } : null;
                tinh();
            }, function (m) { if (st.khoaKn === khoa) { g("kn").attr("class", "sb-gvm-kn cho").html("<span>" + esc(m) + "</span>"); } });
        }

        function giaoLanNay() {
            var sl = docSo(g("sl").val()), dg = docSo(g("dg").val());
            return { sl: sl, dg: dg, gio: sl != null && dg != null && isFinite(sl) && isFinite(dg) ? Math.round(sl * dg * 100) / 100 : null };
        }

        function veKn() {
            var kn = st.kn, x = giaoLanNay();
            if (!g("ns").val()) { g("kn").attr("class", "sb-gvm-kn cho").html("<i class='far fa-user-clock'></i><span>Chọn nhân sự để xem khả năng tiếp nhận</span>"); g("pns").html("<div class='sb-gvm-trong'>Chọn nhân sự thực hiện.</div>"); return; }
            if (!kn) return;
            var con = kn.khaNang - kn.daGiao, sau = con - (x.gio || 0), vuot = x.gio != null && sau < -0.001;
            var ky = viNgay(g("tu").val()) + " – " + viNgay(g("den").val());
            g("kn").attr("class", "sb-gvm-kn" + (vuot || con <= 0 ? " do" : "")).html(
                "<i class='" + (vuot || con <= 0 ? "fas fa-exclamation-triangle" : "far fa-check-circle") + "'></i><span><b>Còn khả năng tiếp nhận: " + gio(Math.max(con, 0)) + "</b>" +
                (vuot ? " · vượt " + gio(-sau) : (con < 0 ? " · đã giao vượt " + gio(-con) : "")) + "<br>(Trong thời gian: " + ky + ")</span>");
            g("pns").html(
                "<div class='sb-gvm-dong'><span>Khả năng trong kỳ <span class='m'>(" + esc(ky) + ")</span></span><b>" + gio(kn.khaNang) + "</b></div>" +
                "<div class='sb-gvm-dong'><span>Giờ công đã giao (trong kỳ)" + (kn.soViec ? " <span class='m'>· " + kn.soViec + " việc</span>" : "") + "</span><b>" + gio(kn.daGiao) + "</b></div>" +
                "<div class='sb-gvm-dong'><span>Giờ công giao lần này</span><b class='cong'>" + (x.gio != null ? "+ " + gio(x.gio) : "—") + "</b></div>" +
                "<div class='sb-gvm-dong " + (sau < -0.001 ? "do" : "xanh") + "'><span>Còn lại sau khi giao</span><b>" + gio(sau) + "</b></div>" +
                (sau < -0.001 ? "<div class='sb-gvm-dong'><span class='m'>Vượt khả năng — vẫn giao được, chỉ cảnh báo. Có thể lùi hạn hoàn thành hoặc chia bớt khối lượng.</span></div>" : ""));
        }

        function tinh() {
            var m = st.mucKH, x = giaoLanNay();
            g("tong").text(x.gio != null ? gio(x.gio) : "—");
            g("tongct").text(x.gio != null ? "(" + vi(x.sl) + " × " + vgia(x.dg) + " h)" : "");
            if (m) {
                var con = so(m.ConDuocGiao), kh = so(m.KhoiLuongKH), da = so(m.DaGiao), gdv = so(m.GioMoiDonVi);
                g("slphu").attr("class", "phu" + (x.sl != null && x.sl > con + 1e-9 ? " do" : "")).text(
                    x.sl != null && x.sl > con + 1e-9 ? "Vượt phần còn được giao (" + vi(Math.max(con, 0)) + ") — vẫn lưu được, chỉ cảnh báo." :
                    (con > 0 ? "Trong phạm vi cho phép: 1 – " + vi(con) + " " + (m.DonVi || "") : "Mục này đã giao hết kế hoạch — giao thêm là vượt."));
                var sauGiao = con - (x.sl || 0);
                g("pkh").html(
                    "<div class='sb-gvm-dong'><span>Khối lượng kế hoạch</span><b>" + vi(kh) + " " + esc(m.DonVi || "") + "</b></div>" +
                    "<div class='sb-gvm-dong'><span>Đã giao" + (m.SoViec ? " <span class='m'>· " + m.SoViec + " việc</span>" : "") + "</span><b>" + vi(da) + " " + esc(m.DonVi || "") + " <span class='m'>(" + vi(kh > 0 ? da * 100 / kh : 0, 1) + "%)</span></b></div>" +
                    "<div class='sb-gvm-dong noi'><span>Còn được giao</span><b>" + vi(con) + " " + esc(m.DonVi || "") + " <span class='m'>(" + gio(con * gdv) + ")</span></b></div>" +
                    (x.sl != null ? "<div class='sb-gvm-dong " + (sauGiao < -1e-9 ? "do" : "") + "'><span>Còn lại sau lần giao này</span><b>" + vi(sauGiao) + " " + esc(m.DonVi || "") + "</b></div>" : ""));
            } else {
                g("slphu").attr("class", "phu").text(g("da").val() ? "Giao tự do: nhập số lượng + đơn giá công để tính giờ công." : "");
                g("pkh").html(g("da").val() ? "<div class='sb-gvm-trong'><div class='sb-gvm-canh'><i class='fas fa-info-circle'></i> Giao tự do — không theo mục kế hoạch. Theo nguyên tắc «nhập việc không ràng buộc» vẫn giao được; nên chọn mục kế hoạch để theo dõi khối lượng.</div></div>" : "<div class='sb-gvm-trong'>Chọn dự án và mục kế hoạch.</div>");
            }
            veKn(); kiemNut();
        }

        function kiemNut() {
            var x = giaoLanNay();
            var du = g("da").val() && g("ns").val() && g("ten").val().trim() && g("tu").val() && g("den").val() && g("kq").val().trim() &&
                (!st.mucKH || (x.sl != null && x.sl > 0)) && !(x.sl != null && isNaN(x.sl)) && !st.dangLuu;
            g("luu").prop("disabled", !du);
            g("slbb").prop("hidden", !st.mucKH);   // 14/12/2026: số lượng chỉ bắt buộc khi đã chọn mục kế hoạch — dấu * theo đúng điều kiện
        }

        function taiTep(thuMuc) {
            if (!st.tep.length || typeof FormData === "undefined") return $.Deferred().resolve().promise();
            var fd = new FormData(); fd.append("FolderName", thuMuc); st.tep.forEach(function (f) { fd.append("file", f); });
            return $.ajax({ type: "POST", url: "/Home/UploadFile", contentType: false, processData: false, data: fd, global: false })
                .then(function (r) { return r && r.IsSuccess ? r : $.Deferred().reject((r && r.Message) || "Không tải được tệp đính kèm.").promise(); },
                      function () { return $.Deferred().reject("Không tải được tệp đính kèm.").promise(); });
        }

        function luu() {
            if (st.dangLuu) return;
            var x = giaoLanNay(), tu = g("tu").val(), den = g("den").val();
            if (den < tu) { bao("Hạn hoàn thành phải từ ngày bắt đầu trở đi.", "error"); return; }
            var m = st.mucKH, nsTen = g("ns").find("option:selected").text();
            var thuMuc = uuid();
            var dl = {
                DuAnId: g("da").val(), LoaiCongViecId: g("loai").val() || null, NguoiId: g("ns").val(), TenCongViec: g("ten").val().trim(),
                DmCongViecId: m ? m.DmCongViecId : null, DonVi: (g("dv").val() || "").trim() || null,
                KhoiLuong: x.sl != null && isFinite(x.sl) ? x.sl : null, GioMoiDonVi: x.dg != null && isFinite(x.dg) ? x.dg : null,
                TuNgay: tu, DenNgay: den, MucUuTien: (g("uu").data("nd") || {}).UuTien || 2,
                KetQuaCanDat: g("kq").val().trim(), ThuMucTep: st.tep.length ? thuMuc : null
            };
            st.dangLuu = true; kiemNut(); g("luu").html("<i class='fas fa-spinner fa-spin'></i>Đang giao…");
            taiTep(thuMuc).then(function () {
                return $.ajax({ url: LUU, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", global: false, data: JSON.stringify(dl) })
                    .then(function (r) { return r && r.IsSuccess ? r : $.Deferred().reject((r && r.Message) || "Không giao được việc.").promise(); },
                          function () { return $.Deferred().reject("Mất kết nối, hãy thử lại.").promise(); });
            }).then(function (r) {
                var kq = $.extend({ CongViecId: r.CongViecId, DuAnId: dl.DuAnId, NguoiId: dl.NguoiId, TenCongViec: dl.TenCongViec, DmCongViecId: dl.DmCongViecId, KhoiLuong: dl.KhoiLuong }, (r.Data && r.Data[0] && r.Data[0][0]) || {});
                if (window.SBNhanDien && kq.CongViecId) SBNhanDien.luuMoi({ CongViecId: kq.CongViecId }, g("uu"));   // 15/12/2026: độ khó + tác động
                // 14/12/2026 — P0-C: máy chủ lùi ngày bắt đầu (sớm hơn mức cho phép) → báo rõ, không đổi âm thầm
                var lui = r.NgayLui ? " Ngày bắt đầu sớm hơn mức cho phép nên đã được đổi: " + r.NgayLui + "." : "";
                if (r.CanhBao) bao(r.CanhBao + lui, "warning");
                else if (lui) bao("Đã giao việc «" + dl.TenCongViec + "» cho " + nsTen.split(" — ")[0] + "." + lui, "warning");
                else bao("Đã giao việc «" + dl.TenCongViec + "» cho " + nsTen.split(" — ")[0] + " — đã xác nhận, người được giao nhận thông báo.");
                try { window.dispatchEvent(new CustomEvent("sb:giaoviec-moi", { detail: kq })); } catch (e) { }
                if (typeof opt.khiXong === "function") try { opt.khiXong(kq); } catch (e) { }
                dong();
            }, function (msg) {
                st.dangLuu = false; g("luu").html("<i class='fas fa-check' aria-hidden='true'></i>Giao việc"); kiemNut(); bao(msg, "error");
            });
        }
        return _dangMo;
    }

    function coQuyen() { return khoiTao().then(function (k) { return k.coQuyen; }, function () { return false; }); }

    /* nút khai báo data-sb-giaoviec-moi: hiện khi có thẩm quyền */
    function ganNut(root) {
        var $b = $(root || document).find("[data-sb-giaoviec-moi]").not("[data-sb-gvm-gan]");
        if (!$b.length) return;
        $b.attr("data-sb-gvm-gan", "1");
        coQuyen().then(function (ok) { if (ok) $b.prop("hidden", false).removeClass("d-none"); else $b.remove(); });
    }
    $(document).on("click", "[data-sb-giaoviec-moi]", function (e) {
        e.preventDefault(); var $t = $(this);
        mo({ duAnId: $t.attr("data-du-an-id") || null, keHoachCvId: $t.attr("data-ke-hoach-cv-id") || null, nguoiId: $t.attr("data-nguoi-id") || null });
    });
    $(function () { ganNut(document); });

    window.SBGiaoViecMoi = { mo: mo, coQuyen: coQuyen, ganNut: ganNut };
})();
