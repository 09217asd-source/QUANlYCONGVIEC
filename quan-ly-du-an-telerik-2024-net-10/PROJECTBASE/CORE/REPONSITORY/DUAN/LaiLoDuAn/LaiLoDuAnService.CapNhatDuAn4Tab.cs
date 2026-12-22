using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// 16/12/2026 — «Cập nhật dự án» 4 tab (DOCUMENTS/DuAn/duan_capnhat_4tab_16-12.sql). Quyền kiểm ở BE (QuanLyDuAnController.CapNhat4Tab.cs) + thủ tục.
    ///   sp_DUAN_ThongTinBoSung  tab 01: viết tắt, đơn vị thanh toán, bảo lãnh, phòng phối hợp, liên danh
    ///   sp_DUAN_KHTH_NguonLuc   tab 04: dự toán Nhân sự · Máy móc · Chi phí khác (đồng bộ một nguồn vào Kế hoạch chi phí)
    ///   sp_DUAN_KHTH_Duyet      tab 04: trình · rút · duyệt · yêu cầu điều chỉnh · điều chỉnh (trạng thái = Kế hoạch chi phí)
    /// </summary>
    public partial interface ILaiLoDuAnService
    {
        BaseResponse<object> ThongTinBoSung(string lenh, LaiLoDuAnRequest r, bool xemHD, string? nguoi);
        BaseResponse<object> VongDoi(string lenh, Guid? duAnId, string? duLieu, bool toanQuyen, string? nguoi);   // 16/12 sp_DUAN_VongDoi
        BaseResponse<object> KeHoachNguonLuc(string lenh, LaiLoDuAnRequest r, bool xemHD, string? nguoi);
        BaseResponse<object> KeHoachDuyet(string lenh, LaiLoDuAnRequest r, bool laAdmin, bool suaDuoc, string? nguoi);
    }

    public partial class LaiLoDuAnService
    {
        private BaseResponse<object> ChayJson(string sp, params (string, object?)[] ts)
        {
            try
            {
                var bo = Chay(sp, CommandType.StoredProcedure, ts);
                var json = string.Concat((bo.LastOrDefault() ?? new()).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return Ok(string.IsNullOrWhiteSpace(json) ? null! : System.Text.Json.Nodes.JsonNode.Parse(json)!);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ThongTinBoSung(string lenh, LaiLoDuAnRequest r, bool xemHD, string? nguoi) =>
            ChayJson("sp_DUAN_ThongTinBoSung", ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi), ("@iXemHD", xemHD));

        public BaseResponse<object> VongDoi(string lenh, Guid? duAnId, string? duLieu, bool toanQuyen, string? nguoi) =>
            ChayJson("sp_DUAN_VongDoi", ("@iLenh", lenh), ("@iDuAnId", duAnId), ("@iDanhSach", duLieu), ("@iNguoi", nguoi), ("@iToanQuyen", toanQuyen));

        public BaseResponse<object> KeHoachNguonLuc(string lenh, LaiLoDuAnRequest r, bool xemHD, string? nguoi) =>
            ChayJson("sp_DUAN_KHTH_NguonLuc", ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi), ("@iXemHD", xemHD));

        public BaseResponse<object> KeHoachDuyet(string lenh, LaiLoDuAnRequest r, bool laAdmin, bool suaDuoc, string? nguoi) =>
            ChayJson("sp_DUAN_KHTH_Duyet", ("@iLenh", lenh), ("@iDuAnId", r.DuAnId), ("@iDanhSach", r.DanhSach), ("@iNguoi", nguoi), ("@iLaAdmin", laAdmin), ("@iSuaDuoc", suaDuoc));
    }
}
