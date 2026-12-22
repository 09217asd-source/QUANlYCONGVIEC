namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class KanbanBoardItemDto
    {
        public Guid Id { get; set; }
        public string TenCongViec { get; set; }

        public Guid? DuAnId { get; set; }
        public Guid? GiaiDoanId { get; set; }
        public string TenGiaiDoan { get; set; }

        public Guid? CongViecLienQuanId { get; set; }
        public string TenCongViecCha { get; set; }

        public string GhiChu { get; set; }

        public Guid? NguoiThucHienId { get; set; }
        public string TenNguoiThucHien { get; set; }

        public Guid? NguoiKiemTraId { get; set; }
        public string TenNguoiKiemTra { get; set; }

        public Guid? AssignTo { get; set; }
        public string TenNguoiGiao { get; set; }

        public int TrangThaiId { get; set; }
        public string TrangThaiText { get; set; }
        public string MauTrangThai { get; set; }

        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }
        public string HanHienThi { get; set; }

        public decimal GioCongDuKien { get; set; }
        public decimal SoGioThucTe { get; set; }

        public int DoUuTien { get; set; }
        public string UuTienText { get; set; }

        public decimal? PhanTramHoanThanh { get; set; }
        public string TienDoText { get; set; }

        public int IsSubTask { get; set; }
        public int IsDone { get; set; }
        public int IsQuaHan { get; set; }

        public int SoCongViecCon { get; set; }
        public int SoCongViecConHoanThanh { get; set; }

        public int IsNguoiThucHienHienTai { get; set; }
        public int IsNguoiKiemTraHienTai { get; set; }
        public int IsTruongPhongHienTai { get; set; }
        public string TenDuAn { get; set; }
    }
}