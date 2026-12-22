using Microsoft.AspNetCore.Mvc.Rendering;
namespace FE.Constants
{
    public class SYS_CONFIG
    {
        public static int[] PAGE_SIZES = new int[] { 50, 70, 100 };
        public const int PAGE_SIZE_DEFAULT = 50;
        public const int PAGE_SIZE_DEFAULT_5 = 50;
        public const int PAGE_SIZE_SHOWLIST = 500;

        public static string PHONGBAN_LABEL = "Phòng ban";

        public static List<SelectListItem> GIOI_TINH = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Nam", Value="0"},
            new SelectListItem(){Text ="Nữ", Value="1"},
            new SelectListItem(){Text ="Khác", Value="2"}
        };
        public static List<SelectListItem> TRANG_THAI_CHI = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chưa chi", Value="0"},
            new SelectListItem(){Text ="Đã chi", Value="1"},
        };
        public static List<SelectListItem> TRANG_THAI_THU_HOI = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chưa hoàn ứng", Value="0"},
            new SelectListItem(){Text ="Đã hoàn ứng", Value="1"},
        };
        public static List<SelectListItem> LOAITHONGBAO = new List<SelectListItem>()
        {
            new SelectListItem(){Text = "Tin nhắn", Value="0"},
            new SelectListItem(){Text ="Thông báo công việc", Value="1"},
            new SelectListItem(){Text ="Thông báo chung", Value="2"},
        };
        public static List<SelectListItem> TRANG_THAI = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Hoạt động", Value="True"},
            new SelectListItem(){Text ="Không hoạt động", Value="False"},
        };
        public static List<SelectListItem> TRANG_THAI_XULY = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Đang xử lý", Value="False"},
            new SelectListItem(){Text ="Đã xử lý", Value="True"},
        };
        public static List<SelectListItem> TRANG_THAI_DUAN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Đang thực hiện", Value="True"},
            new SelectListItem(){Text ="Dừng thực hiện", Value="False"},
        };
        public static List<SelectListItem> LOAIDUAN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="OutSource", Value="1"},
            new SelectListItem(){Text ="Khoán phòng", Value="2"},
            new SelectListItem(){Text ="Tư vấn", Value="3"},
        };
        public static List<SelectListItem> PHUONG_THUC_THANH_TOAN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chuyển khoản", Value="1"},
            new SelectListItem(){Text ="Tiền mặt", Value="2"},
        };
        public static List<SelectListItem> CACH_GOI = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Ông", Value="0"},
            new SelectListItem(){Text ="Bà", Value="1"},
        };
        public static List<SelectListItem> TRINHDOHOCVAN = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="1/12", Value="1"},
            new SelectListItem(){Text ="2/12", Value="2"},
            new SelectListItem(){Text ="3/12", Value="3"},
            new SelectListItem(){Text ="4/12", Value="4"},
            new SelectListItem(){Text ="5/12", Value="5"},
            new SelectListItem(){Text ="6/12", Value="6"},
            new SelectListItem(){Text ="7/12", Value="7"},
            new SelectListItem(){Text ="8/12", Value="8"},
            new SelectListItem(){Text ="9/12", Value="9"},
            new SelectListItem(){Text ="10/12", Value="10"},
            new SelectListItem(){Text ="11/12", Value="11"},
            new SelectListItem(){Text ="12/12", Value="12"},

        };
        public static List<SelectListItem> LOAIHOPDONG = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Thử việc", Value="1"},
            new SelectListItem(){Text ="Xác định thời hạn", Value="2"},
            new SelectListItem(){Text ="Không xác định thời hạn", Value="3"},
        };
        public static List<SelectListItem> HINHTHUCTRALUONG = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chuyển khoản", Value="1"},
            new SelectListItem(){Text ="Tiền mặt", Value="2"},
        };
        public static List<SelectListItem> TAIKHOAN_LEVEL = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="1", Value="1"},
            new SelectListItem(){Text ="2", Value="2"},
            new SelectListItem(){Text ="3", Value="3"},
            new SelectListItem(){Text ="4", Value="4"},
            new SelectListItem(){Text ="5", Value="5"},
            new SelectListItem(){Text ="6", Value="6"},
            new SelectListItem(){Text ="7", Value="7"},
            new SelectListItem(){Text ="8", Value="8"},
            new SelectListItem(){Text ="9", Value="9"},
        };

        public static List<SelectListItem> NGHIPHEP_TRANGTHAIDUYET = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chưa gửi", Value="0"},
            new SelectListItem(){Text ="Chờ duyệt", Value="1"},
            new SelectListItem(){Text ="Đã duyệt", Value="2"},
            new SelectListItem(){Text ="Không duyệt", Value="3"},
        };

        public static List<SelectListItem> LAMVIECTAINHA_TRANGTHAIDUYET = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chưa gửi", Value="0"},
            new SelectListItem(){Text ="Chờ duyệt", Value="1"},
            new SelectListItem(){Text ="Đã duyệt", Value="2"},
            new SelectListItem(){Text ="Không duyệt", Value="3"},
        };

        public static string[] NGHIPHEP_LYDO = new string[] {
                    "Nghỉ để giải quyết việc gia đình (cưới hỏi, ma chay, chăm sóc người thân, …)",
                    "Có việc đột xuất cần xử lý (giấy tờ, hành chính, chuyển nhà, …)",
                    "Bị ốm, cảm cúm, sốt, đau đầu… cần nghỉ ngơi",
                    "Đi khám bệnh, kiểm tra sức khỏe định kỳ",
                    "Tham gia khóa học ngắn hạn, hội thảo, workshop",
                    "Đi thi hoặc hoàn thành thủ tục học tập"
        };

        public static string[] LAMVIECTAINHA_LYDO = new string[] {
                    "Có bệnh nhẹ (cảm, đau đầu, ho…) nhưng vẫn đủ khả năng làm việc từ xa",
                    "Có việc gia đình đột xuất nhưng vẫn sắp xếp được để hoàn thành công việc từ xa",
                    "Thuận tiện cho việc tham gia họp trực tuyến với đối tác/khách hàng ở múi giờ khác",
                    "Cần thời gian nghiên cứu, xử lý công việc chuyên sâu",
                    "Khoảng cách đi lại xa, ảnh hưởng đến thời gian và sức khỏe",
                    "Tránh kẹt xe hoặc thời tiết xấu làm ảnh hưởng đến việc di chuyển"
        };

        public static List<SelectListItem> TAISANCANXULY_TINHTRANGID = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chờ xử lý", Value="1"},
            new SelectListItem(){Text ="Đang xử lý", Value="2"},
            new SelectListItem(){Text ="Đã xử lý", Value="3"},
        };

        public static List<SelectListItem> QUANLYCHI_LOAIPHIEUTHU = new List<SelectListItem>()
        {
            new SelectListItem(){Text ="Chứng từ", Value="1"},
            new SelectListItem(){Text ="Tạm ứng", Value="2"},
            new SelectListItem(){Text ="Thanh toán tạm ứng", Value="3"},
            new SelectListItem(){Text ="Đề nghị thanh toán", Value="4"},
        };

        public static List<SelectListItem> LOAI_QUYET_DINH_KHENTHUONG_KYLUAT = new List<SelectListItem>()
        {
            new SelectListItem(){Text = "Khen thưởng", Value = "0"},
            new SelectListItem(){Text = "Kỷ luật", Value = "1"}
        };

        public static List<SelectListItem> MUC_DO_VI_PHAM = new List<SelectListItem>()
        {
            new SelectListItem(){Text = "Thấp", Value = "0"},
            new SelectListItem(){Text = "Trung bình", Value = "1"},
            new SelectListItem(){Text = "Cao", Value = "2"}
        };

        public static List<SelectListItem> CHIPHIDUAN_TRANGTHAI = new List<SelectListItem>()
        {
            new SelectListItem(){Text = "Chờ duyệt", Value = "0"},
            new SelectListItem(){Text = "Đã chi", Value = "1"},
        };
        public static List<SelectListItem> DM_CONGVIEC_LOAICHAMCONG = new List<SelectListItem>()
        {
            new SelectListItem(){Text = "Ngày", Value = "1"},
            new SelectListItem(){Text = "Sản lượng", Value = "2"},
        };
    }
}
