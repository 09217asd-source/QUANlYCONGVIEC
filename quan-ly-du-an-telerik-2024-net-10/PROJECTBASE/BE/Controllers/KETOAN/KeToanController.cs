using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.KETOAN
{
    // api/ketoan/* — phân hệ Kế toán. Hiện có: sổ TSCĐ/CCDC (KT_TSCD) + đồng bộ từ Quản lý tài sản.
    // Đường dẫn trùng URL_API.KT_TSCD_* phía FE (ketoan/tscd-list|tscd-save|tscd-delete|tscd-sync).
    [Route("api/ketoan")]
    [ApiController]
    public class KeToanController : BaseController<KeToanController>
    {
        private readonly IKeToanTscdService _tscd;
        private readonly IKeToanSoSachService _ss;
        private readonly INhomDoanhThuService _ndt;
        public KeToanController(IKeToanTscdService tscd, IKeToanSoSachService ss, INhomDoanhThuService ndt) { _tscd = tscd; _ss = ss; _ndt = ndt; }

        private IActionResult Tra<TD>(MODELS.BaseResponse<TD> kq, string ten)
        {
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }

        [HttpPost, Route("tscd-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult TscdList(KtTscdListRequest request) => Tra(_tscd.List(request ?? new KtTscdListRequest()), "tscd-list");

        [HttpPost, Route("tscd-save")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult TscdSave(KtTscdSaveRequest request) => Tra(_tscd.Save(request), "tscd-save");

        [HttpPost, Route("tscd-delete")]
        [AttributePermission(Action = ActionType.XOA, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult TscdDelete(KtIdRequest request) => Tra(_tscd.Delete(request?.Id ?? System.Guid.Empty), "tscd-delete");

        [HttpPost, Route("tscd-sync")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (GHI sổ TSCĐ)
        public IActionResult TscdSync(KtCheDoRequest request) => Tra(_tscd.Sync(request?.CheDo), "tscd-sync");
    
        // ===== Sổ sách (30/11/2026): trước chỉ mock demo có các route này =====
        private IActionResult Bat<TD>(System.Func<MODELS.BaseResponse<TD>> f, string ten)
        {
            try { return Tra(f(), ten); }
            catch (System.Exception ex) { LogError("ketoan/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("taikhoan-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult TaiKhoanList() => Bat(() => _ss.TaiKhoan(), "taikhoan-list");

        [HttpPost, Route("buttoan-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult ButToanList(KtKyRequest request) => Bat(() => _ss.ButToanList(request ?? new KtKyRequest()), "buttoan-list");

        [HttpPost, Route("buttoan-save")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult ButToanSave([FromBody] System.Text.Json.JsonElement payload) => Bat(() => _ss.ButToanSave(payload), "buttoan-save");

        [HttpPost, Route("buttoan-delete")]
        [AttributePermission(Action = ActionType.XOA, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult ButToanDelete(KtIdRequest request) => Bat(() => _ss.ButToanDelete(request?.Id ?? System.Guid.Empty), "buttoan-delete");

        [HttpPost, Route("socai")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult SoCai(KtKyRequest request) => Bat(() => _ss.SoCai(request ?? new KtKyRequest()), "socai");

        [HttpPost, Route("giathanh")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult GiaThanh(KtKyRequest request) => Bat(() => _ss.GiaThanh(request ?? new KtKyRequest()), "giathanh");

        [HttpPost, Route("bctc")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult BaoCao(KtKyRequest request) => Bat(() => _ss.BaoCao(request ?? new KtKyRequest()), "bctc");

        [HttpPost, Route("khauhao-ghiso")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult KhauHaoGhiSo(KtKhauHaoRequest request) => Bat(() => _ss.KhauHaoGhiSo(request), "khauhao-ghiso");

        [HttpPost, Route("ketchuyen")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (GHI bút toán kết chuyển)
        public IActionResult KetChuyen(KtKetChuyenRequest request) => Bat(() => _ss.KetChuyen(request), "ketchuyen");

        // Phase 11: ghi nhận HĐ thu trước vào 3387 + phân bổ tháng 3387 → 5113
        [HttpPost, Route("phanbo-doanhthu")]
        [AttributePermission(Action = ActionType.THEMMOI, Controller = "quanlyduan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (GHI bút toán) — như FE QuanLyDuAn.Dv_PhanBoDoanhThu (Quyen2().IsThem)
        public IActionResult PhanBoDoanhThu(KtKhauHaoRequest request) => Bat(() => _ss.PhanBoDoanhThu(request), "phanbo-doanhthu");

        // Phase 14: ghi sổ hóa đơn đã lập (5111/5113 theo nhóm doanh thu, 1331/331) + báo cáo quản trị theo khách hàng / nhóm doanh thu
        [HttpPost, Route("ghiso-hoadon")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult GhiSoHoaDon(KtKyRequest request) => Bat(() => _ss.GhiSoHoaDon(request ?? new KtKyRequest()), "ghiso-hoadon");

        [HttpPost, Route("quantri")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult QuanTri(KtKyRequest request) => Bat(() => _ss.QuanTri(request ?? new KtKyRequest()), "quantri");

        // Phase 15: danh mục nhóm doanh thu
        [HttpPost, Route("nhomdt-list")][AttributePermission(Action = ActionType.XEM, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng gọi được (sổ sách / báo cáo kế toán)
        public IActionResult NhomDtList() => Bat(() => _ndt.DanhSach(), "nhomdt-list");
        [HttpPost, Route("nhomdt-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult NhomDtLuu(NhomDoanhThuRow r) => Bat(() => _ndt.Luu(r), "nhomdt-luu");
        [HttpPost, Route("nhomdt-xoa")][AttributePermission(Action = ActionType.XOA, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult NhomDtXoa(KtIdRequest r) => Bat(() => _ndt.Xoa(r?.Id ?? System.Guid.Empty), "nhomdt-xoa");
    }
}
