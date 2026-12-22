using Microsoft.AspNetCore.Mvc.Rendering;

namespace MODELS.COMMON
{
    public static class CommonConst
    {
        public static Guid _tinhId = Guid.Parse("836F499B-7CC1-45F8-AADC-87428155297B"); //Đồng Nai
        public static int ExpireTime = 8; // Thời gian hết hạn chức thực là 8 giờ
        public static int _FileSizeLimit = 1024; //Mb
        public static string _projectName = "SmartBee - Quản lý việc";
        public static string _footer = "@" + DateTime.Now.Year + " - SmartBee";
        public static string[] _fileValid = new string[] { ".jpg", ".png", ".jpeg", ".pdf", ".rar", ".zip", ".doc", ".docx", ".xls", ".xlsx", ".txt" };
        public static string _fileValidString = "Ảnh (jpg, png, jpeg), PDF, Tập tin nén (rar, zip), Văn bản (txt, doc, docx, xls, xlsx)";
        public static string[] _fileHinhAnhValid = new string[] { ".jpg", ".png", ".jpeg" };
        public static string _fileHinhAnhValidString = "Ảnh (jpg, png, jpeg)";
        public static string[] _fileVideoValid = new string[] { ".avi", ".wmv", ".mp4" };
        public static string _fileVideoValidString = "Video (avi, wmv, mp4)";
        public static string[] _fileAudioValid = new string[] { ".mp3", ".mp4", ".wma", ".wav", ".m4a" };
        public static string _fileAudioValidString = "Audio (mp3, mp4, wma, wav, m4a)";
        public static string[] _fileTaiLieuValid = new string[] { ".pdf", ".doc", ".docx", ".xls", ".xlsx" };
        public static string _fileTaiLieuValidString = "PDF, Văn bản (doc, docx, xls, xlsx)";
        public static string[] _fileTaiLieuImportValid = new string[] { ".txt", ".doc", ".docx", ".xls", ".xlsx" };
        public static string _fileTaiLieuImportValidString = "Văn bản (txt, doc, docx, xls, xlsx)";
        public static string UserCEO = "ceo";
        public static string UserCEOId = "3a4a02b0-e344-4bb4-a08e-44991c4dbf6a";
        public static Guid _donViHINOVA = Guid.Parse("06F58867-F9A1-4F3D-84A9-7C78352ED824");
        public static List<SelectListItem> GIOI_TINH = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Nam", Value="0"},
            new SelectListItem(){Text ="Nữ", Value="1"},
            new SelectListItem(){Text ="Khác", Value="2"}
        };
        public static List<SelectListItem> LOAIDUAN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="OutSource", Value="1"},
            new SelectListItem(){Text ="Khoán phòng", Value="2"},
            new SelectListItem(){Text ="Tư vấn", Value="3"},
        };
        public static List<SelectListItem> TRANG_THAI_DUAN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Đang thực hiện", Value="True"},
            new SelectListItem(){Text ="Dừng thực hiện", Value="False"},
        };

        public static List<SelectListItem> NHANSU_QUANLYDAOTAOBOIDUONG_LOAIKHOAHOC = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Theo ngày", Value="1"},
            new SelectListItem(){Text ="Theo khóa", Value="2"},
            new SelectListItem(){Text ="Theo lớp", Value="3"},
            new SelectListItem(){Text ="Miễn phí", Value="4"}
        };

        public static List<SelectListItem> HINHTHUCHOC = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Trực tiếp", Value="0"},
            new SelectListItem(){Text ="Trực tuyến", Value="1"}
        };

        public static List<SelectListItem> NHANSU_VITRICONGTAC_LOAILUANCHUYEN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chuyển đi", Value="0"},
            new SelectListItem(){Text ="Chuyển công ty", Value="1"}
        };

        public static List<SelectListItem> NHANSU_DANHHIEU_PHONGTANG_LOAIDANHHIEU = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Danh hiệu Chính quyền/Chuyên môn", Value="1"},
            new SelectListItem(){Text ="Danh hiệu Đảng", Value="2"},
            new SelectListItem(){Text ="Danh hiệu Đoàn thể", Value="3"}
        };

        public static List<SelectListItem> NHANSU_DINUOCNGOAI_MUCDICH = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Đi nước ngoài về việc riêng", Value="1"},
            new SelectListItem(){Text ="Đi nước ngoài công tác, học tập", Value="2"},
            new SelectListItem(){Text ="Đi nước ngoài theo đoàn", Value="3"}
        };

        public static List<SelectListItem> DUAN_KEHOACH_CHIPHI_TRANGTHAI = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chưa gửi", Value="0"},
            new SelectListItem(){Text ="Chờ duyệt", Value="1"},
            new SelectListItem(){Text ="Đã duyệt", Value="2"},
            new SelectListItem(){Text ="Từ chối", Value="3"}
        };

        public static List<SelectListItem> DUAN_KEHOACH_CHIPHI_CACHTINH = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Theo nhân sự", Value="1"},
            new SelectListItem(){Text ="Theo khối lượng", Value="2"},
            new SelectListItem(){Text ="Khoản cố định", Value="3"},
        };
    }
}
