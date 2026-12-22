using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.THONGKE.BangChamCongTheoGio.Dtos;
using MODELS.THONGKE.BangChamCongTheoGio.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace REPONSITORY.THONGKE.BANGCHAMCONGTHEOGIO
{
    [RegisterClassAsTransient]
    public class BANGCHAMCONGTHEOGIOService : IBANGCHAMCONGTHEOGIOService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public BANGCHAMCONGTHEOGIOService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        public BaseResponse <List<MODELBangChamCongTheoGio_ChiTiet>> ExportData(GetListBangChamCongTheoGioRequest request, out string DonVi)
        {
            DonVi = string.Empty;
            BaseResponse<List<MODELBangChamCongTheoGio_ChiTiet>> response = new BaseResponse<List<MODELBangChamCongTheoGio_ChiTiet>>();
            try
            {

                var parameters2 = new[]
                {
 
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay.Value : DBNull.Value),
                    
                };
                List<MODELBangChamCongTheoGio_ChiTiet> model= _unitOfWork.GetRepository<MODELBangChamCongTheoGio_ChiTiet>().ExcuteStoredProcedure("sp_BangChamCongTheoGio_ChiTiet", parameters2).ToList();
                response.Data = model;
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
