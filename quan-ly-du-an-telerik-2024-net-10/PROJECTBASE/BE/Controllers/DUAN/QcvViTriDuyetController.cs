using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN.QUANLYCONGVIEC;
using REPONSITORY.HETHONG;

namespace BE.Controllers.DUAN
{
    // api/qcv-vitri-duyet/* — vị trí chọn nhanh + người duyệt hoàn thành công việc chính (Phase 22, 30/11/2026)
    [Route("api/qcv-vitri-duyet")]
    [ApiController]
    public class QcvViTriDuyetController : BaseController<QcvViTriDuyetController>
    {
        private readonly IQcvViTriDuyetService _svc; private readonly INotificationHub _hub;
        public QcvViTriDuyetController(IQcvViTriDuyetService svc, INotificationHub hub) { _svc = svc; _hub = hub; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("qcv-vitri-duyet/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        // 01/12/2026: Phân việc — số trên các ô lọc nhanh (Quá hạn / Hôm nay / 7 ngày / Không hạn / Tôi giao) theo tab đang chọn
        [HttpPost, Route("pv-dem-nhanh")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult PvDemNhanh(PvDemReq r) => Bat(() => _svc.PhanViecDemNhanh(r ?? new PvDemReq()), "pv-dem-nhanh");
        // 03/12/2026: bộ lọc đã lưu dùng chung (riêng tôi / phòng ban / toàn công ty)
        [HttpPost, Route("boloc-ds")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BoLocDs(BoLocReq r) => Bat(() => _svc.BoLocDanhSach(r?.ManHinh), "boloc-ds");
        [HttpPost, Route("boloc-luu")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BoLocLuu(BoLocReq r) => Bat(() => _svc.BoLocLuu(r ?? new BoLocReq()), "boloc-luu");
        [HttpPost, Route("boloc-xoa")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BoLocXoa(BoLocReq r) => Bat(() => _svc.BoLocXoa(r?.Id ?? System.Guid.Empty), "boloc-xoa");
        // 01/12/2026: bật / tắt nhận bản tin việc 8h sáng
        [HttpPost, Route("bantin-nhan")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BanTinNhan(BanTinNhanReq r) => Bat(() => _svc.BanTinNhan(r?.Nhan), "bantin-nhan");
        public class BanTinNhanReq { public bool? Nhan { get; set; } }
        // 03/12/2026: Phân việc — tổng số việc từng nhóm khi "Nhóm theo"
        [HttpPost, Route("pv-dem-nhom")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult PvDemNhom(PvDemReq r) => Bat(() => _svc.PhanViecDemNhom(r ?? new PvDemReq()), "pv-dem-nhom");
        // 01/12/2026: mức ưu tiên công việc
        [HttpPost, Route("uu-tien")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult UuTien(UuTienReq r) => Bat(() => _svc.DatUuTien(r?.CongViecId ?? System.Guid.Empty, r?.Muc ?? 1), "uu-tien");
        public class UuTienReq { public System.Guid CongViecId { get; set; } public int Muc { get; set; } }
        // 01/12/2026: Xử lý công việc — thao tác nhanh
        [HttpPost, Route("xl-chitiet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlChiTiet(XlReq r) => Bat(() => _svc.XlChiTiet(r?.CongViecId ?? System.Guid.Empty), "xl-chitiet");
        [HttpPost, Route("xl-capnhat")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlCapNhat(XlReq r) => Bat(() => _svc.XlCapNhat(r ?? new XlReq()), "xl-capnhat");
        [HttpPost, Route("xl-themchitiet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlThemChiTiet(XlReq r) => Bat(() => _svc.XlThemChiTiet(r ?? new XlReq()), "xl-themchitiet");
        [HttpPost, Route("xl-trinhduyet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlTrinhDuyet(XlReq r) => Bat(() => _svc.XlTrinhDuyet(r ?? new XlReq()), "xl-trinhduyet");
        [HttpPost, Route("xl-doitrangthai")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlDoiTrangThai(XlReq r) => Bat(() => _svc.XlDoiTrangThai(r ?? new XlReq()), "xl-doitrangthai");
        [HttpPost, Route("vieccon-daxoa")][AttributePermission(Action = ActionType.NONE)]   // 15/12/2026: quyền kiểm trong SP
        public IActionResult ViecConDaXoa(KlReq r) => Bat(() => _svc.ViecConDaXoa(r ?? new KlReq()), "vieccon-daxoa");
        [HttpPost, Route("xl-xoachitiet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlXoaChiTiet(XlReq r) => Bat(() => _svc.XlXoaChiTiet(r ?? new XlReq()), "xl-xoachitiet");
        [HttpPost, Route("xl-ketqua")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlKetQua(XlReq r) => Bat(() => _svc.XlKetQua(r ?? new XlReq()), "xl-ketqua");
        [HttpPost, Route("xl-dinhkem")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlDinhKem(XlReq r) => Bat(() => _svc.XlDinhKem(r ?? new XlReq()), "xl-dinhkem");
        // 11/12/2026: khối lượng công việc + báo cáo nhanh (quyền kiểm trong sp_QCV_KHOILUONG theo sp_QCV_XL_ChiTiet_Quyen)
        // 11/12/2026: tổng quan công việc của tôi theo tháng (người = token)
        [HttpPost, Route("tongquan-canhan")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanCaNhan(TqReq r)
        {
            // 12/12/2026 khuya — chủ dự án «lọc được từng cá nhân nhân viên có lương của toàn công ty và có tài khoản đăng nhập»:
            // xem người khác chỉ khi CEO / toàn quyền Quản lý dự án (cùng điều kiện «Việc công ty»); không có quyền → báo lỗi, không lặng lẽ trả số của mình.
            var nguoi = (r?.UserName ?? "").Trim();
            if (nguoi.Length > 0 && !string.Equals(nguoi, HttpContext.User?.Identity?.Name, System.StringComparison.OrdinalIgnoreCase)
                && !QuanLyDuAnController.HasFullProjectControl(HttpContext))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.Unauthorized, "Bạn không có quyền xem công việc của người khác."));
            return Bat(() => _svc.TongQuanCaNhan(r?.Thang, nguoi.Length > 0 ? nguoi : null), "tongquan-canhan");
        }
        public class TqReq { public System.DateTime? Thang { get; set; } public string? UserName { get; set; } }
        [HttpPost, Route("tongquan-canhan-ds")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanCaNhanDs(TqReq r)
        {
            if (!QuanLyDuAnController.HasFullProjectControl(HttpContext)) return Ok(new ApiOkResponse(new object[0]));   // không quyền → danh sách rỗng, FE ẩn ô chọn
            return Bat(() => _svc.TongQuanCaNhanDsNguoi(r?.Thang), "tongquan-canhan-ds");
        }
        // 11/12/2026 tab «Việc đơn vị»: mở cho người đăng nhập — SP tự giới hạn phạm vi theo người (token); «Toàn công ty» chỉ khi CEO / toàn quyền Quản lý dự án
        [HttpPost, Route("tongquan-donvi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanDonVi(TqDvReq r) => Bat(() => _svc.TongQuanDonVi(r?.Thang, r?.PhamVi, r?.Ma, QuanLyDuAnController.HasFullProjectControl(HttpContext)), "tongquan-donvi");
        // 11/12/2026 hình 1.1.2 «Tổng quan – Leader dự án»: SP tự kiểm chủ trì / quản lý chấm công; «toàn công ty» = CEO / toàn quyền QLDA
        [HttpPost, Route("tongquan-duan")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanDuAn(TqDaReq r) => Bat(() => _svc.TongQuanDuAn(r?.DuAnId ?? System.Guid.Empty, r?.TuNgay, r?.DenNgay, QuanLyDuAnController.HasFullProjectControl(HttpContext)), "tongquan-duan");
        // 11/12/2026 hình 1.1.3 «Tổng quan – Quản lý dự án»: toàn công ty = CEO / toàn quyền QLDA, còn lại dự án mình chủ trì / quản lý chấm công (SP tự lọc)
        // 11/12/2026 hình 1.1.5 «Tổng quan – Toàn công ty (Ban Giám đốc)»: chỉ người toàn quyền dự án (SP tự chặn)
        // 11/12/2026 hình 1.1.5: chỉ toàn quyền dự án / Ban Giám đốc (SP tự chặn). Chủ dự án 11/12 khuya: «các quyền còn lại mọi người đang có giữ nguyên» → KHÔNG mở thêm cho tài chính
        [HttpPost, Route("tongquan-congty")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanCongTy(TqDaReq r) => Bat(() => _svc.TongQuanCongTy(r?.TuNgay, r?.DenNgay, QuanLyDuAnController.HasFullProjectControl(HttpContext)), "tongquan-congty");
        [HttpPost, Route("tongquan-qlda")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanQLDA(TqQlReq r) => Bat(() => _svc.TongQuanQLDA(r?.TuNgay, r?.DenNgay, QuanLyDuAnController.HasFullProjectControl(HttpContext), r?.LoaiDuAnId, r?.DuAnId, r?.LeaderId), "tongquan-qlda");
        // 11/12/2026 khuya — menu 2 lớp (mã NS + vai), BE/Helper/VaiNguoiDung.cs: chỉ của người đăng nhập, chỉ đọc
        [HttpPost, Route("vai-nguoidung")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult VaiNguoiDungApi() { try { return Ok(new ApiOkResponse(VaiNguoiDung.Doc(HttpContext))); } catch (System.Exception ex) { LogError("qcv-vitri-duyet/vai-nguoidung", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
        // 11/12/2026 hình 1.1.4 «Tổng quan – Trưởng phòng»: nhân sự = tôi + người có NguoiQuanLyId = tôi (SP tự kiểm)
        [HttpPost, Route("tongquan-phong")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongQuanPhong(TqDaReq r) => Bat(() => _svc.TongQuanPhong(r?.TuNgay, r?.DenNgay, r?.DuAnId), "tongquan-phong");
        public class TqQlReq { public System.DateTime? TuNgay { get; set; } public System.DateTime? DenNgay { get; set; } public System.Guid? LoaiDuAnId { get; set; } public System.Guid? DuAnId { get; set; } public System.Guid? LeaderId { get; set; } }
        // 11/12/2026 hình 19 «QLDA › 01. Tổng quan»: thấy mọi dự án = toàn quyền dự án / Kế toán (XemToanBoDuAn); tiền = CanViewProjectContract; còn lại SP tự thu hẹp fn_DUAN_TrongPhamVi
        [HttpPost, Route("qlda-tongquan")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult QldaTongQuan(QldaTqReq r) => Bat(() => _svc.QldaTongQuan(r?.Nam, QuanLyDuAnController.XemToanBoDuAn(HttpContext), QuanLyDuAnController.CanViewProjectContract(HttpContext), r?.LoaiDuAnId, r?.TrangThai, r?.PhongBanId, r?.PhamVi), "qlda-tongquan");
        // 11/12/2026 hình 20 «QLDA › 02. Thông tin dự án» — danh sách (cùng quy tắc phạm vi / tiền như qlda-tongquan)
        [HttpPost, Route("qlda-danhsach")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult QldaDanhSach(QldaDsReq r) => Bat(() => _svc.QldaDanhSach(r?.TuNgay, r?.DenNgay, QuanLyDuAnController.XemToanBoDuAn(HttpContext), QuanLyDuAnController.CanViewProjectContract(HttpContext), r?.TuKhoa, r?.PhongBanId, r?.NguoiPhuTrachId), "qlda-danhsach");
        // 11/12/2026 hình 21 «Thêm dự án mới»: Dịch vụ / Hạng mục chính + Phòng ban phụ trách (SP tự kiểm ceo / phạm vi dự án)
        [HttpPost, Route("qlda-thongtinthem")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult QldaThongTinThem(QldaTtReq r) => Bat(() => _svc.QldaThongTinThem(r?.Lenh ?? "doc", r?.DuAnId ?? System.Guid.Empty, r?.DichVu, r?.PhongBanId), "qlda-thongtinthem");
        // 11/12/2026 hình 26–29 «QLDA › 05. Báo cáo & Thống kê»: tonghop (hồ sơ + mốc việc) · baocao (danh sách báo cáo) · thongke (một dự án). Chỉ đọc.
        // Phạm vi / tiền như qlda-danhsach; nội dung báo cáo cần toàn bộ dự án hoặc quyền Xem «Tiến độ dự án» (không có → SP chỉ trả báo cáo dự án mình chủ trì / mình lập).
        [HttpPost, Route("qlda-baocaotk")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult QldaBaoCaoTk(QldaBctkReq r)
        {
            var toanBo = QuanLyDuAnController.XemToanBoDuAn(HttpContext);
            var xemBc = toanBo || AttributePermission.CoQuyen(HttpContext, "tiendoduan", ActionType.XEM);
            return Bat(() => _svc.QldaBaoCaoThongKe(r?.Lenh, r?.DuAnId, r?.TuNgay, r?.DenNgay, r?.Loai, r?.TrangThai, r?.TuKhoa, toanBo, QuanLyDuAnController.CanViewProjectContract(HttpContext), xemBc), "qlda-baocaotk");
        }
        public class QldaTtReq { public string? Lenh { get; set; } public System.Guid DuAnId { get; set; } public string? DichVu { get; set; } public System.Guid? PhongBanId { get; set; } }
        public class QldaBctkReq { public string? Lenh { get; set; } public System.Guid? DuAnId { get; set; } public System.DateTime? TuNgay { get; set; } public System.DateTime? DenNgay { get; set; } public string? Loai { get; set; } public string? TrangThai { get; set; } public string? TuKhoa { get; set; } }
        public class QldaDsReq { public System.DateTime? TuNgay { get; set; } public System.DateTime? DenNgay { get; set; } public string? TuKhoa { get; set; } public System.Guid? PhongBanId { get; set; } public System.Guid? NguoiPhuTrachId { get; set; } }
        public class QldaTqReq { public int? Nam { get; set; } public System.Guid? LoaiDuAnId { get; set; } public string? TrangThai { get; set; } public System.Guid? PhongBanId { get; set; } public string? PhamVi { get; set; } }
        public class TqDaReq { public System.Guid? DuAnId { get; set; } public System.DateTime? TuNgay { get; set; } public System.DateTime? DenNgay { get; set; } }
        public class TqDvReq { public System.DateTime? Thang { get; set; } public string? PhamVi { get; set; } public System.Guid? Ma { get; set; } }
        [HttpPost, Route("khoiluong")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult KhoiLuong(KlReq r) => Bat(() => _svc.KhoiLuong(r ?? new KlReq()), "khoiluong");
        // 11/12/2026: Thư viện công việc chuẩn (sp_DUAN_CongViecMau) — đọc mở cho người đăng nhập; quản trị = admin hoặc
        // Thêm/Cập nhật màn «Quy chế lương – thưởng & KPI» (quyền sẵn có, vai trò Hành chính + người được phân quyền), SP tự chặn lệnh ghi khi @iQuanTri = 0
        [HttpPost, Route("thuvien")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThuVien(KlReq r) => Bat(() => _svc.ThuVien(r ?? new KlReq(),
            AttributePermission.CoQuyen(HttpContext, "thongtinnhansu_quychekpi", ActionType.THEMMOI, ActionType.CAPNHAT)), "thuvien");
        // 11/12/2026: chốt việc định kỳ (xem: ceo · chủ trì · được phân công; chốt: ceo · chủ trì — kiểm trong sp_QCV_CHOTKY)
        [HttpPost, Route("chotky")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChotKy(KlReq r) => Bat(() => _svc.ChotKy(r ?? new KlReq()), "chotky");
        // 13/12/2026: «Còn bao nhiêu việc» (của tôi / nhóm tôi quản lý) + «Chép hôm qua» — chỉ đọc, phạm vi kiểm trong sp_QCV_ConLai
        [HttpPost, Route("conlai")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ConLai(KlReq r) => Bat(() => _svc.ConLai(r ?? new KlReq()), "conlai");
        // 14/12/2026: «Dọn việc tồn» — việc của người khác cần chức năng SYS_MENU «Công việc · Dọn việc tồn» (Cập nhật); không có thì chỉ việc của mình
        [HttpPost, Route("donviec")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DonViec(KlReq r) => Bat(() => _svc.DonViec(r ?? new KlReq(),
            AttributePermission.CoQuyen(HttpContext, "quanlycongviec_donvieccontroller", ActionType.CAPNHAT)), "donviec");
        [HttpPost, Route("xl-ghigio")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult XlGhiGio(XlReq r) => Bat(() => _svc.XlGhiGio(r ?? new XlReq()), "xl-ghigio");
        [HttpPost, Route("vitri-goiy")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ViTriGoiY(ViTriLuuReq r) => Bat(() => _svc.ViTriGoiY(r?.DuAnId), "vitri-goiy");
        [HttpPost, Route("vitri-danhsach")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ViTriDanhSach(ViTriLuuReq r) => Bat(() => _svc.ViTriDanhSach(r?.Loai, r?.Tim), "vitri-danhsach");
        [HttpPost, Route("vitri-luumuc")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ViTriLuuMuc(ViTriLuuReq r)
        {
            // 10/12/2026: vị trí khách hàng / dự án — BE kiểm cùng khoá FE (Thêm hoặc Cập nhật Quản lý công việc); trước chỉ FE kiểm. Công ty: service (quản trị).
            var loai = (r?.Loai ?? "").Trim().ToUpperInvariant();
            // 17/12/2026 P1 «một lối đặt vị trí dự án»: DỰ ÁN không còn theo quyền Quản lý công việc — sp_VITRI_LuuMuc kiểm dbo.fn_VITRI_DuAn_QuyenSua
            // (ceo ∨ Sửa «Theo dõi dự án» ∨ chủ trì ∨ người quản lý chấm công). Khách hàng giữ như cũ.
            if (loai == "KHACHHANG" && !AttributePermission.CoQuyen(HttpContext, "quanlycongviec", ActionType.THEMMOI, ActionType.CAPNHAT))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Bạn không có quyền sửa vị trí khách hàng."));
            return Bat(() => _svc.ViTriLuuMuc(r ?? new ViTriLuuReq()), "vitri-luumuc");
        }
        [HttpPost, Route("vitri-luu")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult ViTriLuu(ViTriLuuReq r) => Bat(() => _svc.ViTriLuu(r ?? new ViTriLuuReq()), "vitri-luu");
        [HttpPost, Route("duyet-lay")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetLay(DuyetHtReq r) => Bat(() => _svc.DuyetLay(r?.CongViecId ?? System.Guid.Empty), "duyet-lay");
        [HttpPost, Route("duyet-gan")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetGan(DuyetHtReq r)
        {
            // 10/12/2026: cùng khoá FE (Thêm hoặc Cập nhật Quản lý công việc) + service kiểm người liên quan việc
            if (!AttributePermission.CoQuyen(HttpContext, "quanlycongviec", ActionType.THEMMOI, ActionType.CAPNHAT))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Bạn không có quyền đổi người duyệt hoàn thành."));
            return Bat(() => _svc.DuyetGan(r ?? new DuyetHtReq()), "duyet-gan");
        }
        [HttpPost, Route("duyet-ghigio")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetGhiGio(DuyetHtReq r) => Bat(() => _svc.DuyetGhiGio(r ?? new DuyetHtReq()), "duyet-ghigio");
        [HttpPost, Route("duyet-nhanh")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetNhanh(DuyetHtReq r) => Bat(() => _svc.DuyetNhanh(r ?? new DuyetHtReq()), "duyet-nhanh");
        // 06/12/2026: chấm sao công việc (Độ khó + Kết quả) — quyền kiểm trong SP (người duyệt HT / quản lý / lãnh đạo / ceo chấm; người thực hiện đề xuất độ khó)
        // 15/12/2026: nhận diện nhanh công việc (ưu tiên / độ khó / tác động) — ds · uutien · dokho · tacdong · datmoi
        [HttpPost, Route("nhan-dien")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult NhanDien(NhanDienReq r) => Bat(() => _svc.NhanDien(r ?? new NhanDienReq()), "nhan-dien");
        [HttpPost, Route("sao-lay")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaoLay(SaoReq r) => Bat(() => _svc.SaoLay(r?.CongViecId ?? System.Guid.Empty), "sao-lay");
        [HttpPost, Route("sao-luu")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaoLuu(SaoReq r) => Bat(() => _svc.SaoLuu(r ?? new SaoReq()), "sao-luu");
        // 11/12/2026: điều chỉnh ngày hoàn thành việc đã xong — quyền + khoá tháng đã chi lương kiểm trong SP
        [HttpPost, Route("sua-ngay-ht")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult SuaNgayHT(SuaNgayHtReq r) => Bat(() => _svc.SuaNgayHT(r ?? new SuaNgayHtReq()), "sua-ngay-ht");
        [HttpPost, Route("tra-lai")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TraLai(DuyetHtReq r) => Bat(() => _svc.TraLai(r ?? new DuyetHtReq()), "tra-lai");
        [HttpPost, Route("duyet-moi-cuatoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetMoiCuaToi() => Bat(() => _svc.DuyetMoiCuaToi(), "duyet-moi-cuatoi");
        [HttpPost, Route("duyet-moi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetMoi(DuyetHtReq r) => Bat(() => _svc.DuyetMoi(r ?? new DuyetHtReq()), "duyet-moi");
        [HttpPost, Route("duyet-chitiet")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetChiTiet(DuyetHtReq r) => Bat(() => _svc.DuyetChiTiet(r?.CongViecId ?? System.Guid.Empty), "duyet-chitiet");
        [HttpPost, Route("gio-cuatoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult GioCuaToi() => Bat(() => _svc.GioCuaToi(), "gio-cuatoi");
        [HttpPost, Route("gio-nhanh")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult GioNhanh(DuyetHtReq r) => Bat(() => _svc.GioNhanh(r ?? new DuyetHtReq()), "gio-nhanh");
        [HttpPost, Route("test-cuatoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TestCuaToi() => Bat(() => _svc.TestCuaToi(), "test-cuatoi");
        [HttpPost, Route("test-xuly")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TestXuLy(DuyetHtReq r) => Bat(() => _svc.TestXuLy(r ?? new DuyetHtReq()), "test-xuly");
        [HttpPost, Route("dem-cuatoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DemCuaToi() => Bat(() => _svc.DemCuaToi(), "dem-cuatoi");
        [HttpPost, Route("binhluan-thongbao")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult BinhLuanThongBao(DuyetHtReq r)
        {
            try
            {
                var kq = _svc.BinhLuanThongBao(r ?? new DuyetHtReq());
                if (kq.Error || kq.Data == null) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                // Đẩy ngay cho người nhận đang online: Action GIAOVIEC = _Layout đọc lại khung Nhắc việc (thẻ «X nhắc bạn…» + nút mở việc)
                foreach (var ten in kq.Data.NguoiNhan)
                    try { _hub.SendMessage(new MODELS.BASE.MODELNotification { NguoiGui = HttpContext.User.Identity?.Name, NguoiNhan = ten, Message = "Bạn có bình luận mới", Action = "GIAOVIEC" }); } catch { }
                return Ok(new ApiOkResponse(new { kq.Data.SoNhac, kq.Data.SoTheoDoi }));
            }
            catch (System.Exception ex) { LogError("qcv-vitri-duyet/binhluan-thongbao", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("duyet-cuatoi")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult DuyetCuaToi() => Bat(() => _svc.DuyetCuaToi(), "duyet-cuatoi");
    }
}
