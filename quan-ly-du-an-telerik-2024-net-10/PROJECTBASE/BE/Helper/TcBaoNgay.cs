using System.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.Data.SqlClient;

namespace BE.Helper
{
    /// <summary>
    /// 14/12/2026 — Đ3 luồng duyệt 4 bước Tạm ứng / Thanh toán tạm ứng / Đề nghị thanh toán: sau thao tác thành công
    /// (lập / sửa / gửi / duyệt / trả lại / từ chối) chạy dbo.sp_TC_DuyetPhieu_GuiNhac ở nền để người kế tiếp nhận tin ngay
    /// (chuông + Telegram + Zalo qua LoaiNhac TAICHINH) — không chờ job 30′. SP chống trùng theo Khoa nên gọi thừa không sao;
    /// lỗi / SP chưa có (PROD chưa chạy tc_duyetphieu_thongbao_14-12.sql) thì bỏ qua, job NhacVanHanh quét lại.
    /// </summary>
    [AttributeUsage(AttributeTargets.Method)]
    public sealed class TcBaoNgayAttribute : ActionFilterAttribute
    {
        public override void OnActionExecuted(ActionExecutedContext ctx)
        {
            if (ctx.Exception != null || ctx.Result is not ObjectResult { StatusCode: null or 200 }) return;
            TcBaoNgay.Chay(ctx.HttpContext.RequestServices);
        }
    }

    public static class TcBaoNgay
    {
        private static readonly SemaphoreSlim _mot = new(1, 1);   // chạy lần lượt: hai lần cùng lúc có thể cùng thấy «chưa gửi»

        public static void Chay(IServiceProvider sp)
        {
            string chuoi;
            try
            {
                var cfg = sp.GetRequiredService<IConfiguration>();
                chuoi = sp.GetRequiredService<ENCRYPT.IEncryptDecrypt>().DecryptText(cfg.GetConnectionString("DatabaseContext"));
            }
            catch { return; }
            // CỐ Ý chạy như job nền (không mang người gọi / RLS): người nhận tin có thể ở đơn vị / phạm vi khác người thao tác
            using var khongMang = ExecutionContext.SuppressFlow();
            _ = Task.Run(async () =>
            {
                await _mot.WaitAsync();
                try
                {
                    await Task.Delay(800);   // để giao dịch của thao tác vừa xong ghi hẳn
                    using var cn = new SqlConnection(chuoi);   // cố ý không qua KetNoiSql.Tao (như NhacVanHanh: job, không người gọi)
                    cn.Open();
                    using var cmd = new SqlCommand("dbo.sp_TC_DuyetPhieu_GuiNhac", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                    cmd.ExecuteNonQuery();
                }
                catch { /* job 30′ quét lại */ }
                finally { _mot.Release(); }
            });
        }
    }
}
