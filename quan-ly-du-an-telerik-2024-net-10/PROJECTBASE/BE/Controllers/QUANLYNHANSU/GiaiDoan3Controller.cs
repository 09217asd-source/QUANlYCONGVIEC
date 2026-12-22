using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.GIAIDOAN3;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/nhansu3/* — Giai đoạn 3 (30/11/2026): kỹ năng, kỳ đánh giá, tuyển dụng
    // 10/12/2026: 7 route GHI (kỹ năng, chốt kỳ, tuyển dụng, ứng viên → tạo hồ sơ NS) trước NONE → xét quyền Thêm/Sửa «Thông tin nhân sự» như FE G3Api.
    //   ky-tinh giữ NONE (FE chỉ coi là ghi khi Ghi=true); route đọc giữ nguyên.
    [Route("api/nhansu3")]
    [ApiController]
    public class GiaiDoan3Controller : BaseController<GiaiDoan3Controller>
    {
        private readonly IGiaiDoan3Service _s;
        public GiaiDoan3Controller(IGiaiDoan3Service s) { _s = s; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("nhansu3/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("kynang-danhmuc")][AttributePermission(Action = ActionType.NONE)] public IActionResult A1() => Bat(() => _s.KyNangDanhMuc(), "kynang-danhmuc");
        [HttpPost, Route("kynang-danhmuc-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult A2(G3Request r) => Bat(() => _s.KyNangDanhMucLuu(r), "kynang-danhmuc-luu");
        [HttpPost, Route("kynang-matran")][AttributePermission(Action = ActionType.NONE)] public IActionResult A3() => Bat(() => _s.KyNangMaTran(), "kynang-matran");
        [HttpPost, Route("kynang-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult A4(G3Request r) => Bat(() => _s.KyNangLuu(r), "kynang-luu");
        [HttpPost, Route("ky-list")][AttributePermission(Action = ActionType.NONE)] public IActionResult B1() => Bat(() => _s.KyList(), "ky-list");
        [HttpPost, Route("ky-tinh")][AttributePermission(Action = ActionType.NONE)] public IActionResult B2(G3Request r) => Bat(() => _s.KyTinh(r), "ky-tinh");
        [HttpPost, Route("ky-chot")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult B3(G3Request r) => Bat(() => _s.KyChot(r), "ky-chot");
        [HttpPost, Route("td-dulieu")][AttributePermission(Action = ActionType.NONE)] public IActionResult C1() => Bat(() => _s.TuyenDungDuLieu(), "td-dulieu");
        [HttpPost, Route("td-dot-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult C2(G3Request r) => Bat(() => _s.DotLuu(r), "td-dot-luu");
        [HttpPost, Route("td-uv-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult C3(G3Request r) => Bat(() => _s.UngVienLuu(r), "td-uv-luu");
        [HttpPost, Route("td-uv-chuyen")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult C4(G3Request r) => Bat(() => _s.UngVienChuyen(r), "td-uv-chuyen");
        [HttpPost, Route("ns-thongke")][AttributePermission(Action = ActionType.NONE)] public IActionResult D1(G3Request r) => Bat(() => _s.NhanSuThongKe(r), "ns-thongke");   // 02/12/2026
        [HttpPost, Route("ns-tongquan")][AttributePermission(Action = ActionType.NONE)] public IActionResult D2(G3Request r) => Bat(() => _s.NhanSuTongQuan(r), "ns-tongquan");   // 06/12/2026 Tổng quan nhân sự (sp_HR_NhanSu_TongQuan)
        // 11/12/2026: rà mã nhân sự ↔ mã chấm công (sp_HR_NhanSu_MaChamCong tự kiểm Xem/Sửa «Thông tin nhân sự»); ghi cần Sửa như FE G3Api
        [HttpPost, Route("ns-macc-ds")][AttributePermission(Action = ActionType.NONE)] public IActionResult E1(G3Request r) => Bat(() => _s.NhanSuMaChamCong("ds", r), "ns-macc-ds");
        [HttpPost, Route("ns-macc-ls")][AttributePermission(Action = ActionType.NONE)] public IActionResult E2(G3Request r) => Bat(() => _s.NhanSuMaChamCong("ls", r), "ns-macc-ls");
        [HttpPost, Route("ns-macc-ap")][AttributePermission(Action = ActionType.CAPNHAT, Controller = "thongtinnhansu")] public IActionResult E3(G3Request r) => Bat(() => _s.NhanSuMaChamCong("ap", r), "ns-macc-ap");
        [HttpPost, Route("ns-macc-may-bo")][AttributePermission(Action = ActionType.NONE)] public IActionResult E5(G3Request r) => Bat(() => _s.NhanSuMaChamCong("may-bo", r), "ns-macc-may-bo");   // 11/12 chiều: SP kiểm Sửa/Duyệt «Quản lý chấm công»
        [HttpPost, Route("ns-macc-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT, Controller = "thongtinnhansu")] public IActionResult E4(G3Request r) => Bat(() => _s.NhanSuMaChamCong("phuchoi", r), "ns-macc-phuchoi");
        [HttpPost, Route("ns-macc-rb")][AttributePermission(Action = ActionType.NONE)] public IActionResult E6(G3Request r) => Bat(() => _s.NhanSuMaChamCong("rb", r), "ns-macc-rb");   // 11/12 tối: ràng buộc mã — SP sp_HR_NhanSu_MaRangBuoc kiểm quyền từng lệnh
        [HttpPost, Route("td-uv-taonhansu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtinnhansu")] public IActionResult C5(G3Request r) => Bat(() => _s.UngVienTaoNhanSu(r), "td-uv-taonhansu");
    }
}
