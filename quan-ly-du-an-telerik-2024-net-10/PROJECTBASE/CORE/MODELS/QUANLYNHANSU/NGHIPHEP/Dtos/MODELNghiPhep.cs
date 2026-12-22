using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace MODELS.QUANLYNHANSU.NGHIPHEP.Dtos
{
    public class MODELNghiPhep : MODELBase
    {
        public Guid Id { get; set; }

        public Guid UserId { get; set; }

        public DateTime TuNgay { get; set; }

        public DateTime DenNgay { get; set; }

        public string LyDo { get; set; } = null!;

        public double GioHuongLuong { get; set; } = 0;

        public double GioKhongHuongLuong { get; set; } = 0;

        public string? GhiChu { get; set; }

        public Guid LoaiPhepId { get; set; }

        public Guid? NguoiQuanLyId { get; set; }
        public MODELPhanQuyen? PhanQuyen { get; set; }

        /// <summary>
        /// 0: Chưa duyệt, 1: Đã duyệt, 2: Không duyệt
        /// </summary>
        public int TrangThaiDuyetId { get; set; }

        public string? GhiChuDuyet { get; set; } = "";

        public List<MODELThoiGianNghiConLai> ThoiGianNghiConLais { get; set; } = new List<MODELThoiGianNghiConLai>();
    }
}
