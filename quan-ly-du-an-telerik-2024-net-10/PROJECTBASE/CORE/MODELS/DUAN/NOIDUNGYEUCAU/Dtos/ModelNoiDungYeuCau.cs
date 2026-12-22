using MODELS.BASE;

namespace MODELS.DUAN.NOIDUNGYEUCAU.Dtos
{
    public class ModelNoiDungYeuCau : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string PhanHe { get; set; } = null!;

        public string NoiDung { get; set; } = null!;

        public Guid NguoiYeuCauId { get; set; }

        public DateTime NgayYeuCau { get; set; }

        public int DoUuTienId { get; set; }

        public int TinhTrangId { get; set; }

        public DateTime? NgayXuLy { get; set; }

        public Guid? NguoiXuLyId { get; set; }

        public string? GhiChu { get; set; }

        public string? PhongBan { get; set; }

        public List<MODELTepDinhKem>? ListTepDinhKem { get; set; }
    }
}
