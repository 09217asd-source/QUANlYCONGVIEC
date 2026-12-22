using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Dtos;
using MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Requests;

namespace REPONSITORY.THONGKE.BAOCAONHANSUCONGVIEC
{
    [RegisterClassAsTransient]
    public class BaoCaoNhanSuCongViecService : IBaoCaoNhanSuCongViecService
    {
        private readonly IUnitOfWork _unitOfWork;

        public BaoCaoNhanSuCongViecService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public BaseResponse<List<ModelBaoCaoNhanSuCongViec>> ThongKeSoGioCongNhanVienSoVoiCongTy(GetBaoCaoNhanSuCongViecRequest request)
        {
            var response = new BaseResponse<List<ModelBaoCaoNhanSuCongViec>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId),
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iTuNgay ",request.TuNgay),
                    new SqlParameter("@iDenNgay ",request.DenNgay),
                };

                var result = _unitOfWork.GetRepository<ModelBaoCaoNhanSuCongViec>()
                    .ExcuteStoredProcedure("SP_BaoCao_NhanSu_CongViec", parameters).ToList();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

    }
}
