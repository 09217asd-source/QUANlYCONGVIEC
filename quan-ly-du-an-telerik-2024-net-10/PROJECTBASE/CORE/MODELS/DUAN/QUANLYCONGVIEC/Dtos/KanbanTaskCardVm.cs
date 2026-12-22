namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class KanbanTaskCardVm
    {
        public string? TrangThaiText { get; set; }
        public string? TrangThai { get; set; }

        public int? KanbanTrangThaiId { get; set; }
        public int? TrangThaiId { get; set; }

        public string? CongViecCha { get; set; }
        public string? TenCongViecCon { get; set; }

        public string? NoiDungTest { get; set; }
        public string? NoiDungLoi { get; set; }

        public string? YeuCauTest { get; set; }
        public string? YeuCauFix { get; set; }

        public string? NguoiXuLyLoi { get; set; }
        public Guid? NguoiXuLyLoiId { get; set; }

        public decimal? SoGioTest { get; set; }
        public decimal? SoGioFix { get; set; }

        public DateTime? NgayHoanThanh { get; set; }
        public DateTime? NgayHoanThanhHienThi { get; set; }

        public bool? IsQuaHan { get; set; }
        public int? ReturnCount { get; set; }
        public int? Priority { get; set; }
        public Guid Id { get; set; }
        public Guid? ChiTietId { get; set; }
        public string? ItemType { get; set; }   // MAIN / DETAIL


        public string TenCongViec { get; set; } = string.Empty;
        public Guid? DuAnId { get; set; }
        public string? TenDuAn { get; set; }
        public Guid? GiaiDoanId { get; set; }
        public string? GiaiDoan { get; set; }

        public Guid? NguoiThucHienId { get; set; }
        public string? NguoiThucHien { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public string? NguoiKiemTra { get; set; }
        public Guid? AssignTo { get; set; }
        public string? AssignName { get; set; }


        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }
        public decimal? GioCongDuKien { get; set; }

        public DateTime? ThucTeTuNgay { get; set; }
        public DateTime? ThucTeDenNgay { get; set; }
        public double? SoGioThucTe { get; set; }
        public double? ThoiGianTest { get; set; }
        public double? TongThoiGianThucHien { get; set; }

        public int? TienDo { get; set; }
        public string? KetQuaCongViec { get; set; }
        public string? HuongDanSuDungNhanh { get; set; }
        public string? GhiChu { get; set; }

        public bool IsXacNhan { get; set; }
        public int SoChiTiet { get; set; }
        public int? SoLoi { get; set; }
        public int SoLoiChuaFix { get; set; }


        public bool? BlockedFlag { get; set; }
        public double? Weight { get; set; }


        public string? TinhChatTienDo { get; set; }



        public bool IsMain => string.Equals(ItemType, "MAIN", StringComparison.OrdinalIgnoreCase);
        public bool IsDetail => string.Equals(ItemType, "DETAIL", StringComparison.OrdinalIgnoreCase);
        public Guid? Loi_Id { get; set; }
        public Guid? CongViecId { get; set; }

        public string? NguoiFix { get; set; }
        public string? NguoiTest { get; set; }
        public string? ActionHtml { get; set; }


        public DateTime? NgayBatDauHienThi { get; set; }
        public DateTime? NgayKetThucHienThi { get; set; }

        public bool? isTruongPhong { get; set; }
        public bool? isCeo { get; set; }
        public int? ColumnOrder { get; set; }

        public string? AssignToName { get; set; }
        public string? KanbanColumnTitle { get; set; }


        public Guid? LoiId { get; set; }

        public bool? IsMyTask { get; set; }
        public bool? IsMyTest { get; set; }
        public bool? IsMyAssign { get; set; }
        public bool? IsManagedTask { get; set; }
        public bool? IsLeaderScope { get; set; }
        public bool? CanWork { get; set; }
        public bool? CanTest { get; set; }
        public bool CanCapNhatFix { get; set; }
        public bool CanGuiLaiTest { get; set; }
        public DateTime? NgayTao { get; set; }
        public DateTime? NgaySua { get; set; }
        public Guid? RootId { get; set; }
        public Guid? ParentCardId { get; set; }
        public int CardLevel { get; set; }
        public int GroupSort { get; set; }

        public string? CardIcon { get; set; }
        public string? CardCssClass { get; set; }
        public string? CardTypeText { get; set; }
        public string? RelationText { get; set; }

        public bool NeedApprove { get; set; }
        /// <summary>02/12/2026: tổng thẻ của cột (sp_QCVPRO_KanbanBoard) — để hiện «Xem thêm»</summary>
        public int? TongCot { get; set; }
        public string? NeedApproveText { get; set; }



        public bool CanDrag { get; set; }
        public string? AllowedNextKanban { get; set; }

    }



    public class CheckKanban
    {
        public bool? isXacNhan { get; set; } = false;
    }

    public class QcvQuyenFixTestDto
    {
        public bool CoQuyenFix { get; set; }
        public bool CoQuyenGuiLaiTest { get; set; }
        public bool IsCEO { get; set; }
        public bool IsManager { get; set; }
        public bool IsDelegateManager { get; set; }
        public bool IsNguoiSua { get; set; }
        public bool IsNguoiThucHien { get; set; }
        public bool CoDuLieuFix { get; set; }
        public string? Message { get; set; }
    }
    public class PostCapNhatFixRequest
    {
        public Guid Id { get; set; }
        public string NoiDungFix { get; set; }
        public double SoGioFix { get; set; }

        public string NguoiSua { get; set; }
        public DateTime? NgayFix { get; set; }
    }
    public class PostKanban
    {
        public Guid? Id { get; set; }

        public Guid? DuAnId { get; set; }
        public Guid? CongViecId { get; set; }
        public string? Keyword { get; set; }
        public string? Mode { get; set; }
        public Guid? NguoiThucHienId { get; set; } = null;

        public Guid? NguoiKiemTraId { get; set; } = null;

        public Guid? AssignTo { get; set; } = null;
        public int? LoaiHienThi { get; set; } = null;
        public bool? IsCompleted { get; set; } = null;
        public int? TrangThaiId { get; set; } = null;
        public int? Nam { get; set; }
        public bool? ChiViecCuaToi { get; set; }
        public int? TakePerColumn { get; set; }

    }

}
