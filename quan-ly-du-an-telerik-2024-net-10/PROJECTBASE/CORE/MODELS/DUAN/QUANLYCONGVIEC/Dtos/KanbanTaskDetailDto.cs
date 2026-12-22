namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class KanbanTaskDetailDto
    {
        public Guid Id { get; set; }
        public string TenCongViec { get; set; }
        public string GhiChu { get; set; }
        public int TrangThaiId { get; set; }
        public string TrangThaiText { get; set; }
        public Guid? DuAnId { get; set; }
        public string TenCongViecCha { get; set; }
        public string TenNguoiThucHien { get; set; }
        public string TenNguoiKiemTra { get; set; }
        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }
        public decimal? GioCongDuKien { get; set; } = 0;
        public decimal? SoGioThucTe { get; set; } = 0;
        public double? PhanTramHoanThanh { get; set; }
        public List<KanbanBoardItemDto> SubTasks { get; set; } = new();
        public List<KanbanTaskHistoryDto> Histories { get; set; } = new();
    }

    public class KanbanTaskHistoryDto
    {
        public Guid Id { get; set; }
        public string TrangThaiCuText { get; set; }
        public string TrangThaiMoiText { get; set; }
        public string NoiDung { get; set; }
        public string TenNguoiTao { get; set; }
        public DateTime CreatedDate { get; set; }
    }
}