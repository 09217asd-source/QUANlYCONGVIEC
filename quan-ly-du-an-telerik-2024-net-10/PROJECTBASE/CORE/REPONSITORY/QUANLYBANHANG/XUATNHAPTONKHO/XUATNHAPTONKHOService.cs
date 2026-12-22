using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Dtos;
using MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Requests;

namespace REPONSITORY.QUANLYBANHANG.XUATNHAPTONKHO
{
    [RegisterClassAsTransient]
    public class XUATNHAPTONKHOService : IXUATNHAPTONKHOService
    {
        private IUnitOfWork _unitOfWork;

        public XUATNHAPTONKHOService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        //GET LIST
        public BaseResponse<List<MODELXuatNhapTonKho>> GetList(POSTXuatNhapTonKhoRequest request)
        {
            var response = new BaseResponse<List<MODELXuatNhapTonKho>>();
            try
            {
                var result = new List<MODELXuatNhapTonKho>();

                var parameters = new[]
                {
                    new SqlParameter("@iDenNgay",request.DenNgay ?? null)
                };

                var data = _unitOfWork.GetRepository<MODELXuatNhapTonKhoGetList>()
                    .ExcuteStoredProcedure("sp_QLBH_XUATNHAPTONKHO_GetListNew", parameters)
                    .ToList();

                var groupedResult = data
                    .GroupBy(item => item.HangHoaId)
                    .ToList();

                // Loại 1: Nhập, Loại 2: Xuất
                var index = 1;
                foreach (var group in groupedResult)
                {
                    // Xử lý dữ liệu bán hàng
                    var duLieu = group.ToList();
                    CalculateItemBans(duLieu);

                    // Import dữ liệu
                    var item = new MODELXuatNhapTonKho
                    {
                        STT = index++,
                        HangHoa_TenGoi = duLieu[0].TenHangHoa,
                        HangHoa_MaHang = duLieu[0].MaHangHoa,
                        HangHoa_DonViTinh = duLieu[0].DonViTinh
                    };

                    // TỒN ĐẦU KỲ
                    item.TonDauKy_SL = SoLuongTon(duLieu, request.TuNgay ?? DateTime.MinValue);
                    item.TonDauKy_DGT = CalculateDonGia(duLieu, request.TuNgay ?? DateTime.MinValue);

                    // NHẬP TRONG KỲ
                    var duLieuNhapTrongKy = duLieu.Where(x =>
                                            x.LoaiId == 1
                                            && x.NgayXuLy >= request.TuNgay
                                            && x.NgayXuLy <= request.DenNgay
                                        );
                    if (duLieuNhapTrongKy.Any())
                    {
                        item.NhapTrongKy_SL = duLieuNhapTrongKy.Sum(x => x.SL ?? 0);
                        item.NhapTrongKy_DGN = duLieuNhapTrongKy.Sum(x => (x.SL ?? 0) * (x.DG ?? 0)) / duLieuNhapTrongKy.Sum(x => x.SL ?? 0);
                    }
                    else
                    {
                        item.NhapTrongKy_SL = 0;
                        item.NhapTrongKy_DGN = 0;
                    }

                    // XUẤT TRONG KỲ
                    var duLieuXuatTrongKy = duLieu.Where(x =>
                                            x.LoaiId == 2
                                            && x.NgayXuLy >= request.TuNgay
                                            && x.NgayXuLy <= request.DenNgay
                                        );

                    item.XuatTrongKy_SL = duLieuXuatTrongKy.Any() ? duLieuXuatTrongKy.Sum(x => x.SL ?? 0) : 0;
                    item.XuatTrongKy_DGX = CalculateDonGia(duLieu, request.DenNgay ?? DateTime.MinValue, 2);

                    // Tồn kho
                    item.TonKho_SL = item.TonDauKy_SL + item.NhapTrongKy_SL - item.XuatTrongKy_SL;
                    item.TonKho_DGT = item.XuatTrongKy_DGX;
                    item.ThanhTienTon = item.TonKho_SL * item.TonKho_DGT;

                    // HOÀN TẤT
                    result.Add(item);
                }

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        int SoLuongTon(List<MODELXuatNhapTonKhoGetList> data, DateTime ThoiGian)
        {
            var result = data
                .Where(x => x.NgayXuLy < ThoiGian)
                .Sum(x => x.LoaiId == 1 ? x.SL ?? 0 : -(x.SL ?? 0));

            return result;
        }

        void CalculateItemBans(List<MODELXuatNhapTonKhoGetList> items)
        {
            var itemBans = items
                .Where(x => x.LoaiId == 2)
                .OrderBy(x => x.NgayXuLy)
                .ToList();
            var index = 0;
            foreach (var ban in itemBans)
            {
                var itemNhaps = items
                        .Where(x => x.LoaiId == 1 && x.NgayXuLy < ban.NgayXuLy)
                        .ToList();
                if (index == 0)
                {
                    ban.DG = itemNhaps.Sum(x => (x.SL ?? 0) * (x.DG ?? 0)) / itemNhaps.Sum(x => x.SL ?? 0);
                }
                else
                {
                    (double giaTriBanTruocDo, int soLuongBanTruocDo) = GiaTriBanTruocDo(itemBans.Take(index).ToList());
                    ban.DG = (itemNhaps.Sum(x => (x.SL ?? 0) * (x.DG ?? 0)) - giaTriBanTruocDo) / (itemNhaps.Sum(x => x.SL ?? 0) - soLuongBanTruocDo);
                }
                index++;
            }
        }

        (double, int) GiaTriBanTruocDo(List<MODELXuatNhapTonKhoGetList> banItems)
        {
            var giaTri = banItems.Sum(x => (x.SL ?? 0) * (x.DG ?? 0));
            var soLuong = banItems.Sum(x => x.SL ?? 0);
            return (giaTri, soLuong);
        }

        // Trường hợp: 1 - tồn đầu kỳ, 2 - xuất trong kỳ
        // 1: Lấy những Item có ngày xử lý "<" từ ngày
        // 2: Lấy những Item có ngày xử lý "<=" đến ngày
        double CalculateDonGia(List<MODELXuatNhapTonKhoGetList> items, DateTime thoiGian, int truongHop = 1)
        {
            var targetItems = items.Where(x => truongHop == 1 ? x.NgayXuLy < thoiGian : x.NgayXuLy <= thoiGian).ToList();
            if (!targetItems.Any()) return 0;

            double tongGiaTri = 0, tongSoLuong = 0;

            foreach (var x in targetItems)
            {
                var heSo = x.LoaiId == 1 ? 1 : -1;
                tongGiaTri += heSo * (x.SL ?? 0) * (x.DG ?? 0);
                tongSoLuong += heSo * (x.SL ?? 0);
            }

            return tongSoLuong == 0 ? 0 : tongGiaTri / tongSoLuong;
        }
    }
}
