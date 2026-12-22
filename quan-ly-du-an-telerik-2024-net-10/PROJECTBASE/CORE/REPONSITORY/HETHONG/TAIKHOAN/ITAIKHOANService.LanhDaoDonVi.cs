using System.Text.Json;
using MODELS;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 12/12/2026 — ĐA ĐƠN VỊ ĐỢT 4d: gán CEO / Ban giám đốc của đơn vị (sp_HT_DonVi_LanhDao) — màn: menu tài khoản đầu trang «Lãnh đạo đơn vị» (ceo).
    public partial interface ITAIKHOANService
    {
        BaseResponse<object> LanhDaoDonVi(string lenh, JsonElement thamSo, string? nguoi);
    }
}
