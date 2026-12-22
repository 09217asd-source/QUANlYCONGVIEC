using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.LaiLoDuAn;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// Cầu nối cho màn P&amp;L dự án (wwwroot/js/sb-pl.js): POST /ChiPhiDuAn/LaiLoApi/{ten}
    /// → BE api/chiphiduan/lailo-*. Phân quyền + mức xem lương do BE kiểm.
    /// Trả về dạng { Success, Message, Result } giống BE để sb-pl.js dùng chung với bản demo.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        // Tên gọi từ màn hình → API BE (chỉ cho phép các tên trong bảng này)
        private static readonly Dictionary<string, string> _apiLaiLo = new(StringComparer.OrdinalIgnoreCase)
        {
            ["duan-pl-list"] = "chiphiduan/lailo-get-list",
            ["duan-pl-trangthai"] = "chiphiduan/lailo-phanbo-trang-thai",
            ["duan-pl-phanbo"] = "chiphiduan/lailo-phanbo-tinh",
            ["duan-pl-chot"] = "chiphiduan/lailo-phanbo-chot",
            ["duan-pl-mokhoa"] = "chiphiduan/lailo-phanbo-mo-khoa",
            ["duan-nguonluc"] = "chiphiduan/lailo-nguon-luc",
            ["duan-nhachd"] = "chiphiduan/lailo-nhac-hoa-don",
            ["duan-nhachd-xacnhan"] = "chiphiduan/lailo-hoa-don-xac-nhan",
            ["duan-hd-lich-list"] = "chiphiduan/lailo-hop-dong-lich",
            ["duan-hd-lich-save"] = "chiphiduan/lailo-hop-dong-lich-save",
            ["duan-cpdk-list"] = "chiphiduan/lailo-chi-phi-dinh-ky",
            ["duan-cpdk-save"] = "chiphiduan/lailo-chi-phi-dinh-ky-save",
            ["duan-cpdk-delete"] = "chiphiduan/lailo-chi-phi-dinh-ky-delete",
            ["duan-tygia-save"] = "chiphiduan/lailo-ty-gia-save",
            // 03/12/2026: Điều hành tài chính dự án
            ["dh-tonghop"] = "chiphiduan/dieuhanh-tong-hop",
            ["dh-gui-nhac"] = "chiphiduan/dieuhanh-gui-nhac",
            ["dh-sua"] = "chiphiduan/dieuhanh-sua",
            ["dh-lichsu"] = "chiphiduan/dieuhanh-lich-su",
            ["dh-phuchoi"] = "chiphiduan/dieuhanh-phuc-hoi",
            // 11/12/2026 khuya: Tổng quan tài chính — kế hoạch / quy chế chia lợi nhuận / phương án phân phối (sb-tc-tongquan.js — sp_TC_TongQuan)
            ["tctq-doc"] = "chiphiduan/tc-tong-quan",
            ["tctq-ls"] = "chiphiduan/tc-tong-quan-lich-su",
            ["tctq-ghi"] = "chiphiduan/tc-tong-quan-ghi",
            ["tctq-phong"] = "chiphiduan/tc-tong-quan-phong",   // 13/12: «Tổng quan phân bổ – phòng mình» (Trưởng phòng) — BE cắt số, chỉ % + tiền phòng mình
            // 12/12/2026: Kế hoạch chi phí toàn công ty năm — NS01 / NS02 / vận hành (sb-tc-kehoach.js — sp_TC_KeHoachNam)
            ["tckh-doc"] = "chiphiduan/tc-kehoach-nam",
            ["tckh-ghi"] = "chiphiduan/tc-kehoach-nam-ghi",
            ["tckh-th"] = "chiphiduan/tc-kehoach-nam-th",          // 13/12: doanh thu – biến phí – định phí phân bổ theo dự án (sp_TC_KeHoachNam_TongHop, chỉ đọc)
            ["tckp-doc"] = "chiphiduan/tc-kehoach-phong",          // 12/12: kế hoạch phòng ban năm (sb-tc-kehoach-phong.js)
            ["tckp-ghi"] = "chiphiduan/tc-kehoach-phong-ghi",
            // 03/12/2026: Tài chính dự án (chi thưởng / phân bổ) · Tài chính cá nhân
            ["ct-ds"] = "chiphiduan/chithuong-danh-sach",
            ["ct-chitiet"] = "chiphiduan/chithuong-chi-tiet",
            ["ct-luu"] = "chiphiduan/chithuong-luu",
            ["ct-lichsu"] = "chiphiduan/chithuong-lich-su",
            ["ct-phanbo"] = "chiphiduan/chithuong-phan-bo",
            ["ct-congkhai"] = "chiphiduan/chithuong-cong-khai",
            ["tc-canhan"] = "chiphiduan/taichinh-ca-nhan",
            ["tc-phong"] = "chiphiduan/taichinh-phong",   // 04/12/2026: Phòng quản lý
            // 03/12/2026: đối chiếu chi phí (nguồn dùng chung fn_DUAN_ChiPhiThucTe)
            ["cp-doichieu"] = "chiphiduan/doi-chieu-chi-phi",
            // 05/12/2026: quy trình chi phí — kế hoạch dự trù ↔ thực tế thời gian thực (wwwroot/js/sb-khcp.js)
            ["khcp-ds"] = "chiphiduan/khcp-danh-sach",
            ["khcp-nguon"] = "chiphiduan/khcp-nguon",
            ["khcp-cv"] = "chiphiduan/khcp-cong-viec",
            ["khcp-goiy"] = "chiphiduan/khcp-goi-y",
            ["khcp-lienket"] = "chiphiduan/khcp-lien-ket",
            ["khcp-lienket-kh"] = "kehoachchiphi/khcp-lien-ket",   // 12/12/2026: cửa sổ Kế hoạch chi phí — xét quyền Sửa màn Kế hoạch chi phí
            ["khcp-canhbao"] = "chiphiduan/khcp-canh-bao",
            // 06/12/2026: lập kế hoạch kinh phí nhanh (wwwroot/js/sb-kh-lapnhanh.js) — chỉ đọc
            ["khcp-lapnhanh-mau"] = "chiphiduan/khcp-lap-nhanh-mau",
            ["khcp-lapnhanh-dong"] = "chiphiduan/khcp-lap-nhanh-dong",
            ["khcp-lapnhanh-chamcong"] = "chiphiduan/khcp-lap-nhanh-chamcong",
            ["khcp-lapnhanh-luong"] = "chiphiduan/khcp-lap-nhanh-luong",   // 06/12: nhân công hưởng lương (nội suy) — cần quyền xem lương
            ["khcp-tamung"] = "chiphiduan/khcp-tam-ung",
            // 11/12/2026: khoản treo theo dự án — cảnh báo chéo Tạm ứng – Thanh toán ↔ màn chi phí (sp_DUAN_KhoanTreo; site.js «sb-kt» + sb-cp-ban.js «cpb-treo»)
            ["khoantreo-ds"] = "chiphiduan/khoan-treo-ds",
            ["khoantreo-duan"] = "chiphiduan/khoan-treo-du-an",
            // 06/12/2026: kế hoạch thu ↔ thực thu ↔ hồ sơ thanh toán (sb-cp-thu.js, sb-kh-thu.js — sp_DUAN_KHCP_Thu)
            ["khcp-thu-ds"] = "chiphiduan/khcp-thu-ds",
            ["khcp-thu-duan"] = "chiphiduan/khcp-thu-du-an",
            ["khcp-thu-ls"] = "chiphiduan/khcp-thu-lich-su",
            ["khcp-thu-luu"] = "chiphiduan/khcp-thu-luu",
            ["khcp-thu-xoa"] = "chiphiduan/khcp-thu-xoa",
            ["khcp-thu-hoso"] = "chiphiduan/khcp-thu-ho-so",
            ["khcp-thu-ganphieu"] = "chiphiduan/khcp-thu-gan-phieu",
            ["khcp-thu-phuchoi"] = "chiphiduan/khcp-thu-phuc-hoi",
            // 06/12/2026: dự trù kế hoạch chi phí theo người lao động × công việc + đối chiếu chấm công (sb-kh-dutru.js — sp_DUAN_KHCP_DuTru)
            ["khcp-dutru-ds"] = "chiphiduan/khcp-du-tru-ds",
            ["khcp-dutru-tinh"] = "chiphiduan/khcp-du-tru-tinh",
            ["khcp-dutru-tim"] = "chiphiduan/khcp-du-tru-tim",
            ["khcp-dutru-ls"] = "chiphiduan/khcp-du-tru-lich-su",
            ["khcp-dutru-sosanh"] = "chiphiduan/khcp-du-tru-so-sanh",
            ["khcp-dutru-tiendo"] = "chiphiduan/khcp-du-tru-tien-do",
            ["khcp-dutru-luu"] = "chiphiduan/khcp-du-tru-luu",
            ["khcp-dutru-phuchoi"] = "chiphiduan/khcp-du-tru-phuc-hoi",
            // 11/12/2026: «Kế hoạch triển khai» xuất Word (sp_DUAN_KeHoachTrienKhai, chỉ đọc) — trả {TenTep, Data base64}
            ["khcp-kh-word"] = "chiphiduan/khcp-ke-hoach-trien-khai-word",   // 12/12: mẫu mới (DanhSach = thiết lập; Dang html = xem trước, docx, pdf)
            // 11/12/2026: khoán ngầm dự án (sp_DUAN_KHOAN) — số chỉ CEO / Kế toán; canhbao = mức cho người lập kế hoạch
            ["khcp-khoan-duan"] = "chiphiduan/khcp-khoan-du-an",
            ["khcp-khoan-luu"] = "chiphiduan/khcp-khoan-luu",
            ["khcp-khoan-phuchoi"] = "chiphiduan/khcp-khoan-phuc-hoi",
            // 12/12/2026 định mức chi phí 2 tầng + dự trù triển khai (sp_DUAN_DINHMUC)
            ["dinhmuc-mau"] = "chiphiduan/dinhmuc-mau",
            ["dinhmuc-mau-luu"] = "chiphiduan/dinhmuc-mau-luu",
            ["dinhmuc-hd"] = "chiphiduan/dinhmuc-hd",
            ["dinhmuc-hd-luu"] = "chiphiduan/dinhmuc-hd-luu",
            ["dinhmuc-hm-loai"] = "chiphiduan/dinhmuc-hm-loai",
            ["dinhmuc-hd-cv"] = "chiphiduan/dinhmuc-hd-cv",
            ["dinhmuc-cv-loai-luu"] = "chiphiduan/dinhmuc-cv-loai-luu",
            ["dinhmuc-mau-kt"] = "chiphiduan/dinhmuc-mau-kt",
            ["dinhmuc-mau-cv"] = "chiphiduan/dinhmuc-mau-cv",
            ["khcp-khoan-cauhinh"] = "chiphiduan/khcp-khoan-cau-hinh",
            ["khcp-khoan-cauhinh-luu"] = "chiphiduan/khcp-khoan-cau-hinh-luu",
            ["khcp-khoan-canhbao"] = "chiphiduan/khcp-khoan-canh-bao",
            // 07/12/2026: nhóm chi SẢN LƯỢNG chấm công ↔ LƯƠNG nội suy ↔ chi khác (danh sách / Xem-Sửa kế hoạch / Ghi nhận — sp_DUAN_KHCP_NhomChi)
            ["khcp-nhomchi-ds"] = "chiphiduan/khcp-nhom-chi-ds",
            ["khcp-nhomchi-ds-luong"] = "chiphiduan/khcp-nhom-chi-ds-luong",
            ["khcp-nhomchi-ct"] = "chiphiduan/khcp-nhom-chi-ct",
            ["khcp-nhomchi-ct-luong"] = "chiphiduan/khcp-nhom-chi-ct-luong",
            // 12/12/2026: «Phân bổ chi phí» — dự án × tháng cho điều hành (sb-tc-phanbo.js — sp_TC_PhanBoCP; SP kiểm quyền dòng SYS_MENU chiphiduan_phanbochiphicontroller)
            ["pbcp-doc"] = "chiphiduan/phanbo-cp",
            // 12/12/2026: popup «Thêm / Cập nhật dự án» 3 tab (sb-duan-3tab.js — DOCUMENTS/DuAn/duan_capnhat_3tab_12-12.sql)
            //   tab 2 Giá trị hợp đồng: quyền xem hợp đồng (BE CanViewProjectContract) · tab 3 Kế hoạch thực hiện: 14/12 quyền như sửa dự án (BE QuanLyDuAnController.KeHoachThucHien.cs — tách rời Kế hoạch chi phí, lưu thẳng không duyệt)
            ["hdgt-doc"] = "quanlyduan/hopdong-giatri-doc",
            ["hdgt-luu"] = "quanlyduan/hopdong-giatri-luu",
            ["hdgt-lichsu"] = "quanlyduan/hopdong-giatri-lich-su",
            ["hdgt-phuchoi"] = "quanlyduan/hopdong-giatri-phuc-hoi",
            ["duan-thoihan-doc"] = "quanlyduan/hopdong-thoihan-doc",
            ["hdgt-ai-chiadot"] = "quanlyduan/hopdong-ai-chiadot",   // 14/12 Claude gợi ý chia đợt thanh toán (QuanLyDuAnController.AiChiaDot.cs)
            ["duan-thoihan-luu"] = "quanlyduan/hopdong-thoihan-luu",
            ["khth-doc"] = "quanlyduan/khth-doc",
            ["khth-luu"] = "quanlyduan/khth-luu",
            ["khth-lichsu"] = "quanlyduan/khth-lich-su",
            ["khth-phuchoi"] = "quanlyduan/khth-phuc-hoi",
            ["khth-chi-luu"] = "quanlyduan/khth-chi-luu",            // 14/12: ghi nhận chi phí thực tế trong tab Kế hoạch (bảng «Ghi nhận chi phí»)
            ["khth-chi-lichsu"] = "quanlyduan/khth-chi-lich-su",
            ["khth-chi-phuchoi"] = "quanlyduan/khth-chi-phuc-hoi",
            // 16/12/2026: «Cập nhật dự án» 4 tab — thông tin bổ sung + liên danh, dự toán nguồn lực, phê duyệt kế hoạch (BE QuanLyDuAnController.CapNhat4Tab.cs)
            ["duan-bs-doc"] = "quanlyduan/bosung-doc",
            ["duan-bs-luu"] = "quanlyduan/bosung-luu",
            ["duan-vd-doc"] = "quanlyduan/vongdoi-doc",              // 16/12 vòng đời dự án (sb-duan-vongdoi.js — sp_DUAN_VongDoi)
            ["duan-vd-luu"] = "quanlyduan/vongdoi-luu",
            ["duan-vd-chiphi"] = "quanlyduan/vongdoi-chiphi",
            ["duan-vd-chiphi-gan"] = "quanlyduan/vongdoi-chiphi-gan",
            ["duan-bs-ma"] = "quanlyduan/bosung-ma",
            ["duan-bs-khach"] = "quanlyduan/bosung-khach",
            ["khth-nl-doc"] = "quanlyduan/khth-nl-doc",
            ["khth-nl-nhansu"] = "quanlyduan/khth-nl-nhan-su",
            ["khth-nl-luu"] = "quanlyduan/khth-nl-luu",
            ["khth-nl-lichsu"] = "quanlyduan/khth-nl-lich-su",
            ["khth-nl-phuchoi"] = "quanlyduan/khth-nl-phuc-hoi",
            ["khth-duyet"] = "quanlyduan/khth-duyet",
            ["khth-pb-doc"] = "quanlyduan/khth-pb-doc",              // 15/12: phiên bản kế hoạch (dự toán → gốc → điều chỉnh) — sp_DUAN_KHTH_PhienBan
            ["khth-pb-ghi"] = "quanlyduan/khth-pb-ghi",
            ["khth-mau-ds"] = "quanlyduan/khth-mau-ds",   // 15/12 chép kế hoạch từ dự án khác (danh sách mẫu, chỉ đọc)
            ["khth-ai"] = "quanlyduan/khth-ai",                    // 15/12: Trợ lý kế hoạch — AI phân tích ảnh chụp số liệu tab Kế hoạch (chỉ khi bấm)
            // 13/12/2026: popup dự án tab 04 Chi phí thực tế · 05 Chênh lệch · 06 Phân chia lợi nhuận (sb-duan-tab-chiphi.js — sp_DUAN_ChiPhiSoSanh; quyền xem hợp đồng)
            ["cps-doc"] = "quanlyduan/chiphi-sosanh-doc",
            ["cps-lichsu"] = "quanlyduan/chiphi-sosanh-lich-su",
            ["cps-chia"] = "quanlyduan/chiphi-sosanh-chia",
            // 13/12/2026: Quản trị chi phí · quỹ giờ · lời/lỗ — Đợt 1 (sb-duan-suckhoe.js — sp_DUAN_QuanTriChiPhi; số kế hoạch / thực tế = sp_DUAN_KHCP_TheoDoi)
            ["qt-duan-cv"] = "chiphiduan/quantri-duan-cv",
            ["qt-duan"] = "chiphiduan/quantri-duan",
            ["qt-duan-kh"] = "chiphiduan/quantri-duan-kh",
            ["qt-nhac"] = "chiphiduan/quantri-nhac",
            ["qt-noibo-ds"] = "chiphiduan/quantri-noibo-ds",
            ["qt-noibo-luu"] = "chiphiduan/quantri-noibo-luu",
            ["qt-capbac-ds"] = "chiphiduan/quantri-capbac-ds",
            ["qt-capbac-luu"] = "chiphiduan/quantri-capbac-luu",
            ["qt-rnc-ds"] = "chiphiduan/quantri-rnc-ds",
            ["qt-rnc-luu"] = "chiphiduan/quantri-rnc-luu",
            ["qt-kiemgio"] = "chiphiduan/quantri-kiemgio",
            ["qt-lydo-luu"] = "chiphiduan/quantri-lydo-luu",
            ["qt-giaitrinh-ds"] = "chiphiduan/quantri-giaitrinh-ds",
            ["qt-giaitrinh-luu"] = "chiphiduan/quantri-giaitrinh-luu",
            ["qt-tiendo-luu"] = "chiphiduan/quantri-tiendo-luu",
            ["qt-lydo-baocao"] = "chiphiduan/quantri-lydo-baocao",
            ["qt-loilo-baocao"] = "chiphiduan/quantri-loilo-baocao",
            ["qt-goikhoan-doc"] = "chiphiduan/quantri-goikhoan-doc",
            ["qt-goikhoan-luu"] = "chiphiduan/quantri-goikhoan-luu",
            ["qt-cocau-doc"] = "chiphiduan/quantri-cocau-doc",   // 13/12 Đợt 7: cơ cấu tài chính dự án
            ["qt-cocau-luu"] = "chiphiduan/quantri-cocau-luu",
            ["qt-cocau-chuan-doc"] = "chiphiduan/quantri-cocau-chuan-doc",
            ["qt-cocau-chuan-luu"] = "chiphiduan/quantri-cocau-chuan-luu",
            ["qt-phanloai-ds"] = "chiphiduan/quantri-phanloai-ds",   // 13/12 Đợt 8: phân loại chi thực tế + chứng từ xúc tiến
            ["qt-phanloai-luu"] = "chiphiduan/quantri-phanloai-luu",
            ["qt-phanloai-tatca"] = "chiphiduan/quantri-phanloai-tatca",   // 13/12 Đợt 8b: phân loại hàng loạt mọi dự án
            ["qt-co-ds"] = "chiphiduan/quantri-co-ds",   // 14/12 Workforce Đợt F: «Dự án có cờ»
            ["cb-kiemviec"] = "chiphiduan/canhbao-kiemviec",   // 15/12 Cảnh báo dự án: dải khi tạo / sửa việc
            ["cb-ds"] = "chiphiduan/canhbao-ds",
            ["cb-tinh"] = "chiphiduan/canhbao-tinh",
            ["cb-ai"] = "chiphiduan/canhbao-ai",
        };

        [HttpPost]
        public async Task<IActionResult> LaiLoApi(string id)
        {
            object ketQua;
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_apiLaiLo.TryGetValue(id, out var api)) throw new Exception("Chức năng không hợp lệ.");

                string noiDung;
                using (var sr = new StreamReader(Request.Body)) noiDung = await sr.ReadToEndAsync();
                // Newtonsoft: chuỗi rỗng → null cho kiểu nullable, "123" → số (form gửi giá trị dạng chuỗi)
                var thamSo = string.IsNullOrWhiteSpace(noiDung) ? new LaiLoDuAnRequest() : (JsonConvert.DeserializeObject<LaiLoDuAnRequest>(noiDung) ?? new LaiLoDuAnRequest());

                ResponseData response = await PostAPIAsync(api, thamSo);
                var duLieu = response.Data?.ToString();
                ketQua = new
                {
                    Success = response.Status,
                    Message = response.Status ? "" : response.Message,
                    Result = string.IsNullOrEmpty(duLieu) ? null : (object)new JRaw(duLieu)
                };
            }
            catch (Exception ex)
            {
                ketQua = new { Success = false, Message = ex.Message, Result = (object?)null };
            }
            return Content(JsonConvert.SerializeObject(ketQua), "application/json; charset=utf-8");
        }
    }
}
