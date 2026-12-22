using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DANHMUC
{
    /// <summary>
    /// 14/12/2026 — luồng duyệt 4 bước phiếu đề nghị thanh toán: POST /QuanLyDeNghiThanhToan/DuyetPhieuApi/{trangthai|ls|cho-toi|ds|dem|tuchoi|duyet-nhanh}
    /// → BE api/quanlydenghithanhtoan/tc-duyet/{lenh} (Xem) hoặc tc-tuchoi (Duyệt).
    /// </summary>
    public partial class QuanLyDeNghiThanhToanController
    {
        [HttpPost]
        public async Task<IActionResult> DuyetPhieuApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id is not ("trangthai" or "ls" or "cho-toi" or "ds" or "dem" or "tuchoi" or "duyet-nhanh" or "ngansach" or "nghen" or "hanmuc-doc" or "hanmuc-luu" or "dachi")) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem màn này.");
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("quanlydenghithanhtoan/" + (id == "tuchoi" ? "tc-tuchoi" : id == "dachi" ? "tc-dachi" : id == "duyet-nhanh" ? "tc-duyet-nhanh" : "tc-duyet/" + id), SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
