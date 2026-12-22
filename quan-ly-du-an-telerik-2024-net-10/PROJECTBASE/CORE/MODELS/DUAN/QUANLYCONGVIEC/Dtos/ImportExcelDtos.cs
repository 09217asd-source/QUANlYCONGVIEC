namespace MODELS.DUAN.QUANLYCONGVIEC.Dtos
{
    public class ExcelPreviewBasicResponse
    {
        public string TempKey { get; set; } = "";
        public string TemplateKey { get; set; } = "";
        public List<string> ExcelHeaders { get; set; } = new();
        public List<Dictionary<string, object?>> Rows { get; set; } = new();
        public List<string> TargetFields { get; set; } = new();
        public Dictionary<string, string> SuggestedMapping { get; set; } = new(); // header->field
    }

    public class ImportCongViecBasicRequest
    {
        public string TempKey { get; set; } = "";
        public string TemplateKey { get; set; } = "";
        public Dictionary<string, string> Mapping { get; set; } = new();

        public Guid? DuAnId { get; set; }
        public Guid? GiaiDoanId { get; set; }

        public int StartDataRowIndex { get; set; } = 2;

        // ✅ thêm:
        public List<Dictionary<string, object?>> Rows { get; set; } = new();
        public List<string> Headers { get; set; } = new();
    }




}
