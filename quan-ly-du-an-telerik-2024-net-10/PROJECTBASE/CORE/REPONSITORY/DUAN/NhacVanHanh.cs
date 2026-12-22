using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using System;
using System.Data;

namespace REPONSITORY.DUAN
{
    // 06/12/2026 — Nhắc vận hành theo Google Sheet (ChuaChiScheduler gọi mỗi 30 phút; mỗi SP tự chống gửi trùng trong ngày):
    //   sp_TS_GIAONHAN_GuiNhac (hạn giấy tờ xe ≤ 30 ngày), sp_TC_THU_GuiNhac (khoản thu đến hạn / bản lưu chưa thu hồi),
    //   sp_CV_CUOITHANG_GuiNhac (việc chốt cuối tháng sắp / quá hạn). SP chưa có (PROD chưa chạy script) → bỏ qua, thử lại lần sau.
    //   sp_TS_QUANLY_GuiNhac (06/12: tài sản — xác nhận định kỳ, chờ nhận, THU HỒI khi người giữ nghỉ việc, bảo hành/bảo trì; DOCUMENTS/TaiSan/quanly_taisan_360_06-12.sql).
    //   sp_DUAN_DOITAC_GuiNhac (07/12: đối tác xem dự án qua QR — tự thu hồi 60 ngày không xem / hết hạn quá 30 ngày, tự khoá mã khi dò / lộ, nhắc chủ trì + người gán; DOCUMENTS/DuAn/doitac_xem_duan_qr_07-12.sql).
    //   Tắt toàn bộ bằng cấu hình NhacVanHanh:Bat=false.
    public static class NhacVanHanh
    {
        private static readonly string[] _sp = { "sp_TS_GIAONHAN_GuiNhac", "sp_TC_THU_GuiNhac", "sp_CV_CUOITHANG_GuiNhac", "sp_TS_QUANLY_GuiNhac", "sp_DUAN_DOITAC_GuiNhac",
            "sp_DUAN_BaoCao_NhacTuan",
            "sp_DUAN_BaoCaoCuoiNgay_Nhac",   // 13/12/2026: từ 18 giờ, dự án hôm nay có người làm mà chưa gửi báo cáo ngày → chuông người phụ trách báo cáo (mở Báo cáo nhanh kỳ Ngày), 1 lần / dự án / ngày; tắt HT_CAUHINH_CHUNG DUAN_BC_CUOINGAY {"Bat":0}, đổi giờ {"Gio":19}; DOCUMENTS/DuAn/baocao_cuoingay_13-12.sql
            "sp_QCV_CHOTKY_GuiNhac",
            "sp_DUAN_CanhBao_GuiNhac",   // 15/12/2026: bản tin cảnh báo dự án theo bộ phận (Tiến độ / Chi phí – Kế toán / Dòng tiền – Tài chính) — ngày làm việc sau 8:00, chỉ báo khi có cờ mới (thứ Hai tóm tắt cả tuần); người nhận = người có 3 chức năng SYS_MENU «Cảnh báo dự án ·…»; DOCUMENTS/DuAn/duan_canhbao_tiendo_taichinh_15-12.sql; tắt HT_CAUHINH_CHUNG DUAN_CANHBAO {"Bat":0}
            "sp_QCV_CANHBAO_GuiNhac",   // 12/12/2026: Cảnh báo – Nhắc việc (màn 1.6 /ThongBao): nhắc việc cá nhân đến hạn → chuông người ghi; cảnh báo kế hoạch / hợp đồng quá hạn, đến hạn hôm nay → chuông tổng hợp chủ trì + ceo, 1 lần/ngày sau 8:00; tắt HT_CAUHINH_CHUNG QCV_CANHBAO_NHAC; DOCUMENTS/CongViec/qcv_canhbao_nhacchuong_12-12.sql
            "sp_DUAN_CongViecMau_TuDong",   // 11/12/2026: thư viện công việc chuẩn — 1 lần/ngày sau 6 giờ: tự gán nhãn việc mới, mùng 1 phân tích đề xuất điều chỉnh, nhắc người phụ trách khối / quản trị (DOCUMENTS/CongViec/thuvien_congviec_rasoat_tudong_11-12.sql)
            "sp_DUAN_HoSo_NhacHan",   // 11/12/2026: hồ sơ dự án còn 30 / 7 ngày / hết hạn hôm nay → chuông chủ trì + người đặt hạn (DOCUMENTS/DuAn/hoso_nhac_hethan_11-12.sql; tắt HT_CAUHINH_CHUNG HS_NHAC_HETHAN)
            "sp_CL_CHAMNHANH_NhacThieuBuoi",   // 11/12/2026: buổi sáng (10:00) / chiều (15:00) dự án đang làm còn người lao động chưa chấm công → chuông chủ trì + quản lý chấm công (DOCUMENTS/ChamCong/nhac_thieu_chamcong_buoi_duan_11-12.sql; tắt HT_CAUHINH_CHUNG CL_NHAC_THIEUBUOI)   // 11/12/2026: chủ trì chưa chốt việc định kỳ tháng trước — chuông mùng 1/4/7/10 (DOCUMENTS/CongViec/qcv_chotky_nhac_11-12.sql)
            "sp_CL_ThieuCCDuAn_GuiNhac",   // 11/12/2026: người quản lý chấm công dự án — ngày làm việc trước dự án không có chấm công → chuông 1 lần/ngày sau 8:00 (tháng đầu tiên trong năm chỉ nhắc, sau đó trừ điểm tháng); DOCUMENTS/NhanSu/Luong/thieu_cc_duan_nhac_11-12.sql; tắt HT_CAUHINH_CHUNG CL_NHAC_THIEUCC_DUAN
            "sp_CL_TuanThuCC_ChaoTuan",   // 12/12/2026: ghi nhận tuần — ngày làm việc đầu tuần sau 8:00, một chuông «mẫu mực + tiến bộ» chấm công dự án tuần trước (chống trùng theo tuần); DOCUMENTS/ChamCong/ChamNhanh/tuanthu_quanly_chamcong_12-12.sql; tắt CC_DUAN_TUANTHU.CongKhai.ChaoTuan
            "sp_CL_TuanThuCC_NhacTheoDoi",   // 12/12/2026: người theo dõi chấm công dự án (người quản lý không phải phụ trách chính) — sáng ngày làm việc một chuông «dự án chưa chấm công hôm qua» để nhắc người chính, không trừ điểm; DOCUMENTS/ChamCong/ChamNhanh/tuanthu_nhac_theodoi_12-12.sql; tắt CC_DUAN_TUANTHU.NhacTheoDoi
            "sp_CL_TuanThuCC_NhacLeoThang",   // 12/12/2026: Đợt 2 leo thang — dự án thiếu chấm công ≥ 2 ngày làm việc liên tiếp → chuông quản lý trực tiếp của người phụ trách; ≥ 5 ngày hoặc cuối tháng còn thiếu → ceo; 1 chuông/người/ngày, chỉ nhắc; DOCUMENTS/ChamCong/ChamNhanh/tuanthu_nhac_leothang_12-12.sql; tắt CC_DUAN_TUANTHU.Nhac.LeoThang
            "sp_HT_TaiKhoan_TuKhoaNghi",   // 11/12/2026: tài khoản gắn nhân sự đã nghỉ / hết đợt làm việc → tự khoá + chuông admin/ceo/người quản lý; báo trước 3 ngày (DOCUMENTS/HeThong/taikhoan_tukhoa_nghiviec_11-12.sql; tắt HT_CAUHINH_CHUNG TK_TUKHOA_NGHI)
            "sp_HR_NhanSu_MaDongBo",   // 11/12/2026 tối: mã NS tự đổi theo chức danh (NS01_ ↔ NS01_NS_, ngày hiệu lực lịch sử hồ sơ) / chuyển nhóm; ghi nhận mã sửa trực tiếp; mã cũ giữ cho máy chấm công — chạy TRƯỚC lấy lượt máy; tắt HT_CAUHINH_CHUNG MANS_DONGBO {"Bat":false}; DOCUMENTS/NhanSu/ma_nhansu_rangbuoc_11-12.sql
            "sp_CC_May_DongBoZK",   // 11/12/2026: lấy lượt chấm trực tiếp từ CSDL ZKBIOTIME (BioTime) qua sp_CC_May_GhiLuot — chạy TRƯỚC nhắc chưa chấm công; cấu hình HT_CAUHINH_CHUNG CC_MAY_ZK (Bat/TuNgay/IdCuoi); DOCUMENTS/ChamCong/CongTy/cc_may_dongbo_zkbiotime_11-12.sql
            "sp_CC_May_NhacChuaGan",   // 11/12/2026: chuông «mã máy có lượt chưa gắn người» cho người có Sửa/Duyệt «Quản lý chấm công» + ceo — chỉ khi có lượt chưa gắn mới, ≤ 1 lần/ngày; tắt CC_NHAC_TUDONG.BatMayChuaGan; DOCUMENTS/ChamCong/CongTy/cc_may_nhac_chuagan_11-12.sql
            "sp_CC_DiemDanh_NhacCeo",   // 11/12/2026: chuông tổng hợp «Điểm danh hôm nay» (công ty + dự án) cho ceo + người ceo uỷ quyền, 1 lần/ngày sau giờ vào ca + 60′, cập nhật số khi chưa đọc; tắt HT_CAUHINH_CHUNG CC_DDHN_NHAC; DOCUMENTS/ChamCong/CongTy/cc_diemdanh_homnay_ceo_11-12.sql
            // 12/12/2026: Thống nhất thiết kế Đợt 3 — nhắc bổ sung (DOCUMENTS/HeThong/nhac_bosung_dot3_12-12.sql), mỗi loại bật/tắt ở Cấu hình chung › «Nhắc bổ sung» (khoá NHAC_BOSUNG), gửi chung qua sp_HT_Nhac_Gui (chống trùng Khoa)
            "sp_TC_DuyetPhieu_GuiNhac",   // 14/12/2026: luồng duyệt 4 bước Tạm ứng / TT tạm ứng / Đề nghị thanh toán — báo từng bước, nhắc lại mỗi NhacLaiGio giờ, leo thang quản lý trực tiếp / ceo; BE còn gọi ngay sau thao tác (BE/Helper/TcBaoNgay.cs); tắt HT_CAUHINH_CHUNG TC_DUYET_NHAC {"Bat":false}; DOCUMENTS/TaiChinh/tc_duyetphieu_thongbao_14-12.sql
            "sp_TC_TamUng_GuiNhac",   // 16/12/2026: tạm ứng đã chi sắp / đến / quá hạn quyết toán → người nhận, quá lâu → trưởng phòng + ceo + chủ trì; thay phần nhắc treo hằng ngày của sp_DUAN_KhoanTreo; tắt / đổi ngày ở nút «Quy định» màn Tạm ứng và thu hồi; DOCUMENTS/TaiChinh/tc_tamung_thuhoi_16-12.sql
            "sp_HT_ChoDuyet_GuiNhac",   // N1 đơn / phiếu chờ duyệt quá 24 giờ → người duyệt; quá 3 ngày → quản lý trực tiếp; quá 7 ngày → ceo
            "sp_DUAN_VongDoi_TuDong",   // 16/12/2026: vòng đời dự án — tự chuyển Đang thực hiện / Bảo hành / Duy trì / Hoàn thành theo ngày, chạy TRƯỚC các nhắc hạn (DOCUMENTS/DuAn/VongDoi_16-12)
            "sp_DUAN_HanDuAn_GuiNhac",
            "sp_DUAN_KHTH_NhacHan",   // 15/12/2026: hạn công việc trong kế hoạch dự án (tab 03 Cập nhật dự án) → người phụ trách (bắt đầu ngày mai / còn N ngày / quá hạn, một chuông / ngày) + chủ trì khi quá ≥ N ngày; NHAC_BOSUNG.HanViecKH (DOCUMENTS/DuAn/duan_khth_nhachan_15-12.sql)   // N2 dự án còn 7 ngày / hết hạn hôm nay / quá hạn (gộp tuần) → chủ trì; quá 7 ngày → ceo
            "sp_DUAN_QuaHanThieuTT_GuiNhac",   // 12/12/2026: dự án quá hạn → người có thẩm quyền, thiếu thông tin cần thiết → chủ trì; mỗi ngày đến khi đủ, link mở thẳng popup cập nhật (thay phần quá hạn của N2) — DOCUMENTS/DuAn/nhac_quahan_thieutt_baocaotuan_12-12.sql
            "sp_DUAN_BaoCaoTuan_NhacGoc",   // 12/12/2026: việc nhắc báo cáo tuần đang mở (sp_DUAN_BaoCao_NhacTuan) → thông báo cửa sổ nhắc góc dưới phải, tự ẩn khi đã báo cáo
            "sp_HR_HopDong_GuiNhac",   // N3 hợp đồng lao động / thử việc sắp hết hạn → HR + ceo + quản lý trực tiếp
            "sp_DUAN_CongNo_GuiNhac",   // N5 phải thu khách hàng quá hạn → tài chính + chủ trì, lặp tuần
            "sp_VB_LuanChuyen_GuiNhac",   // N4 văn bản chuyển đến chưa xử lý → người nhận, rồi người chuyển
            "sp_KH_CoHoi_GuiNhac",   // N6 cơ hội đến ngày dự kiến ký / báo giá sắp hết hiệu lực → người phụ trách
            "sp_TC_ThieuChungTu_GuiNhac",   // N7 phiếu đã chi chưa có chứng từ → người đề nghị, gộp tuần
            "sp_DUAN_ThanhPhan_GuiNhac",   // N8 dự án đang chạy thiếu chủ trì / quản lý chấm công → chủ trì + ceo, gộp tuần
            "sp_THUONG_GiuLai_GuiNhac",   // 12/12/2026 cấu hình thưởng động đợt 7: đến hạn trả phần thưởng dự án giữ lại (QUY.GIULAI_PCT > 0, tính từ ngày chốt) → chủ trì + ceo, chống trùng theo phiếu; DOCUMENTS/TaiChinh/thuong_cauhinh_dong_dot7_12-12.sql
            "sp_HT_SuKienNV_GuiNhac",   // 12/12/2026: sự kiện công việc / tài chính / đơn xin của nhân viên công ty → người được giao / người duyệt (riêng, link sâu) + lãnh đạo phòng · người duyệt HT · chủ trì (tóm tắt ngày); tắt / đổi ở Cấu hình chung khoá NHAC_SUKIEN_NV; DOCUMENTS/HeThong/nhac_sukien_nhanvien_12-12.sql
            "sp_DUAN_TB_ThamQuyen_TomTat",   // 12/12/2026: tin TÓM TẮT dự án × ngày cho người có thẩm quyền (chủ trì, quản lý chấm công, phụ trách chính, đối tác có tài khoản) — điểm danh / vào–ra / chấm hộ / tự khai / đăng ký / duyệt / nhập sản lượng; mức info không bật lên, cập nhật số mỗi 30′ (6–22 giờ); không tính việc của chính người nhận; tắt HT_CAUHINH_CHUNG DUAN_TB_THAMQUYEN; DOCUMENTS/ChamCong/ChamNhanh/thongbao_thamquyen_duan_12-12.sql
            "sp_CV_NgoaiLe_TuDong",   // 12/12/2026: Đợt 3 gợi ý xem lại giờ công — 1 lần/ngày sau 6 giờ quét 40 ngày; thứ Hai sau 8 giờ một chuông tóm tắt người làm + người quản lý trực tiếp (ngoại lệ lớn), không leo thang; tắt HT_CAUHINH_CHUNG CV_NGOAILE {"Bat":0} / {"NhacTuan":0}; DOCUMENTS/DuAn/ngoaile_giocong_dot3_12-12.sql
            "sp_QCV_BanTin_Sang",   // 13/12/2026 P1-E: bản tin sáng «Việc của bạn» — ngày làm việc sau 7 giờ, một chuông info / người / ngày (đến hạn · quá hạn · chờ bạn duyệt · giờ tuần); kênh mới, nhắc cũ giữ nguyên; tắt HT_CAUHINH_CHUNG QCV_BANTIN {"Bat":0}; DOCUMENTS/CongViec/qcv_taiviec_bantin_13-12.sql
            "sp_CV_TuanNop_NhacTuan",   // 13/12/2026 P1-A bản 2: thứ Hai sau 8 giờ, một chuông / người duyệt / tuần — số người × tuần giờ công chờ duyệt, link ?sbtn=duyet (DOCUMENTS/CongViec/qcv_nop_duyet_tuan_13-12.sql)
            "sp_DUAN_DoiTuongCP_Nen",   // 13/12/2026 Đối tượng chi phí Đợt B: việc chung mới (35 ngày) chưa có gợi ý → tính gợi ý; thứ Hai sau 8 giờ chuông người có ≥ 4 giờ việc chung chưa gán (4 tuần), link ?sbdtc=1 (DOCUMENTS/DuAn/duan_doituong_chiphi_dotB_13-12.sql)
            "sp_QCV_GioTreo_NhacTuan",   // 13/12/2026 P0-D PA1: thứ Hai sau 8 giờ, một chuông / người / tuần — việc chưa hoàn thành có giờ đã khai, không động ≥ 7 ngày (giờ chưa vào KPI) → mở thẳng danh sách «Có giờ chưa vào KPI» có nút Trình duyệt; tắt HT_CAUHINH_CHUNG QCV_GIOTREO {"Bat":0}; DOCUMENTS/CongViec/qcv_giotreo_nhactuan_13-12.sql
            "sp_HT_QuyenRieng_HetHan_TuDong",   // 12/12/2026 P2-2: ngoại lệ quyền có hạn — nhắc quản trị trước 7 ngày, quá hạn tự gỡ (ghi lịch sử, phục hồi theo lần)
            "sp_HR_HieuSuat_GuiNhac",   // 15/12/2026: kết quả & hiệu suất hai chiều — mỗi tuần một chuông cho nhân viên (kết quả của mình) + lãnh đạo (người mình quản lý) (DOCUMENTS/NhanSu/DiemThang/hieusuat_nhac_haichieu_15-12.sql; tắt ở Cấu hình chung › Nhắc bổ sung)
            "sp_HR_VinhDanh_TuDong",   // 15/12/2026: vinh danh tự động — ngày 1–5 sau 8 giờ chuông riêng người lọt «Xuất sắc tháng trước»; công việc chấm 5 sao → tự đăng bài + chuông người làm (hạ sao thì ẩn); tắt HT_CAUHINH_CHUNG VINHDANH_TUDONG {"Bat":0}; DOCUMENTS/NhanSu/Luong/vinhdanh_tudong_15-12.sql
            "sp_HT_RaSoatQuyen_TuDong",   // 12/12/2026: rà soát quyền theo quý — ngày đầu quý sau 8:00 tự mở đợt + chuông người quản lý trực tiếp; nhắc hằng tuần dòng chưa xác nhận; quá hạn báo admin (DOCUMENTS/HeThong/rasoat_quyen_quy_12-12.sql; tắt HT_CAUHINH_CHUNG RASOAT_QUYEN $.Bat=0)
            // 14/12/2026 (Workforce Đợt B): "sp_CC_CongTy_NhacTuDong" chuyển sang job riêng 5 phút REPONSITORY.HETHONG.NhacChamCongScheduler (nhắc sau CC_NHAC_TUDONG.PhutNhacVao phút)
        };   // trước đây — 10/12/2026: nhân viên công ty chưa chấm công (giờ vào ca + 30′) / chưa chấm giờ ra (hết ca + 60′) — chuông 1 lần/loại/ngày; tính cả chấm công dự án, chờ dữ liệu máy chấm công; bật/tắt HT_CAUHINH_CHUNG CC_NHAC_TUDONG   // 09/12/2026: nhắc báo cáo tuần tự động (người phụ trách = phân công / quản lý chấm công / chủ trì), de-dup theo tuần, đến khi dự án kết thúc

        public static void Chay(IServiceProvider sp)
        {
            var config = sp.GetRequiredService<IConfiguration>();
            if (string.Equals(config["NhacVanHanh:Bat"], "false", StringComparison.OrdinalIgnoreCase)) return;
            var enc = sp.GetRequiredService<IEncryptDecrypt>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(config.GetConnectionString("DatabaseContext")));
            cn.Open();
            foreach (var ten in _sp)
            {
                try
                {
                    using var cmd = new SqlCommand("dbo." + ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                    cmd.ExecuteNonQuery();
                }
                catch { /* từng SP độc lập: lỗi một cái không chặn cái khác */ }
            }
        }
    }
}
