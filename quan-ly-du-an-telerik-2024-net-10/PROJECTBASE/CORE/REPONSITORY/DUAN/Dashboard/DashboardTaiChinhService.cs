using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Linq;
using MODELS;
namespace REPONSITORY.DUAN.Dashboard
{
    // QLDA - dịch vụ đọc VIEW tổng hợp tài chính dự án. Chỉ đọc (keyless view), không ghi.
    [RegisterClassAsTransient]
    public class DashboardTaiChinhService : IDashboardTaiChinhService
    {
        private readonly IUnitOfWork _unitOfWork;

        public DashboardTaiChinhService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public BaseResponse<List<VW_DUAN_TAICHINH>> GetAll()
        {
            var response = new BaseResponse<List<VW_DUAN_TAICHINH>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<VW_DUAN_TAICHINH>()
                    .GetAll(x => true)
                    .OrderByDescending(x => x.GiaTriHD)
                    .ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}
