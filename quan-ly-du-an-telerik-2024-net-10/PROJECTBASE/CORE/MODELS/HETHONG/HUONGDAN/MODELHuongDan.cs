namespace MODELS.HETHONG.HUONGDAN
{
    /// <summary>Tài liệu hướng dẫn sử dụng (bảng HETHONG_HUONGDAN) — mọi SP sp_HETHONG_HuongDan_* trả về đúng bộ cột này</summary>
    public class MODELHuongDan
    {
        public Guid Id { get; set; }
        public string Ma { get; set; } = "";
        public string TieuDe { get; set; } = "";
        public string? Nhom { get; set; }
        public string? ViTri { get; set; }          // cách nhau dấu phẩy: controller | /duong/dan | *
        public string? TuKhoa { get; set; }
        public string? MoTa { get; set; }
        public int ThuTu { get; set; }
        public string? NoiDung { get; set; }        // Markdown
        public int SoChinh { get; set; }
        public int SoPhu { get; set; }
        public string? PhienBan { get; set; }       // "v1.2"
        public string? GhiChu { get; set; }
        public DateTime? NgayCapNhat { get; set; }
        public string? NguoiCapNhat { get; set; }
        public DateTime? NgayXoa { get; set; }
        public string? NguoiXoa { get; set; }
        public bool IsDeleted { get; set; }
        public int SoPhienBan { get; set; }
        public bool KhongDoi { get; set; }          // lưu mà không có thay đổi -> không sinh phiên bản
    }

    /// <summary>Một phiên bản của tài liệu (bảng HETHONG_HUONGDAN_PHIENBAN)</summary>
    public class MODELHuongDanPhienBan
    {
        public Guid Id { get; set; }
        public Guid HuongDanId { get; set; }
        public int SoChinh { get; set; }
        public int SoPhu { get; set; }
        public string? PhienBan { get; set; }
        public string? LoaiThayDoi { get; set; }    // TAO | SUA | KHOIPHUC
        public string? Ma { get; set; }
        public string? TieuDe { get; set; }
        public string? Nhom { get; set; }
        public string? ViTri { get; set; }
        public string? TuKhoa { get; set; }
        public string? MoTa { get; set; }
        public int ThuTu { get; set; }
        public string? NoiDung { get; set; }
        public long? SoKyTu { get; set; }
        public string? GhiChu { get; set; }
        public DateTime? NgayTao { get; set; }
        public string? NguoiTao { get; set; }
        public bool HienTai { get; set; }
    }

    public class PostHuongDanGetListRequest
    {
        public bool DaXoa { get; set; }
        public bool CoNoiDung { get; set; } = true;
    }

    public class PostHuongDanMaRequest
    {
        public string Ma { get; set; } = "";
        public Guid? Id { get; set; }               // phiên bản cụ thể (lấy kèm nội dung)
    }

    public class PostHuongDanSaveRequest
    {
        public string? MaCu { get; set; }
        public string Ma { get; set; } = "";
        public string TieuDe { get; set; } = "";
        public string? Nhom { get; set; }
        public string? ViTri { get; set; }
        public string? TuKhoa { get; set; }
        public string? MoTa { get; set; }
        public int ThuTu { get; set; } = 100;
        public string? NoiDung { get; set; }
        public string? GhiChu { get; set; }
        public bool ThayDoiLon { get; set; }
    }

    public class PostHuongDanKhoiPhucRequest
    {
        public string Ma { get; set; } = "";
        public Guid? PhienBanId { get; set; }       // null = khôi phục tài liệu đã xóa
    }
}
