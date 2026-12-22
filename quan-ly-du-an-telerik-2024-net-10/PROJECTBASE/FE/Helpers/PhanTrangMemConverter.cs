using MODELS.BASE;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace FE.Helpers
{
    // Đọc GetListPagingResponse (và MỌI lớp con, vd MODELQuanLyThuGetListPagingResponse) "mềm":
    // nguồn dữ liệu đôi khi trả mảng thẳng [ ... ] thay vì { Data, TotalRow } → trước đây lỗi "Cannot deserialize the current JSON array".
    //  - Mảng  → tạo ĐÚNG kiểu được yêu cầu, Data = mảng, TotalRow = số phần tử.
    //  - Đối tượng → tạo đúng kiểu rồi Populate như bình thường (giữ mọi thuộc tính riêng của lớp con).
    // Đăng ký một lần trong Program.cs (JsonConvert.DefaultSettings).
    public sealed class PhanTrangMemConverter : JsonConverter
    {
        public override bool CanWrite => false;
        public override bool CanConvert(Type objectType) => typeof(GetListPagingResponse).IsAssignableFrom(objectType) && !objectType.IsAbstract;

        public override object? ReadJson(JsonReader reader, Type objectType, object? existingValue, JsonSerializer serializer)
        {
            if (reader.TokenType == JsonToken.Null) return null;
            var t = JToken.Load(reader);
            var kq = (GetListPagingResponse)(existingValue as GetListPagingResponse ?? Activator.CreateInstance(objectType)!);
            if (t is JArray a) { kq.Data = a; kq.TotalRow = a.Count; kq.PageIndex = 0; return kq; }
            if (t is JObject)
            {
                using var r = t.CreateReader();
                serializer.Populate(r, kq);
            }
            return kq;
        }

        public override void WriteJson(JsonWriter writer, object? value, JsonSerializer serializer) => throw new NotSupportedException();
    }
}
