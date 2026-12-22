namespace MODELS.COMMON
{
    public enum StatusCode
    {
        Success = 200,
        BadRequest = 400,
        Unauthorized = 401,
        NotFound = 404,
        InternalError = 500,
        NotImplemented = 501,
        UnknownError = 520
    }
    public enum TinhTrangCongViec
    {
        ToDo = 1,
        InProgress = 2,
        Blocked = 3,
        Done = 4
    }
    public enum ExportFileType
    {
        Excel = 1,
        Word = 2,
        HuongDan = 3
    }
    public enum ActionType
    {
        NONE = 0, //NO CHECK PERMISSION
        XEM = 1, //GET BY, GET LIST
        THEMMOI = 2, //INSERT, IMPORT
        CAPNHAT = 3, //UPDATE
        XOA = 4, //DELETE
        DUYET = 5, // APPROVE, NO APPROVE
        THONGKE = 6 // EXPORT
    }
    public enum ChamCong_LoaiDinhKem
    {
        HinhChupVao = 1,
        HinhChupRa = 2,
        Khac = 3
    }

    /// <summary>
    /// SYS_TRANGTHAIDUYETNGHIPHEP
    /// </summary>
    public enum TrangThaiDuyetNghiPhep
    {
        ChuaDuyet = 0,
        ChoDuyet = 1,
        DaDuyet = 2,
        KhongDuyet = 3
    }

    /// <summary>
    /// SYS_TRANGTHAIDUYETLAMVIECTAINHA
    /// </summary>
    public enum TrangThaiDuyetLamViecTaiNha
    {
        ChuaDuyet = 0,
        ChoDuyet = 1,
        DaDuyet = 2,
        KhongDuyet = 3
    }

    public enum TrangThaiYeuCau
    {
        Moitao = 0,
        Daguidi = 1,
        Dangxuly = 2,
        Daduyet = 3,
        Tuchoi = 4
    }

    public enum LoaiPhieuTaiChinh
    {
        TamUng = 1,
        ThanhToanTamUng = 2,
        DeNghiThanhToan = 3
    }

    public enum VaiTroThanhPhanThamGiaPhieuTaiChinh
    {
        TruongPhong = 1,
        KeToan = 2,
        CEO = 3,
        NguoiThamGia = 4,
    }
    public enum TrangThaiCongViec
    {
        CHUAPHANCONG = 1,
        DAPHANCONG = 2,
        DANGTHUCHIEN = 3,
        DANGCHODUYET = 4,
        LOI = 5,
        HOANTHANH = 6,
        Moi = 1,
        DaGiao = 2,
        DangLam = 3,
        Test = 4,
        ChoXacNhan = 5,
        HoanThanh = 6,
        Loi = 7,
        SuaLoi = 8
    }

}
