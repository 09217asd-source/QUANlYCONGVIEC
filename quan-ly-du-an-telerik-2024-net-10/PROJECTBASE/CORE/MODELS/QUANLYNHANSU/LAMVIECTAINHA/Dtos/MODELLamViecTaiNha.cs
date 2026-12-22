using MODELS.HETHONG.TAIKHOAN.Dtos;

namespace MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos
{
    public class MODELLamViecTaiNha : MODELBase
    {
        public Guid Id { get; set; }

        public Guid UserId { get; set; }

        public DateTime ThoiGian { get; set; }

        public string LyDo { get; set; } = null!;

        public string? GhiChu { get; set; }

        /// <summary>
        /// 0: Chưa gửi, 1: Chờ duyệt, 2: Đã duyệt, 3: Không duyệt
        /// </summary>
        public int TrangThaiDuyetId { get; set; }

        public string? GhiChuDuyet { get; set; }

        public Guid? NguoiQuanLyId { get; set; }
        public MODELPhanQuyen? PhanQuyen { get; set; }
    }
}
