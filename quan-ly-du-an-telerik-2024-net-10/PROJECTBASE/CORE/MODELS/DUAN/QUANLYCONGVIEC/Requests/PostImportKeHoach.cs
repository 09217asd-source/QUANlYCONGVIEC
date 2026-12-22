namespace MODELS.DUAN.QUANLYCONGVIEC.Requests
{
    public class PostQuanLyCongViecImportBatchRequest
    {
        public Guid? DuAnId { get; set; }
        public Guid? GiaiDoanId { get; set; }   // allow null
        public List<PostQuanLyCongViecImportRow> Rows { get; set; } = new();
        public int ChunkSize { get; set; } = 100;
    }

    public class PostQuanLyCongViecImportRow
    {
        public int RowNumber { get; set; }
        public PostQuanLyCongViecImportData Data { get; set; } = new(); // ✅ DTO import
    }

    /// <summary>
    /// DTO import: KHÔNG dùng Required để ModelState không fail.
    /// </summary>
    public class PostQuanLyCongViecImportData
    {
        public string? TenCongViec { get; set; }
        public string? NhomCongViec { get; set; }
        public string? TenCongViecCon { get; set; } // ✅ allow empty
        public DateTime? DuKienTuNgay { get; set; }
        public DateTime? DuKienDenNgay { get; set; }

        // nếu cần thêm field import khác thì thêm ở đây
    }






    public class ImportBatchRowResult
    {
        public int RowNumber { get; set; }
        public bool Success { get; set; }
        public string? Message { get; set; }
        public Guid? Id { get; set; }
    }

    public class ImportBatchResult
    {
        public int Ok { get; set; }
        public int Fail { get; set; }
        public List<ImportBatchRowResult> Results { get; set; } = new();
    }

}
