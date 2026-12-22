using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 (chủ dự án «trong nhóm Quản lý nhân sự thêm chức năng Chấm công như hình») — màn «CHẤM CÔNG» theo TUẦN × DỰ ÁN:
    //   tự chấm công theo ngày, khai báo sản phẩm thực hiện, gửi quản lý xác nhận. View ~/Views/ChamCongNhanVien/ChamCongTuan.cshtml,
    //   JS wwwroot/js/sb-chamcong-tuan.js, CSS wwwroot/css/sb-chamcong-tuan.css.
    // KHÔNG có API / bảng / SP mới — chỉ gọi lệnh sẵn có (quyền theo dự án xét ở SQL như màn gốc):
    //   · /ChamCongNhanVien/SanLuongNhanhApi/{duan|ds}     — dự án được quản lý chấm công + ô người × ngày × việc (sp_CL_SANLUONG_NHANH)
    //   · /ChamCongNhanVien/ChamNhanhApi/{dact-tomtat|tk-ds|tk-duyet|toi} — thẻ tóm tắt dự án, tự khai chờ xác nhận / xác nhận, chấm công của tôi (sp_CL_CHAMNHANH)
    //   · /ChiPhiDuAn/LaiLoApi/khcp-dutru-sosanh            — dự trù khối lượng người × việc (sp_DUAN_KHCP_DuTru 'SOSANH', quyền màn Chi phí dự án)
    //   Nhập / sửa ngày công: Nhập nhanh sản lượng (SBSanLuongNhanh, người quản lý) hoặc trang «Chấm công của tôi» /ChamCongNhanVien/Qr?toi=1 (người lao động tự khai).
    // Quyền mở màn: dòng SYS_MENU «chamcongnhanvien_chamcongtuancontroller» (script DOCUMENTS/ChamCong/ChamCongTuan/chamcong_tuan_sysmenu_13-12.sql — CHƯA chạy,
    //   phiên cha gom menu). CSDL chưa có dòng → không chặn (ChanTheoDong).
    public partial class ChamCongNhanVienController
    {
        private const string CCTUAN_MA = "chamcongnhanvien_chamcongtuancontroller";

        public IActionResult ChamCongTuan()
        {
            var chan = ChanTheoDong(CCTUAN_MA); if (chan != null) return chan;
            return View("~/Views/ChamCongNhanVien/ChamCongTuan.cshtml");
        }
    }
}
