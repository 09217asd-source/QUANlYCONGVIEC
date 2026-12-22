using Kendo.Mvc.UI;
using MODELS;

namespace FE.Models.LichDangKyCongTac
{
    public class MODELTemplateLichDangKyCongTac : ISchedulerEvent
    {
        public Guid? Id { get; set; }
        public string Title { get; set; }
         
        public string Description { get; set; }
         
        public bool IsAllDay { get; set; }
         
        public DateTime Start { get; set; }
         
        public DateTime End { get; set; }
         
        public string StartTimezone { get; set; }
         
        public string EndTimezone { get; set; }
         
        public string RecurrenceRule { get; set; }
         
        public string RecurrenceException { get; set; }


        // --- BỔ SUNG THIẾU ĐỂ BẢO ĐẢM KHÔNG BỊ LỖI CS0535 ---

        // Thuộc tính kiểm tra sự kiện có chỉ đọc hay không (Bắt buộc cho ISchedulerEvent)
        public bool IsReadonly { get; set; }

        // Thuộc tính ID của chuỗi sự kiện lặp (Bắt buộc cho ISchedulerEvent)
        public string RecurrenceID { get; set; }
    }
}
