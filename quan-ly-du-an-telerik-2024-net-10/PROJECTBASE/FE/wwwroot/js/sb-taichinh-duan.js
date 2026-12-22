/* 03/12/2026 — TÀI CHÍNH DỰ ÁN (chi thưởng theo dự án · phân bổ trong dự án) + TÀI CHÍNH CÁ NHÂN — theo mẫu Figma «Tài chính»
   SBTaiChinhDuAn.mount(host, {duAnId}) · SBTaiChinhCaNhan.mount(host)
   Dữ liệu: POST /ChiPhiDuAn/LaiLoApi/{ct-ds|ct-chitiet|ct-luu|ct-lichsu|ct-phanbo|ct-congkhai|tc-canhan} → sp_DUAN_ChiThuong_* / sp_TaiChinhCaNhan
   08/12/2026: ct-phanbo = điều phối theo điểm đóng góp; ct-congkhai = mức công khai 0 ẩn/1 nội bộ/2 đến nhân viên (chỉ CEO / quyền lương)
   (DOCUMENTS/DuAn/chithuong_taichinhcanhan_03-12.sql). Công thức như mẫu: quản lý = %QL × A; còn lại chia theo điểm = giờ × mức phức tạp. */
(function (w, $) {
    "use strict";
    if (!$) return;
    var BE = w.SBDH_BE || "/ChiPhiDuAn/LaiLoApi/";
    function E(s) { return String(s == null ? "" : s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
    function so(v) { var n = Number(v); return isFinite(n) ? n : 0; }
    function tien(v) { return v == null || v === "" ? "" : Math.round(so(v)).toLocaleString("vi-VN"); }
    function pt(v, k) { return v == null || v === "" ? "" : so(v).toLocaleString("vi-VN", { minimumFractionDigits: k || 0, maximumFractionDigits: 2 }) + "%"; }
    function docSo(s) { s = String(s == null ? "" : s).trim().replace(/\s|đ|%/g, ""); if (!s) return null; if (/^-?[\d.]+,\d+$/.test(s)) s = s.replace(/\./g, "").replace(",", "."); else s = s.replace(/[.,](?=\d{3}(\D|$))/g, "").replace(",", "."); var n = Number(s); return isFinite(n) ? n : NaN; }
    function bao(ok, m) { var f = ok ? w.showSuccessNotify : w.showErrorNotify; if (typeof f === "function") f(m); else if (!ok) alert(m); }
    function api(ten, body) {
        return $.ajax({ url: BE + ten, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(body || {}), global: false })
            .then(function (r) { return r && r.Success ? r.Result : $.Deferred().reject((r && r.Message) || "Không thực hiện được.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    var TT = ["Nháp", "Đã chốt", "Đã chi"];
    // 12/12/2026 cấu hình thưởng động đợt 8–10: hệ số vai trò dự án (giống SP), tên cơ sở quỹ, phần giữ lại giải ngân theo điều kiện
    function hsVT(x) { return x.HeSoVaiTro == null || x.HeSoVaiTro === "" ? 1 : so(x.HeSoVaiTro); }
    var COSO = { THUCTHU: "Thực thu", DOANHTHUTHUAN: "Doanh thu nghiệm thu", LOINHUANGOP: "Lợi nhuận gộp" };
    var GLTT = { 1: "Đã giải ngân phần giữ lại", 2: "Không trả phần giữ lại" };
    var GLDK = { NGAY: "đủ số ngày sau chốt", THUDU: "dự án thu đủ công nợ", THUDU_HOAC_NGAY: "thu đủ công nợ hoặc đủ số ngày" };
    function dtApi(id, d) {
        return $.ajax({ url: "/ThongTinNhanSu/DtApi/" + id, type: "POST", contentType: "application/json; charset=utf-8", dataType: "json", data: JSON.stringify(d || {}), global: false })
            .then(function (j) { return j && j.IsSuccess !== false ? j.Data || {} : $.Deferred().reject((j && j.Message) || "Không thực hiện được.").promise(); },
                function () { return $.Deferred().reject("Mất kết nối máy chủ.").promise(); });
    }
    // 08/12/2026 — mức công khai chi thưởng: 0 ẩn (chỉ người lập) · 1 nội bộ (quản lý cấp trên) · 2 công khai đến nhân viên
    var CK = ["Ẩn", "Nội bộ", "Công khai"], CKI = ["eye-slash", "user-shield", "bullhorn"];

    /* =========================== TÀI CHÍNH DỰ ÁN =========================== */
    var D = { $r: null, ds: null, ct: null, dong: [], sua: false, tim: "", loc: "", nhom: "", dongNhom: {} };
    // 03/12: lọc nhanh (chip có số đếm) + gom nhóm (dòng nhóm có cộng nhóm) cho danh sách thống kê
    var LOC = [["", "Tất cả", function () { return true; }], ["chua", "Chưa lập", function (x) { return !x.ChiThuongId; }], ["0", "Nháp", function (x) { return x.ChiThuongId && so(x.TrangThai) === 0; }],
               ["1", "Đã chốt", function (x) { return x.ChiThuongId && so(x.TrangThai) === 1; }], ["2", "Đã chi", function (x) { return x.ChiThuongId && so(x.TrangThai) === 2; }], ["con", "Còn phải chi", function (x) { return so(x.ConLai) > 0; }]];
    var NHOM = { "": null, leader: function (x) { return String(x.Leader || "").trim() || "Chưa có leader"; }, tt: function (x) { return x.ChiThuongId ? TT[so(x.TrangThai)] : "Chưa lập"; } };
    // 04/12/2026: thứ tự nhóm — trạng thái theo quy trình; leader ABC, «Chưa có leader» cuối
    var THU_TT = ["Chưa lập"].concat(TT);
    function xepNhom(ten, a, b) {
        if (D.nhom === "tt") return THU_TT.indexOf(a) - THU_TT.indexOf(b);
        var ta = a === "Chưa có leader", tb = b === "Chưa có leader"; return ta !== tb ? (ta ? 1 : -1) : a.localeCompare(b, "vi");
    }
    function moDanhSach() {
        D.ct = null;
        D.$r.html("<div class='tcd'><div class='tcd-thanh'><h3><i class='fas fa-hand-holding-usd'></i>Tài chính dự án · chi thưởng</h3>" +
            "<input type='search' class='tcd-o' data-t='tim' placeholder='Tìm dự án / leader…' style='width:220px'>" +
            "<select class='tcd-o' data-t='nhom' aria-label='Gom nhóm'><option value=''>Không gom nhóm</option><option value='leader'>Nhóm theo leader</option><option value='tt'>Nhóm theo trạng thái</option></select>" +
            "<span class='tcd-phai'><span class='tcd-goiy'>Số tiền = KP nhân công chia thưởng (thực thu × tỷ lệ trích, sửa được trong chi tiết)</span>" +
            "<button type='button' class='tcd-nut' data-t='tai' title='Tải lại'><i class='fas fa-sync-alt'></i></button></span></div>" +
            "<div class='tcd-chips' role='group' aria-label='Lọc nhanh'></div>" +
            "<div class='tcd-bang-boc'><div style='padding:30px;text-align:center;color:var(--font-color,#6b7686)'><i class='fas fa-circle-notch fa-spin'></i> Đang tải…</div></div></div>");
        api("ct-ds", {}).done(function (r) { D.ds = (r && r.Data) || []; veDanhSach(); if (D.mo) { var id = D.mo; D.mo = null; moChiTiet(id); } })
            .fail(function (m) { D.$r.find(".tcd-bang-boc").html("<div style='padding:30px;color:var(--color-danger,#b42318)'>" + E(m) + "</div>"); });
    }
    function veDanhSach() {
        var t = D.tim.toLowerCase(), l0 = (D.ds || []).filter(function (x) { return !t || sbCo(((x.MaDuAn || "") + " " + (x.TenDuAn || "") + " " + (x.Leader || "") + " " + (x.TenLeader || "")), t); });
        D.$r.find("[data-t=nhom]").val(D.nhom);
        D.$r.find(".tcd-chips").html(LOC.map(function (c) { var n = l0.filter(c[2]).length; return "<button type='button' class='tcd-chip" + (D.loc === c[0] ? " is-on" : "") + "' data-loc='" + c[0] + "'" + (n || !c[0] ? "" : " disabled") + ">" + c[1] + " <b>" + n + "</b></button>"; }).join(""));
        var fLoc = (LOC.filter(function (c) { return c[0] === D.loc; })[0] || LOC[0])[2], l = l0.filter(fLoc), fNhom = NHOM[D.nhom];
        if (fNhom) l = l.slice().sort(function (a, b) { return xepNhom(D.nhom, String(fNhom(a)), String(fNhom(b))) || so(b.SoTien) - so(a.SoTien); });
        var tong = { g: 0, tien: 0, tu: 0, cl: 0 }, nhomTruoc = null, stt = 0;
        function dongNhom(k) {
            var ds = l.filter(function (x) { return fNhom(x) === k; }), c = ds.reduce(function (a, x) { a.g += so(x.SoGio); a.tien += so(x.SoTien); a.tu += so(x.DaTamUng); a.cl += so(x.ConLai); return a; }, { g: 0, tien: 0, tu: 0, cl: 0 });
            var an = !!D.dongNhom[D.nhom + "|" + k];
            return "<tr class='tcd-nhom tcd-nhom-bam' data-nk='" + E(k) + "' tabindex='0' aria-expanded='" + !an + "' title='Bấm để thu gọn / mở nhóm'><td colspan='7'><i class='fas fa-chevron-down tcd-mui' aria-hidden='true'></i>" + E(k) + " <span class='tcd-goiy'>(" + ds.length + ")</span></td><td class='n'>" + tien(c.g) + "</td><td class='n'>" + tien(c.tien) + "</td><td></td><td class='n'>" + tien(c.tu) + "</td><td class='n'>" + tien(c.cl) + "</td><td></td></tr>";
        }
        var h = "<table class='tcdb'><thead><tr><th rowspan='2' style='width:52px'>Stt</th><th rowspan='2'>Tên DA/CN thực hiện</th><th rowspan='2'>Leader</th><th colspan='4'>Tổng chức năng:</th><th colspan='5'>Chi tiết chi thưởng</th><th rowspan='2'>Trạng thái</th></tr>" +
            "<tr><th title='Việc chính ≤ 8 giờ dự kiến'>Đơn<br>giản</th><th title='8–40 giờ'>Trung<br>bình</th><th title='> 40 giờ'>Phức<br>tạp</th><th>Tổng<br>CN</th><th>Số giờ</th><th>Số tiền</th><th>%</th><th>Đã chi tạm<br>ứng</th><th>còn lại</th></tr></thead><tbody>";
        l.forEach(function (x) {
            if (fNhom && fNhom(x) !== nhomTruoc) { nhomTruoc = fNhom(x); h += dongNhom(nhomTruoc); }
            var i = stt++;
            tong.g += so(x.SoGio); tong.tien += so(x.SoTien); tong.tu += so(x.DaTamUng); tong.cl += so(x.ConLai);
            h += "<tr" + (fNhom && D.dongNhom[D.nhom + "|" + nhomTruoc] ? " class='tcd-an'" : "") + "><td class='c'>" + (i + 1) + "</td><td style='max-width:340px'><span class='sb-ma'>" + E(x.MaDuAn || "") + "</span><button type='button' class='tcd-lk sb-ten' data-ct='" + E(x.DuAnId) + "' title='" + E(x.MaDuAn + " — " + x.TenDuAn) + "'>" + E(x.TenDuAn || x.MaDuAn) + "</button></td><td>" + E(x.Leader || "") + "</td>" +
                "<td class='c'>" + so(x.CNDonGian) + "</td><td class='c'>" + so(x.CNTrungBinh) + "</td><td class='c'>" + so(x.CNPhucTap) + "</td><td class='c'>" + so(x.TongCN) + "</td>" +
                "<td class='n'>" + tien(x.SoGio) + "</td><td class='n'>" + tien(x.SoTien) + "</td><td class='n'>" + pt(x.TyLe) + "</td><td class='n'>" + tien(x.DaTamUng) + "</td><td class='n'>" + tien(x.ConLai) + "</td>" +
                "<td class='c'>" + (x.ChiThuongId ? "<span class='tcd-the t" + so(x.TrangThai) + "'>" + TT[so(x.TrangThai)] + "</span>" : "<span class='tcd-goiy'>chưa lập</span>") + "</td></tr>";
        });
        h += "<tr class='tcd-tong'><td colspan='3' class='c'>Tổng cộng</td><td></td><td></td><td></td><td></td><td class='n'>" + tien(tong.g) + "</td><td class='n'>" + tien(tong.tien) + "</td><td class='n'>" + pt(tong.tien && tong.g ? null : null) + "</td><td class='n'>" + tien(tong.tu) + "</td><td class='n'>" + tien(tong.cl) + "</td><td></td></tr></tbody></table>";
        D.$r.find(".tcd-bang-boc").html(l.length ? h : "<div style='padding:30px;color:var(--font-color,#6b7686)'>Không có dự án có giờ công / phân bổ.</div>");
    }
    function moChiTiet(id) {
        D.$r.html("<div class='tcd tcd-pb'><div class='tcd-thanh'><button type='button' class='tcd-nut' data-t='ve'><i class='fas fa-arrow-left'></i>Danh sách</button><h3><i class='fas fa-users-cog'></i>Phân bổ chi thưởng dự án</h3>" +
            "<span class='tcd-phai'></span></div><div class='tcd-loc'></div><div class='tcd-bang-boc'><div style='padding:30px;text-align:center;color:var(--font-color,#6b7686)'><i class='fas fa-circle-notch fa-spin'></i> Đang tính…</div></div>" +
            "<div class='tcd-goiy'>Quản lý (GĐ, Leader, kinh doanh…) nhận <b>% quản lý × A</b>; phần còn lại chia cho người thực hiện theo <b>điểm = số giờ công × mức phức tạp</b>. Ô nhập (tên, vai trò, % quản lý, số giờ, mức phức tạp, % trễ, đã tạm ứng) sửa trực tiếp — bấm đúp / Enter; ô tính tự tính lại theo công thức (xem thanh fx); <b>Lưu</b> ghi nhật ký, phục hồi được.</div></div>");
        api("ct-chitiet", { DuAnId: id }).done(function (r) {
            D.ct = r.DauTrang || {}; D.dong = (r.Dong || []).map(function (x) { return $.extend({}, x, { _goc: $.extend({}, x) }); }); D.sua = !!D.ct.LaGoiY; veChiTiet();
        }).fail(function (m) { D.$r.find(".tcd-bang-boc").html("<div style='padding:30px;color:var(--color-danger,#b42318)'>" + E(m) + "</div>"); });
    }
    function tinh() {
        var h = D.ct, A = so(h.QuyA), tlQL = 0, diemTH = 0;
        D.dong.forEach(function (x) { if (x.Xoa) return; if (x.LaQuanLy) tlQL += so(x.TyLeQuanLy); else diemTH += so(x.SoGio) * so(x.MucPhucTap) * hsVT(x); });
        // 12/12/2026 cấu hình thưởng động đợt 7 (giống sp_DUAN_ChiThuong_ChiTiet): dự án bật trọng số giờ/điểm KPI hoặc trừ lỗi nghiêm trọng →
        // điểm hiệu dụng = giờ × MPT × (tsG + tsD × KPI ÷ KPI trung bình) ÷ (tsG + tsD) × (1 − % trừ lỗi), quy về cùng tổng điểm (quỹ, % quản lý không đổi)
        if (h.Dot7Bat) {
            var tsG = so(h.TrongSoGio), tsD = so(h.TrongSoDiem), truL = so(h.TruLoiNghiemTrongPct), tranL = so(h.TranLoiNghiemTrongPct), kp = [], sGk = 0, sH = 0;
            var laTk = function (x) { return !x.Xoa && !x.LaQuanLy && x.TaiKhoanId; }, coKpi = function (x) { return x.DiemKPI != null && x.DiemKPI !== ""; };
            D.dong.forEach(function (x) { if (laTk(x) && coKpi(x)) kp.push(so(x.DiemKPI)); });
            var tb = kp.length ? kp.reduce(function (a, v) { return a + v; }, 0) / kp.length : 0;
            D.dong.forEach(function (x) {
                x._dhd = null; if (!laTk(x)) return;
                var g = so(x.SoGio) * so(x.MucPhucTap) * hsVT(x), hs = tsG + tsD > 0 && tb > 0 ? (tsG + tsD * (coKpi(x) ? so(x.DiemKPI) : tb) / tb) / (tsG + tsD) : 1;
                x.TruLoiNghiemTrongPct = Math.min(tranL, truL * so(x.SoLoiNghiemTrong)); x._dhd = g * hs * (1 - x.TruLoiNghiemTrongPct / 100); sGk += g; sH += x._dhd;
            });
            D.dong.forEach(function (x) { if (x._dhd != null) x._dhd = sH > 0 ? x._dhd * sGk / sH : 0; });
        }
        var R = A * (1 - tlQL / 100), diemTong = tlQL < 100 ? diemTH / (1 - tlQL / 100) : diemTH;
        D.dong.forEach(function (x) {
            if (x.LaQuanLy) { x.Diem = so(x.TyLeQuanLy) / 100 * diemTong; x.ThanhTien = Math.round(A * so(x.TyLeQuanLy) / 100); x.TyLeThucHien = so(x.TyLeQuanLy); }
            else { var d = h.Dot7Bat && x._dhd != null ? x._dhd : so(x.SoGio) * so(x.MucPhucTap) * hsVT(x); x.Diem = d; x.ThanhTien = diemTH ? Math.round(R * d / diemTH) : 0; x.TyLeThucHien = A ? x.ThanhTien * 100 / A : 0; }
            // 04/12/2026 (hình «Thưởng DA»): Thưởng = phần chia; % trễ = nhập tay hoặc gợi ý (giờ việc trễ hạn); Trừ = Thưởng × % trễ; Thành tiền = Thưởng − Trừ
            x.Thuong = x.ThanhTien; x.TyLeTreApDung = x.TyLeTre != null && x.TyLeTre !== "" ? so(x.TyLeTre) : so(x.TyLeTreGoiY);
            x.Tru = Math.round(so(x.Thuong) * x.TyLeTreApDung / 100); x.ThanhTien = so(x.Thuong) - x.Tru;
            x.ConLai = so(x.ThanhTien) - so(x.DaTamUng);
            // 12/12 đợt 7: giữ lại bảo hành — chi đợt 1 = Thành tiền × (100 − %), phần còn lại trả sau số ngày giải ngân
            x.ChiDot1 = Math.round(so(x.ThanhTien) * (100 - so(h.GiuLaiPct)) / 100); x.GiuLai = so(x.ThanhTien) - x.ChiDot1;
        });
        h.TongDiem = diemTong; h.TongTyLeQuanLy = tlQL;
        h.DaChi = D.dong.filter(function (x) { return !x.Xoa; }).reduce(function (a, x) { return a + so(x.DaTamUng); }, 0); h.ConLai = A - h.DaChi;
    }
    function veChiTiet() {
        tinh();
        var h = D.ct, tt = so(h.TrangThai);
        D.$r.find(".tcd-phai").html((h.LaGoiY ? "<span class='tcd-goiy'><b>Gợi ý</b> từ giờ công — chưa lưu</span>" : "<span class='tcd-the t" + tt + "'>" + TT[tt] + "</span>") +
            // 12/12/2026 (cấu hình thưởng động đợt 4–5): đã chốt → số lấy từ ảnh chụp bất biến lúc chốt (đổi tham số/tỷ lệ sau đó không làm đổi số)
            (h.TheoAnhChot ? "<a class='tcd-goiy' href='/ThongTinNhanSu/DiemDanhGia?tab=cs&duan=" + encodeURIComponent(h.DuAnId || D.duAnId || "") + "&ten=" + encodeURIComponent(h.TenDuAn || h.MaDuAn || "") + "' target='_blank' rel='noopener' title='Chốt lần " + E(h.AnhChotLan) + " lúc " + E(String(h.AnhChotNgay || "").slice(0, 16).replace("T", " ")) + " bởi " + E(h.AnhChotNguoi) + " — số giữ nguyên theo chính sách lúc chốt'><i class='fas fa-lock'></i> Theo chính sách đã chốt (lần " + E(h.AnhChotLan) + ")</a>" : "") +
            (h.Dot7Bat ? "<a class='tcd-goiy' href='/ThongTinNhanSu/DiemDanhGia?tab=cs&duan=" + encodeURIComponent(h.DuAnId || D.duAnId || "") + "&ten=" + encodeURIComponent(h.TenDuAn || h.MaDuAn || "") + "' target='_blank' rel='noopener' title='Phần thực hiện chia theo chính sách thưởng của dự án'><i class='fas fa-sliders-h'></i> Giờ " + so(h.TrongSoGio) + "% · KPI " + so(h.TrongSoDiem) + "%" + (so(h.TruLoiNghiemTrongPct) ? " · trừ " + so(h.TruLoiNghiemTrongPct) + "%/lỗi nghiêm trọng" : "") + "</a>" : "") +
            "<button type='button' class='tcd-nut' data-t='them'><i class='fas fa-plus'></i>Thêm người</button>" +
            "<button type='button' class='tcd-nut' data-t='phanbo' title='Điều phối kinh phí thưởng theo điểm đóng góp (điểm đánh giá tích luỹ / giờ công) trong kỳ'><i class='fas fa-balance-scale'></i>Điều phối theo điểm</button>" +
            (h.TheoAnhChot && so(h.GiuLaiPct) > 0 ? "<button type='button' class='tcd-nut' data-t='giulai' title='Phần thưởng giữ lại bảo hành / công nợ — giải ngân khi " + E(GLDK[h.GiuLaiDieuKien] || "đủ điều kiện") + "'><i class='fas fa-hourglass-half'></i>Giữ lại</button>" : "") +
            (h.ChiThuongId ? "<button type='button' class='tcd-nut' data-t='congkhai' title='Đặt mức công khai bảng chi thưởng — nhạy cảm, chỉ công khai khi cần'><i class='fas fa-bullhorn'></i>Công khai</button>" : "") +
            "<button type='button' class='tcd-nut' data-t='ls'><i class='fas fa-history'></i>Nhật ký</button>" +
            (tt < 1 ? "<button type='button' class='tcd-nut' data-t='chot'><i class='fas fa-lock'></i>Chốt</button>" : tt < 2 ? "<button type='button' class='tcd-nut' data-t='dachi'><i class='fas fa-money-check-alt'></i>Đánh dấu đã chi</button>" : "") +
            // 04/12/2026: nút chính «Lưu» đứng CUỐI (chuẩn chung)
            "<button type='button' class='tcd-nut is-chinh' data-t='luu'" + (D.sua ? "" : " disabled") + "><i class='fas fa-save'></i>Lưu</button>");
        // 04/12/2026 (phản hồi «xấu»): phần đầu thành lưới ô CÓ NHÃN — nhãn trên, số canh phải, đơn vị trong nhãn (không chữ «vnđ» đè số); tự xuống hàng theo độ rộng
        var o = function (nhan, gt, them, lop) { return "<label class='tcd-f" + (lop ? " " + lop : "") + "'><span>" + nhan + (lop && lop.indexOf("is-sua") >= 0 ? " <i class='fas fa-pen' aria-hidden='true'></i>" : "") + "</span><input class='tcd-o'" + (them || " readonly") + " value='" + E(gt == null ? "" : gt) + "'></label>"; };
        // thứ tự: chữ dài chiếm cả hàng, ô ngắn theo cặp; ô lẻ cuối giãn hết hàng (không chừa chỗ trống)
        D.$r.find(".tcd-loc").html(
            o("Tên dự án", h.TenDuAn, null, "is-rong") + o("Chủ đầu tư", h.ChuDauTu || "", null, "is-rong") + o("Mã dự án", h.MaDuAn) + o("Loại dự án", h.LoaiDuAn || "") +
            o((COSO[h.CoSoLoai] || "Thực thu") + " (đ)", tien(h.CoSoQuy != null ? h.CoSoQuy : h.ThucThu), h.CoSoLoai && h.CoSoLoai !== "THUCTHU" ? " readonly title='Cơ sở trích quỹ theo chính sách thưởng · thực thu " + tien(h.ThucThu) + " đ'" : null, "is-so") +
            o("Kp nhân công A (đ)" + (h.QuyANhapTay ? " · nhập tay" : ""), tien(h.QuyA), " data-a='QuyA' title='Trống = thực thu × tỷ lệ trích'", "is-so is-sua") +
            (h.QuyANhapTay ? "" : o("Tỷ lệ trích (%)", so(h.TyLeA), " data-a='TyLeA' title='A = thực thu × tỷ lệ trích'", "is-so is-sua")) +
            o("Đã chi tạm ứng (đ)", tien(h.DaChi), null, "is-so") + o("Kp còn lại (đ)", tien(h.ConLai), null, "is-so") +
            (so(h.GiuLaiPct) > 0 ? o("Giữ lại bảo hành " + so(h.GiuLaiPct) + "% (đ) · trả từ " + String(h.NgayTraGiuLai || "").slice(0, 10).split("-").reverse().join("/"),
                tien(D.dong.filter(function (x) { return !x.Xoa; }).reduce(function (a, x) { return a + so(x.GiuLai); }, 0)), " readonly title='Chính sách thưởng: giữ lại % chi thưởng dự án, trả sau số ngày giải ngân kể từ ngày chốt'", "is-so") : ""));
        var $ngan = D.$r.find(".tcd-loc > .tcd-f:not(.is-rong)"); if ($ngan.length % 2) $ngan.last().addClass("is-cuoi");
        var dong = D.dong.filter(function (x) { return !x.Xoa; }), T = { gio: 0, diem: 0, tl: 0, thuong: 0, tru: 0, tien: 0, tu: 0, cl: 0 };
        var b = "<table class='tcdb' data-sbx><thead><tr><th rowspan='2' style='width:52px'>Stt</th><th rowspan='2'>Người thực hiện</th><th rowspan='2'>Vai trò/nhiệm vụ</th><th colspan='6'>Mức đóng góp</th><th colspan='2'>Trễ hạn</th><th colspan='3'>Chi thưởng</th><th rowspan='2' class='sb-col-act' style='width:72px'>Thao tác</th></tr>" +
            "<tr><th>% quản lý</th><th>số giờ công</th><th>mức phức tạp</th><th>điểm</th><th>% thực hiện</th><th>Thưởng</th><th title='Trống = theo gợi ý: giờ việc trễ hạn / giờ việc của người trong dự án'>% trễ</th><th>Trừ</th><th>Thành tiền</th><th>Đã tạm ứng</th><th>còn lại</th></tr></thead><tbody>";
        dong.forEach(function (x, i) {
            var k = D.dong.indexOf(x), ds = function (f) { return x._goc && String(x._goc[f]) !== String(x[f]) ? " da-sua" : ""; };
            T.gio += x.LaQuanLy ? 0 : so(x.SoGio); T.diem += so(x.Diem); T.tl += so(x.TyLeThucHien); T.thuong += so(x.Thuong); T.tru += so(x.Tru); T.tien += so(x.ThanhTien); T.tu += so(x.DaTamUng); T.cl += so(x.ConLai);
            var tayTre = x.TyLeTre != null && x.TyLeTre !== "";
            var loiNT = h.Dot7Bat && so(x.TruLoiNghiemTrongPct) > 0 ? "<small class='tcd-dg' title='" + so(x.SoLoiNghiemTrong) + " lỗi «Nghiêm trọng» trong dự án → trừ " + pt(x.TruLoiNghiemTrongPct, 0) + " phần thưởng thực hiện (chính sách thưởng), phần trừ chia lại cho người khác'><i class='fas fa-bug'></i>" + so(x.SoLoiNghiemTrong) + " lỗi nghiêm trọng −" + pt(x.TruLoiNghiemTrongPct, 0) + "</small>" : "";
            var dg = x.DiemDongGop != null && x.DiemDongGop !== "" ? "<small class='tcd-dg' title='Điểm đóng góp → kinh phí điều phối'><i class='fas fa-balance-scale'></i>Điểm ĐG " + tien(x.DiemDongGop) + " → " + tien(x.SoTienPhanBo) + "đ</small>" : "";
            var ck = x.TaiKhoanId ? "<button type='button' class='tcd-ck c" + so(x.TrangThaiCK) + "' data-ck='" + k + "' title='Mức công khai với người này — bấm để đổi'><i class='fas fa-" + CKI[so(x.TrangThaiCK)] + "'></i>" + CK[so(x.TrangThaiCK)] + "</button>" : "";
            var hsv = !x.LaQuanLy && hsVT(x) !== 1 ? "<small class='tcd-dg' title='Hệ số vai trò dự án (chính sách thưởng) nhân vào điểm'><i class='fas fa-user-tag'></i>× " + hsVT(x).toLocaleString("vi-VN") + " vai trò</small>" : "";
            var glt = GLTT[so(x.GiuLaiTT)] ? "<small class='tcd-dg' title='" + E(GLTT[so(x.GiuLaiTT)]) + "'><i class='fas fa-" + (so(x.GiuLaiTT) === 1 ? "check" : "ban") + "'></i>" + E(GLTT[so(x.GiuLaiTT)]) + "</small>" : "";
            b += "<tr data-k='" + k + "'><td class='c'>" + (i + 1) + "</td><td class='sua" + ds("HoTen") + "' data-f='HoTen'>" + E(x.HoTen || "") + (x.TaiKhoanId ? "<span data-sb-hs='" + E(x.TaiKhoanId) + "' data-sb-hs-ten='" + E(x.HoTen || "") + "'></span>" : "") + ck + dg + loiNT + hsv + glt + "</td><td class='sua" + ds("VaiTro") + "' data-f='VaiTro'>" + E(x.VaiTro || "") + "</td>" +
                "<td class='c sua" + ds("TyLeQuanLy") + "' data-f='TyLeQuanLy' title='Có % quản lý = nhận % × A (không tính theo giờ)'>" + (x.LaQuanLy ? so(x.TyLeQuanLy) + "% x A" : "") + "</td>" +
                "<td class='n" + (x.LaQuanLy ? "" : " sua") + ds("SoGio") + "' data-f='SoGio'>" + (x.LaQuanLy ? "" : tien(x.SoGio)) + "</td>" +
                "<td class='c" + (x.LaQuanLy ? "" : " sua") + ds("MucPhucTap") + "' data-f='MucPhucTap'>" + (x.LaQuanLy ? "" : so(x.MucPhucTap)) + "</td>" +
                "<td class='n'>" + tien(x.Diem) + "</td><td class='n'>" + pt(x.TyLeThucHien, 2) + "</td><td class='n'>" + tien(x.Thuong) + "</td>" +
                "<td class='c sua" + ds("TyLeTre") + (tayTre ? "" : " is-goiy") + "' data-f='TyLeTre' title='" + (tayTre ? "Nhập tay — xoá trống để theo gợi ý (" + pt(x.TyLeTreGoiY, 1) + ")" : "Gợi ý theo giờ việc trễ hạn — gõ số để nhập tay") + "'>" +
                (x.TyLeTreApDung ? pt(x.TyLeTreApDung, 1) : "0%") + "</td>" +   // 04/12: gợi ý = chữ nghiêng nhạt, một dòng (không thêm dòng «gợi ý»)
                "<td class='n" + (x.Tru ? " tcd-tru" : "") + "'>" + (x.Tru ? tien(x.Tru) : "") + "</td><td class='n'" + (so(h.GiuLaiPct) > 0 ? " title='Chi đợt 1: " + tien(x.ChiDot1) + " đ · giữ lại: " + tien(x.GiuLai) + " đ'" : "") + "><b>" + tien(x.ThanhTien) + "</b></td>" +
                "<td class='n sua" + ds("DaTamUng") + "' data-f='DaTamUng'>" + tien(x.DaTamUng) + "</td><td class='n'>" + tien(x.ConLai) + "</td>" +
                "<td class='c sb-col-act'><button type='button' class='tcd-xoa' data-xoa='" + k + "' title='Xoá dòng'><i class='fas fa-trash-alt'></i></button></td></tr>";
        });
        b += "<tr class='tcd-tong'><td colspan='4' class='c'>Tổng cộng</td><td class='n'>" + tien(T.gio) + "</td><td></td><td class='n'>" + tien(T.diem) + "</td><td class='n'>" + pt(Math.round(T.tl), 0) + "</td><td class='n'>" + tien(T.thuong) + "</td><td></td><td class='n tcd-tru'>" + (T.tru ? tien(T.tru) : "") + "</td><td class='n'>" + tien(T.tien) + "</td><td class='n'>" + tien(T.tu) + "</td><td class='n'>" + tien(T.cl) + "</td><td class='sb-col-act'></td></tr></tbody></table>";
        D.$r.find(".tcd-bang-boc").html(b);
        if (w.sbHieuSuatGan) w.sbHieuSuatGan(D.$r.find(".tcd-bang-boc"));   // 15/12/2026: 📈 xem hiệu suất cạnh tên (chỉ người mình được xem)
        // 04/12/2026: thanh công thức fx (như Excel) — bấm / rê ô tính thấy công thức theo chữ cột; ô nhập ghi «ô nhập»
        if (!D.$r.find(".tcd-fx").length) D.$r.find(".tcd-bang-boc").before("<div class='tcd-fx' aria-live='polite'><b>fx</b><span>Bấm một ô để xem công thức. Ô tính (điểm, % thực hiện, Thưởng, Trừ, Thành tiền, còn lại) tự tính lại khi sửa ô nhập.</span></div>");
        var CT = { 7: "Điểm: quản lý = D × Σđiểm; thực hiện = E × F", 8: "% thực hiện = I ÷ Kp (Kp = kinh phí nhân công chia thưởng)", 9: "Thưởng: quản lý = D × Kp; thực hiện = Kp × (1 − ΣD) × G ÷ ΣG người thực hiện",
                   11: "Trừ = I × J", 12: "Thành tiền = I − K", 14: "còn lại = L − M" };
        D.$r.find("table.tcdb tbody tr[data-k]").each(function () { $(this).children("td").each(function (i) { if (CT[i + 1]) $(this).attr({ "data-cthuc": CT[i + 1], title: "ƒx  " + CT[i + 1] }); }); });
        // 04/12/2026: bảng kiểu Excel (sb-bang-excel.js) — Enter / F2 trên ô đang chọn KHÔNG được bấm lệnh đầu dòng (là «Xoá dòng»):
        // ô nhập → mở ô sửa của màn này (như bấm đúp); ô tính → không làm gì. Bắt ở pha capture, chạy trước bộ bảng Excel.
        var tbl = D.$r.find("table.tcdb")[0];
        if (tbl) tbl.addEventListener("keydown", function (e) {
            if ((e.key !== "Enter" && e.key !== "F2") || (e.target.closest && e.target.closest("input,textarea,select"))) return;
            var td = tbl.querySelector("td.sbx-o"); if (!td) return;
            e.preventDefault(); e.stopImmediatePropagation();
            if (td.classList.contains("sua")) suaO($(td));
        }, true);
    }
    function suaO($td) {
        if ($td.find("input").length) return;
        var x = D.dong[+$td.closest("tr").attr("data-k")], f = $td.attr("data-f"); if (!x || !f) return;
        if (x.LaQuanLy && (f === "SoGio" || f === "MucPhucTap")) return;
        var v = f === "TyLeTre" ? (x.TyLeTre != null && x.TyLeTre !== "" ? so(x.TyLeTre) : "") : f === "TyLeQuanLy" ? (x.LaQuanLy ? so(x.TyLeQuanLy) : "") : f === "DaTamUng" || f === "SoGio" ? tien(x[f]) : (x[f] == null ? "" : x[f]);
        $td.html("<input class='tcd-nhap' value='" + E(v) + "'" + (f === "TyLeQuanLy" ? " placeholder='% (trống = theo giờ)'" : f === "TyLeTre" ? " placeholder='gợi ý " + so(x.TyLeTreGoiY) + "%'" : "") + ">").find("input").focus().select();
    }
    function ghiO($i) {
        var $td = $i.closest("td"), x = D.dong[+$td.closest("tr").attr("data-k")], f = $td.attr("data-f"), v = $i.val();
        if (!x) return;
        if (f === "HoTen" || f === "VaiTro") x[f] = $.trim(v) || null;
        else {
            var n = docSo(v); if (n !== null && (isNaN(n) || n < 0)) { bao(false, "Giá trị không hợp lệ."); veChiTiet(); return; }
            if (f === "TyLeTre") { if (n > 100) { bao(false, "% trễ tối đa 100."); veChiTiet(); return; } x.TyLeTre = n; }
            else if (f === "TyLeQuanLy") { if (n > 100) { bao(false, "% quản lý tối đa 100."); veChiTiet(); return; } x.LaQuanLy = n != null && n > 0; x.TyLeQuanLy = x.LaQuanLy ? n : null; if (!x.LaQuanLy && x.MucPhucTap == null) x.MucPhucTap = 3; }
            else x[f] = n;
        }
        D.sua = true; veChiTiet();
    }
    function luu(trangThai) {
        var h = D.ct, tt = trangThai == null ? so(h.TrangThai) : trangThai;
        if (trangThai != null && !w.confirm(trangThai === 1 ? "Chốt phân bổ chi thưởng dự án này?" : "Đánh dấu đã chi thưởng? (sau đó chỉ ceo sửa được)")) return;
        var lyDo = trangThai == null ? w.prompt("Lý do / ghi chú lần lưu (không bắt buộc):", "") : null; if (lyDo === null && trangThai == null) return;
        var js = { QuyA: h.QuyANhapTay ? so(h.QuyA) : null, TyLeA: h.TyLeARieng ? so(h.TyLeA) : null, TrangThai: tt,
            Dong: D.dong.map(function (x, i) { return { Id: x.DongId || null, TaiKhoanId: x.TaiKhoanId || null, HoTen: x.HoTen, VaiTro: x.VaiTro, LaQuanLy: x.LaQuanLy ? 1 : 0, TyLeQuanLy: x.LaQuanLy ? so(x.TyLeQuanLy) : null,
                SoGio: x.LaQuanLy ? null : (so(x.SoGio) === so(x.SoGioTuDong) && x.DongId ? null : so(x.SoGio)), MucPhucTap: x.MucPhucTap, DaTamUng: x.DaTamUng, GhiChu: x.GhiChu, ThuTu: x.ThuTu || i + 1, Xoa: x.Xoa ? 1 : 0,
                TyLeTre: x.TyLeTre != null && x.TyLeTre !== "" ? so(x.TyLeTre) : null }; }) };
        if (!h.ChiThuongId) js.Dong = js.Dong.filter(function (d) { return !d.Xoa; });
        api("ct-luu", { DuAnId: h.DuAnId, DanhSach: JSON.stringify(js), LyDo: lyDo || null }).done(function () { bao(true, "Đã lưu phân bổ (có nhật ký)."); moChiTiet(h.DuAnId); }).fail(function (m) { bao(false, m); });
    }
    function nhatKy() {
        api("ct-lichsu", { DuAnId: D.ct.DuAnId }).done(function (l) {
            var TEN = { _TAO: "Lập phân bổ", QuyA: "Kp nhân công (A)", TyLeA: "Tỷ lệ trích", TrangThai: "Trạng thái", VaiTro: "Vai trò", TyLeQuanLy: "% quản lý", SoGio: "Số giờ", MucPhucTap: "Mức phức tạp", DaTamUng: "Đã tạm ứng", LaQuanLy: "Là quản lý", TyLeTre: "% trễ (trống = gợi ý)", _XOA: "Xoá dòng" };
            var h = "<table class='tcdb' style='font-size:13px'><thead><tr><th>Lúc</th><th>Người</th><th>Dòng</th><th>Ô</th><th>Trước</th><th>Sau</th><th>Lý do</th></tr></thead><tbody>" + (l || []).map(function (x) {
                return "<tr><td>" + E(String(x.NgaySua || "").replace("T", " ").slice(0, 16)) + "</td><td>" + E(x.TenNguoiSua || x.NguoiSua) + "</td><td>" + E(x.HoTen || "") + "</td><td>" + E(TEN[x.Truong] || x.Truong) + "</td><td>" + E(x.GiaTriCu || "") + "</td><td>" + E(x.GiaTriMoi || "") + "</td><td>" + E(x.LyDo || "") + "</td></tr>";
            }).join("") + "</tbody></table>";
            if (w.Swal && w.Swal.fire) w.Swal.fire({ title: "Nhật ký phân bổ", html: (l || []).length ? h : "Chưa có thay đổi.", width: 900, showCloseButton: true, confirmButtonText: "Đóng" });
            else alert((l || []).length + " lần sửa");
        }).fail(function (m) { bao(false, m); });
    }
    // 08/12/2026 — Điều phối theo điểm đóng góp: xem thử (Ghi=false) → xác nhận → ghi (Ghi=true)
    function phanBo() {
        var h = D.ct;
        api("ct-phanbo", { DuAnId: h.DuAnId, Ghi: false }).done(function (r) {
            var rows = (r && r.Dong) || [], m = (r && r.Dau) || {};
            if (!rows.length) { bao(false, "Chưa có điểm đóng góp / giờ công trong kỳ để điều phối."); return; }
            var dungDiem = so(m.DungDiem) === 1;
            var html = "<div class='tcd-goiy' style='margin-bottom:8px'>Chia theo <b>" + (dungDiem ? "điểm đóng góp (điểm đánh giá tích luỹ)" : "giờ công") + "</b> · Kinh phí nhân công A = <b>" + tien(m.QuyA) + " đ</b></div>" +
                "<table class='tcdb' style='font-size:13px'><thead><tr><th>Người</th><th>Điểm ĐG</th><th>Số giờ</th><th>Số tiền</th></tr></thead><tbody>" +
                rows.map(function (x) { return "<tr><td style='text-align:left'>" + E(x.HoTen || "") + "</td><td class='n'>" + tien(x.DiemDongGop) + "</td><td class='n'>" + tien(x.SoGio) + "</td><td class='n'><b>" + tien(x.SoTien) + "</b></td></tr>"; }).join("") +
                "</tbody></table>";
            function ghi() { api("ct-phanbo", { DuAnId: h.DuAnId, Ghi: true, LyDo: "Điều phối theo điểm đóng góp" }).done(function () { bao(true, "Đã điều phối theo điểm đóng góp (có nhật ký)."); moChiTiet(h.DuAnId); }).fail(function (mm) { bao(false, mm); }); }
            if (w.Swal && w.Swal.fire) w.Swal.fire({ title: "Điều phối theo điểm đóng góp", html: html, width: 760, showCancelButton: true, confirmButtonText: "Ghi vào phân bổ", cancelButtonText: "Đóng" }).then(function (res) { if (res && res.isConfirmed) ghi(); });
            else if (w.confirm("Ghi " + rows.length + " dòng điều phối theo điểm vào phân bổ?")) ghi();
        }).fail(function (m) { bao(false, m); });
    }
    // Công khai có kiểm soát (k = chỉ số dòng khi áp cho 1 người; null = cả bảng)
    function congKhai(k) {
        var h = D.ct; if (!h.ChiThuongId) { bao(false, "Hãy lưu phân bổ trước khi công khai."); return; }
        var mot = k != null ? D.dong[k] : null, nhan = mot ? "với «" + (mot.HoTen || "") + "»" : "cho TẤT CẢ nhân viên trong bảng";
        function dat(muc) {
            var lyDo = muc === 2 ? w.prompt("Công khai đến nhân viên là việc nhạy cảm. Lý do công khai (" + nhan + "):", "") : null;
            if (muc === 2 && lyDo === null) return;
            api("ct-congkhai", { Id: h.ChiThuongId, Muc: muc, TaiKhoanIds: mot && mot.TaiKhoanId ? mot.TaiKhoanId : null, LyDo: lyDo || ("Đặt mức công khai: " + CK[muc]) })
                .done(function (r) { bao(true, "Đã đặt mức «" + CK[so(r.Muc)] + "» cho " + so(r.SoDongCongKhai) + " người."); moChiTiet(h.DuAnId); })
                .fail(function (m) { bao(false, m); });
        }
        if (w.Swal && w.Swal.fire) w.Swal.fire({ title: "Mức công khai " + nhan, icon: "warning",
            html: "<div style='text-align:left;font-size:13.5px'>Ai được thấy bảng chi thưởng này:<br><br><b>Ẩn</b> — chỉ người lập / kế toán.<br><b>Nội bộ</b> — người quản lý cấp trên theo dõi.<br><b>Công khai</b> — đến từng nhân viên (mục «Thưởng của tôi»).</div>",
            showCancelButton: true, showDenyButton: true, confirmButtonText: "Công khai đến NV", denyButtonText: "Nội bộ cấp trên", cancelButtonText: "Ẩn", confirmButtonColor: "#17703a", denyButtonColor: "#1a4fa0" })
            .then(function (res) { if (res.isConfirmed) dat(2); else if (res.isDenied) dat(1); else if (res.dismiss === "cancel") dat(0); });
        else { var v = w.prompt("Mức công khai " + nhan + ": 0 (Ẩn) / 1 (Nội bộ) / 2 (Công khai đến NV)", "1"); if (v === null) return; var n = parseInt(v, 10); if (n >= 0 && n <= 2) dat(n); }
    }
    // 12/12/2026 cấu hình thưởng động đợt 10 — phần thưởng giữ lại: điều kiện (ngày / thu đủ công nợ), giải ngân · không trả · hoàn tác, mọi thao tác có lý do + lịch sử.
    // Quyền + điều kiện kiểm ở SQL sp_THUONG_GiuLai (ceo / kế toán; giải ngân trước điều kiện và hoàn tác chỉ ceo).
    function giuLai() {
        var h = D.ct, cho = {};
        function ngayVN(s) { return s ? String(s).slice(0, 10).split("-").reverse().join("/") : ""; }
        function ve(r) {
            var ds = r.Dong || [], sua = so(r.Quyen) >= 2, ls = r.LichSu || [];
            var tong = ds.reduce(function (a, x) { return a + so(x.GiuLai); }, 0), du = ds.filter(function (x) { return x.DuDieuKien && x.TrangThai == null; });
            var htm = "<div style='text-align:left;font-size:13.5px'><div style='margin-bottom:8px'>Điều kiện: <b>" + E({ NGAY: "đủ số ngày sau chốt", THUDU: "dự án thu đủ công nợ", THUDU_HOAC_NGAY: "thu đủ công nợ hoặc đủ số ngày" }[h.GiuLaiDieuKien] || h.GiuLaiDieuKien || "") + "</b> · giữ lại " + pt(h.GiuLaiPct) + " · tổng " + tien(tong) + " đ" +
                (du.length ? " · <b style='color:var(--success-color,#15803d)'>" + du.length + " người đủ điều kiện</b>" : "") + "</div>" +
                (ds.length ? "<div style='overflow:auto;max-height:52vh'><table class='tcdb' style='font-size:13px;min-width:620px'><thead><tr>" + (sua ? "<th style='width:36px'><input type='checkbox' data-gl-all aria-label='Chọn tất cả'></th>" : "") + "<th>Người</th><th>Thành tiền</th><th>Giữ lại</th><th>Điều kiện</th><th>Tình trạng</th></tr></thead><tbody>" +
                    ds.map(function (x, i) {
                        var tt = x.TrangThai == 1 ? "<span style='color:var(--success-color,#15803d)'><i class='fas fa-check'></i> Đã giải ngân</span>" : x.TrangThai == 2 ? "<span style='color:var(--danger-color,#b42318)'><i class='fas fa-ban'></i> Không trả</span>" : "Đang giữ";
                        return "<tr>" + (sua ? "<td class='c'><input type='checkbox' data-gl='" + i + "' aria-label='Chọn'></td>" : "") + "<td style='text-align:left'>" + E(x.HoTen || "") + (x.NghiViec ? " <small class='tcd-dg'>đã nghỉ việc</small>" : "") + "</td><td class='n'>" + tien(x.ThanhTien) + "</td><td class='n'><b>" + tien(x.GiuLai) + "</b></td>" +
                            "<td style='text-align:left'>" + (x.DuDieuKien ? "<i class='fas fa-check-circle' style='color:var(--success-color,#15803d)'></i> " : "<i class='far fa-clock'></i> ") + E(x.LyDoDieuKien || "") + (x.Han ? " <small class='tcd-dg'>hạn " + ngayVN(x.Han) + "</small>" : "") + "</td>" +
                            "<td style='text-align:left'>" + tt + (x.NgayGN ? "<small class='tcd-dg'>" + E(x.NguoiGN || "") + " " + ngayVN(x.NgayGN) + (x.LyDoGN ? " · " + E(x.LyDoGN) : "") + "</small>" : "") + "</td></tr>";
                    }).join("") + "</tbody></table></div>" : "<div style='padding:24px;text-align:center'>Phiếu chưa chốt hoặc không có phần giữ lại.</div>") +
                (sua && ds.length ? "<div style='display:flex;gap:8px;flex-wrap:wrap;align-items:center;margin-top:10px'><input class='tcd-o' data-gl-ly placeholder='Lý do (bắt buộc khi chưa đủ điều kiện / không trả / hoàn tác)' style='flex:1 1 260px;min-height:41px'>" +
                    "<button type='button' class='tcd-nut is-chinh' data-gl-l='GIAINGAN'><i class='fas fa-hand-holding-usd'></i>Giải ngân</button><button type='button' class='tcd-nut' data-gl-l='KHONGTRA'><i class='fas fa-ban'></i>Không trả</button>" +
                    (r.LaCeo ? "<button type='button' class='tcd-nut' data-gl-l='HOANTAC'><i class='fas fa-undo'></i>Hoàn tác</button>" : "") + "</div>" : "") +
                (ls.length ? "<details style='margin-top:10px'><summary style='cursor:pointer;min-height:32px'>Lịch sử (" + ls.length + ")</summary><div style='overflow:auto'><table class='tcdb' style='font-size:12.5px;min-width:560px'><thead><tr><th>Lúc</th><th>Người</th><th>Việc</th><th>Số tiền</th><th>Lý do</th></tr></thead><tbody>" +
                    ls.map(function (g) { return "<tr><td>" + ngayVN(g.Ngay) + "</td><td>" + E(g.Nguoi || "") + "</td><td>" + (g.TrangThai == 1 ? "Giải ngân" : "Không trả") + (g.IsDeleted ? " <small class='tcd-dg'>đã hoàn tác bởi " + E(g.NguoiHoanTac || "") + " " + ngayVN(g.NgayHoanTac) + (g.LyDoHoanTac ? ": " + E(g.LyDoHoanTac) : "") + "</small>" : "") + "</td><td class='n'>" + tien(g.SoTien) + "</td><td style='text-align:left'>" + E(g.LyDo || "") + "</td></tr>"; }).join("") + "</tbody></table></div></details>" : "") + "</div>";
            return htm;
        }
        function gan(box, r) {
            var $b = $(box);
            $b.on("change", "[data-gl-all]", function () { $b.find("[data-gl]").prop("checked", this.checked); });
            $b.on("click", "[data-gl-l]", function () {
                var l = this.getAttribute("data-gl-l"), ids = $b.find("[data-gl]:checked").map(function () { return (r.Dong[+this.getAttribute("data-gl")] || {}).DongId; }).get();
                if (!ids.length) { bao(false, "Chọn người trước."); return; }
                var nut = this; nut.disabled = true;
                dtApi("thuong-giulai", { Lenh: l, DuAnId: h.DuAnId, DongIds: ids, LyDo: $.trim($b.find("[data-gl-ly]").val()) || null })
                    .done(function (r2) { bao(true, { GIAINGAN: "Đã giải ngân ", KHONGTRA: "Đã ghi không trả ", HOANTAC: "Đã hoàn tác " }[l] + ids.length + " người (có lịch sử)."); r = r2; $b.html(ve(r2)); cho.doi = 1; })
                    .fail(function (m) { nut.disabled = false; bao(false, m); });
            });
        }
        dtApi("thuong-giulai", { Lenh: "DOC", DuAnId: h.DuAnId }).done(function (r) {
            if (w.Swal && w.Swal.fire) w.Swal.fire({ title: "Phần thưởng giữ lại", html: "<div data-gl-hop>" + ve(r) + "</div>", width: 980, showCloseButton: true, confirmButtonText: "Đóng",
                didOpen: function (p) { gan($(p).find("[data-gl-hop]")[0], r); } }).then(function () { if (cho.doi) moChiTiet(h.DuAnId); });
            else alert((r.Dong || []).length + " người có phần giữ lại");
        }).fail(function (m) { bao(false, m); });
    }
    function ganD() {
        D.$r.on("click", ".tcd-chip", function () { D.loc = String($(this).data("loc")); veDanhSach(); })
            .on("change", "[data-t=nhom]", function () { D.nhom = this.value; D.dongNhom = {}; veDanhSach(); })
            .on("click keydown", "tr.tcd-nhom-bam", function (e) {
                if (e.type === "keydown" && e.key !== "Enter" && e.key !== " ") return; e.preventDefault();
                var k = D.nhom + "|" + this.getAttribute("data-nk"), mo = !!D.dongNhom[k]; if (mo) delete D.dongNhom[k]; else D.dongNhom[k] = 1;
                $(this).attr("aria-expanded", mo).nextUntil("tr.tcd-nhom, tr.tcd-tong").toggleClass("tcd-an", !mo);
            })
            .on("input", "[data-t=tim]", function () { D.tim = this.value; veDanhSach(); })
            .on("click", "[data-t=tai]", moDanhSach).on("click", "[data-ct]", function () { moChiTiet(this.getAttribute("data-ct")); })
            .on("click", "[data-t=ve]", function () { if (D.sua && !D.ct.LaGoiY && !w.confirm("Bỏ các ô chưa lưu?")) return; moDanhSach(); })
            .on("click", "[data-t=luu]", function () { luu(null); }).on("click", "[data-t=chot]", function () { luu(1); }).on("click", "[data-t=dachi]", function () { luu(2); })
            .on("click", "[data-t=ls]", nhatKy)
            .on("click", "[data-t=giulai]", giuLai)
            .on("click", "[data-t=phanbo]", phanBo).on("click", "[data-t=congkhai]", function () { congKhai(null); })
            .on("click", ".tcd-ck", function (e) { e.stopPropagation(); congKhai(+$(this).attr("data-ck")); })
            .on("click", "[data-t=them]", function () { D.dong.push({ HoTen: "", VaiTro: "", LaQuanLy: false, SoGio: 0, MucPhucTap: 3, DaTamUng: 0, _goc: {} }); D.sua = true; veChiTiet(); })
            .on("click", "[data-xoa]", function () { var x = D.dong[+this.getAttribute("data-xoa")]; if (!x || !w.confirm("Xoá dòng «" + (x.HoTen || "") + "»?")) return; x.Xoa = true; D.sua = true; veChiTiet(); })
            .on("dblclick", "table.tcdb td.sua", function () { suaO($(this)); })
            .on("click", "table.tcdb tbody td", function () {
                var $td = $(this), ct = $td.attr("data-cthuc"), f = $td.attr("data-f"), $fx = D.$r.find(".tcd-fx span");
                $fx.text(ct ? ct + "   →   " + $.trim($td.text()) : f ? "Ô nhập — bấm đúp hoặc Enter để sửa: " + $.trim($td.text()) : $.trim($td.text()));
            })
            .on("keydown", "table.tcdb td.sua", function (e) { if (e.key === "Enter") suaO($(this)); })
            .on("keydown", "input.tcd-nhap", function (e) { if (e.key === "Enter" || e.key === "Tab") { e.preventDefault(); ghiO($(this)); } else if (e.key === "Escape") veChiTiet(); })
            .on("blur", "input.tcd-nhap", function () { if (document.body.contains(this)) ghiO($(this)); })
            .on("change", "[data-a]", function () {
                var f = this.getAttribute("data-a"), n = docSo(this.value); if (n !== null && (isNaN(n) || n < 0)) { bao(false, "Giá trị không hợp lệ."); return veChiTiet(); }
                if (f === "QuyA") { D.ct.QuyANhapTay = n != null; D.ct.QuyA = n != null ? n : Math.round(so(D.ct.CoSoQuy != null ? D.ct.CoSoQuy : D.ct.ThucThu) * so(D.ct.TyLeA) / 100); }
                else { D.ct.TyLeARieng = n != null; D.ct.TyLeA = n != null ? n : so(D.ct.TyLeMacDinh); D.ct.QuyA = Math.round(so(D.ct.CoSoQuy != null ? D.ct.CoSoQuy : D.ct.ThucThu) * so(D.ct.TyLeA) / 100); }
                D.sua = true; veChiTiet();
            });
    }
    w.SBTaiChinhDuAn = { mount: function (host, o) { D.$r = $(host); if (!D.$r.length) return; D.mo = o && o.duAnId; ganD(); moDanhSach(); }, mo: function (id) { if (D.$r) moChiTiet(id); } };

    /* =========================== TÀI CHÍNH CÁ NHÂN =========================== */
    var C = { $r: null, nam: new Date().getFullYear(), tk: null, tab: "canhan" };
    // 04/12/2026: thẻ chuyển «Tài chính cá nhân / Phòng quản lý» (hình Hiday)
    function theTab() {
        return "<span class='tcn-tab' role='tablist'>" + [["canhan", "fa-wallet", C.tenCn || "Tài chính cá nhân"], ["phong", "fa-users", "Phòng quản lý"]].map(function (t) {
            return "<button type='button' role='tab' data-tab='" + t[0] + "' class='tcn-tab-nut" + (C.tab === t[0] ? " is-on" : "") + "' aria-selected='" + (C.tab === t[0]) + "'><i class='fas " + t[1] + "'></i> " + t[2] + "</button>";
        }).join("") + "</span>";
    }
    function chonNam() {
        return "<select class='tcd-o' data-c='nam' aria-label='Năm'>" + [0, 1, 2].map(function (i) { var y = new Date().getFullYear() - i; return "<option" + (y === C.nam ? " selected" : "") + ">" + y + "</option>"; }).join("") + "</select>";
    }
    function bieuDo(ds, coTien) {
        var W = Math.max(720, ds.length * 90 + 80), H = 300, L = 48, R = coTien ? 56 : 16, T = 30, B = 46, w = W - L - R, h = H - T - B;
        var maxV = Math.max(1, Math.max.apply(null, ds.map(function (x) { return so(x.ViecKH); })));
        var maxT = Math.max(1, Math.max.apply(null, ds.map(function (x) { return so(x.ThuNhap) / 1e6; })));
        function tron(v) { var m = Math.pow(10, Math.floor(Math.log10(v))), k = v / m; return (k <= 1 ? 1 : k <= 2 ? 2 : k <= 5 ? 5 : 10) * m; }
        maxV = tron(maxV); maxT = tron(maxT);
        var bw = Math.min(56, w / ds.length * 0.5), g = "";
        for (var i = 0; i <= 5; i++) {
            var y = T + h - h * i / 5;
            g += "<line x1='" + L + "' x2='" + (W - R) + "' y1='" + y + "' y2='" + y + "' class='tcp-luoi'/><text x='" + (L - 6) + "' y='" + (y + 4) + "' text-anchor='end' class='tcp-truc'>" + Math.round(maxV * i / 5) + "</text>" +
                (coTien ? "<text x='" + (W - R + 6) + "' y='" + (y + 4) + "' class='tcp-truc'>" + (maxT * i / 5).toLocaleString("vi-VN", { maximumFractionDigits: 0 }) + "</text>" : "");
        }
        var diem = [];
        ds.forEach(function (x, i) {
            var cx = L + w * (i + 0.5) / ds.length, hk = h * so(x.ViecKH) / maxV, hx = h * so(x.ViecXong) / maxV, ten = x.UserName || x.HoTen || "";
            g += "<g><title>" + E((x.HoTen || ten) + ": " + so(x.ViecKH) + " việc KH · " + so(x.ViecXong) + " hoàn thành" + (x.ThuNhap != null ? " · thu nhập " + tien(x.ThuNhap) + " đ" : "")) + "</title>" +
                "<rect x='" + (cx - bw / 2) + "' y='" + (T + h - hk) + "' width='" + bw + "' height='" + hk + "' class='tcp-kh' rx='3'/>" +
                "<rect x='" + (cx - bw / 2) + "' y='" + (T + h - hx) + "' width='" + bw + "' height='" + hx + "' class='tcp-xong' rx='3'/></g>" +
                "<text x='" + cx + "' y='" + (H - B + 18) + "' text-anchor='middle' class='tcp-ten" + (x.LaToi ? " is-toi" : "") + "'>" + E(ten.length > 12 ? ten.slice(0, 11) + "…" : ten) + "</text>";
            if (coTien && x.ThuNhap != null) diem.push([cx, T + h - h * (so(x.ThuNhap) / 1e6) / maxT, x]);
        });
        if (diem.length > 1) g += "<polyline class='tcp-duong' points='" + diem.map(function (d) { return d[0] + "," + d[1]; }).join(" ") + "'/>";
        diem.forEach(function (d) { g += "<circle cx='" + d[0] + "' cy='" + d[1] + "' r='4' class='tcp-diem'><title>" + E((d[2].HoTen || d[2].UserName) + ": " + tien(d[2].ThuNhap) + " đ") + "</title></circle>"; });
        return "<div class='tcp-boc'><svg viewBox='0 0 " + W + " " + H + "' width='100%' preserveAspectRatio='xMidYMid meet' style='min-width:" + W + "px;max-height:340px' role='img' aria-label='Việc và thu nhập theo người'>" +
            "<text x='" + (L - 6) + "' y='10' text-anchor='end' class='tcp-truc'>việc</text>" + (coTien ? "<text x='" + (W - R + 6) + "' y='10' class='tcp-truc'>tr đồng</text>" : "") + g + "</svg></div>";
    }
    function vePhong() {
        C.$r.html("<div class='tcd tcd-cn'><div class='tcd-thanh'>" + theTab() + "<span class='tcd-phai'>" + chonNam() + "</span></div><div class='tcp'><div style='padding:30px;text-align:center'><i class='fas fa-circle-notch fa-spin'></i></div></div></div>");
        api("tc-phong", { Nam: C.nam }).done(function (r) {
            var d = r.Dau || {}, ds = r.Nguoi || [], co = !!d.XemThuNhap;
            var kh = ds.reduce(function (a, x) { return a + so(x.ViecKH); }, 0), xong = ds.reduce(function (a, x) { return a + so(x.ViecXong); }, 0);
            C.$r.find(".tcp").html(!ds.length ? "<div class='tcp-rong'>" + (d.PhongBan ? "Phòng " + E(d.PhongBan) + " chưa có việc trong năm " + C.nam + "." : "Tài khoản của bạn chưa gắn phòng ban.") + "</div>" :
                "<div class='tcp-dau'><b>" + E(d.PhongBan || "") + "</b> · năm " + C.nam + " · " + ds.length + " người · việc hoàn thành <b>" + xong + "</b>/" + kh +
                "<span class='tcp-chu'><i class='kh'></i>Tổng việc KH<i class='xong'></i>Tổng việc đã hoàn thành" + (co ? "<i class='duong'></i>Mức thu nhập" : "") + "</span></div>" + bieuDo(ds, co) +
                (co ? "" : "<div class='tcp-ghi'>Mức thu nhập của người khác chỉ hiện với người có quyền xem tài chính (Tài chính dự án › Xem tất cả).</div>"));
        }).fail(function (m) { C.$r.find(".tcp").html("<div style='padding:20px;color:var(--color-danger,#b42318)'>" + E(m) + "</div>"); });
    }
    function veCaNhan() {
        if (C.tab === "phong") return vePhong();
        // 04/12/2026: thanh đầu gọn — nhóm tab liền khối bên trái; Năm + Phiếu lương bên phải (khung hẹp: 2 hàng chia đều)
        C.$r.html("<div class='tcd tcd-cn'><div class='tcd-thanh'>" + theTab() + "<span class='tcd-phai'>" + chonNam() +
            "<a class='tcd-nut' href='/Luong/SoLuong' title='Sổ lương / phiếu lương'><i class='fas fa-file-invoice-dollar'></i>Phiếu lương</a></span></div>" +
            "<div class='tcn'><div class='tcn-trai'><div style='padding:30px;text-align:center'><i class='fas fa-circle-notch fa-spin'></i></div></div><div class='tcn-phai'></div></div></div>");
        api("tc-canhan", { Nam: C.nam, TaiKhoanXemId: C.tk }).done(function (r) {
            var t = r.Tong || {}, l = r.Thang || [], d = r.DuAn || [], hn = new Date();
            // 04/12/2026: đầu thẻ chuẩn — tiêu đề + dòng phụ bên trái, ô «Tổng năm» bên phải (thay tiêu đề HOA + số to đứng giữa)
            C.$r.find(".tcn-trai").html("<div class='tcn-dau'><div><h4>Lương và phụ cấp hằng tháng</h4><small>" + E(t.HoTen || "") + " · đến " + ("0" + hn.getDate()).slice(-2) + "/" + ("0" + (hn.getMonth() + 1)).slice(-2) + "/" + hn.getFullYear() + "</small></div>" +
                "<div class='tcn-tong' title='Tổng thu nhập năm'><small>Tổng năm " + C.nam + "</small><b>" + tien(t.LuongNam || 0) + "</b></div></div><table>" + l.map(function (m) {
                    return "<tr><td>Tháng " + ("0" + m.Thang).slice(-2) + "</td><td class='n'>" + (m.TongThuNhap != null ? tien(m.TongThuNhap) : "") + "</td><td class='dk'>" + (m.TongThuNhap == null ? "" : m.DaNhan ? "<i class='fas fa-check ok' title='Đã nhận'></i>" : "<i class='fas fa-check cho' title='Chưa chi'></i>") + "</td></tr>";
                }).join("") + "</table>");
            var tt = d.filter(function (x) { return !x.LaQuanLy; }), ql = d.filter(function (x) { return x.LaQuanLy; }), T = { tien: 0, tu: 0, cl: 0 };
            function nhom(ten, so_, ds) {
                if (!ds.length) return "";
                return "<tr class='tcd-nhom'><td class='c'>" + so_ + "</td><td>" + ten + "</td><td></td><td></td><td></td><td></td></tr>" + ds.map(function (x, i) {
                    T.tien += so(x.ThanhTien); T.tu += so(x.DaTamUng); T.cl += so(x.ConLai);
                    return "<tr><td class='c'>" + (i + 1) + "</td><td title='" + E(x.TenDuAn) + "'>" + E(x.MaDuAn) + " <span class='tcd-the t" + so(x.TrangThai) + "'>" + TT[so(x.TrangThai)] + "</span></td><td>" + E(x.VaiTro || "") + "</td><td class='n'>" + tien(x.ThanhTien) + "</td><td class='n'>" + tien(x.DaTamUng) + "</td><td class='n'>" + tien(x.ConLai) + "</td></tr>";
                }).join("");
            }
            var bang = "<table class='tcdb'><thead><tr><th rowspan='2' style='width:52px'>Stt</th><th rowspan='2'>Tên DA thực hiện</th><th rowspan='2'>Vai trò/nhiệm vụ</th><th colspan='3'>Chi tiết chi thưởng cá nhân</th></tr><tr><th>Thành tiền</th><th>Đã tạm ứng</th><th>còn lại</th></tr></thead><tbody>" +
                nhom("Trực tiếp thực hiện", "I", tt) + nhom("Quản lý", "II", ql);
            bang += "<tr class='tcd-tong'><td colspan='3' class='c'>tổng cộng</td><td class='n vang'>" + tien(T.tien) + "</td><td class='n vang'>" + tien(T.tu) + "</td><td class='n vang'>" + tien(T.cl) + "</td></tr></tbody></table>";
            C.$r.find(".tcn-phai").html("<div class='tcn-banner'><div><b>Thu nhập DA kế hoạch</b><span>" + tien(t.ThuongKeHoach || 0) + " đ</span></div><div><b>Đã nhận</b><span>" + tien(t.ThuongDaNhan || 0) + " đ</span></div><div><b>Còn lại</b><span>" + tien(t.ThuongConLai || 0) + " đ</span></div></div>" +
                "<div class='tcd-bang-boc' style='margin-top:14px'>" + (d.length ? bang : "<div style='padding:24px;color:var(--font-color,#6b7686)'>Chưa có phân bổ chi thưởng dự án nào có bạn (lập ở Tài chính dự án).</div>") + "</div>" +
                "<div class='tcn-ghi'>Tổng các dự án cá nhân này tham gia (có công việc). <span class='do'>Quản lý cấp trung (thực hiện + quản lý) hiện cả hai nhóm I và II.</span></div>");
        }).fail(function (m) { C.$r.find(".tcn-trai").html("<div style='padding:20px;color:var(--color-danger,#b42318)'>" + E(m) + "</div>"); });
    }
    w.SBTaiChinhCaNhan = {
        mount: function (host, o) {
            C.$r = $(host); if (!C.$r.length) return; C.tk = o && o.taiKhoanId || null; C.tenCn = o && o.tenCaNhan || null;   // 16/12: nhúng ở /Luong/ThuNhap › «Thưởng dự án»
            C.$r.on("change", "[data-c=nam]", function () { C.nam = +this.value; veCaNhan(); });
            C.$r.on("click", ".tcn-tab [data-tab]", function () { C.tab = this.getAttribute("data-tab"); veCaNhan(); });
            veCaNhan();
        }
    };
})(window, window.jQuery);
