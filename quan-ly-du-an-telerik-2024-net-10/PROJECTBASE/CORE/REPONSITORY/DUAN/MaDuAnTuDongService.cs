using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;

namespace REPONSITORY.DUAN
{
    // 01/12/2026 — Sinh mã dự án tự động «DA{năm}-{4 số}» cho nút ⟳ ở popup thêm dự án (PopupAddNew / PopupDetail gọi /QuanLyDuAn/GetMaDuAnTuDong).
    // Trước đây FE gọi action không tồn tại → 404 → trình duyệt tự sinh mã tạm theo đồng hồ (có thể trùng). Số kế tiếp = số lớn nhất đang có trong năm + 1.
    public interface IMaDuAnTuDongService { BaseResponse<string> Sinh(); }

    [RegisterClassAsTransient]
    public class MaDuAnTuDongService : IMaDuAnTuDongService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public MaDuAnTuDongService(IEncryptDecrypt enc, IConfiguration config) { _enc = enc; _config = config; }
        public BaseResponse<string> Sinh()
        {
            var res = new BaseResponse<string>();
            try
            {
                var dau = "DA" + DateTime.Now.Year + "-";
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand(@"SELECT ISNULL(MAX(TRY_CONVERT(int, SUBSTRING(MaDuAn, LEN(@d) + 1, 10))), 0)
                                                 FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn LIKE @d + '%'", cn);
                cmd.Parameters.AddWithValue("@d", dau);
                var so = Convert.ToInt32(cmd.ExecuteScalar()) + 1;
                res.Data = dau + so.ToString("0000");
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}
