using System.Text.Json;
using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using FluentValidation.Results;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.THONGKEKETQUACONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using static System.Runtime.InteropServices.JavaScript.JSType;


namespace REPONSITORY.DUAN.THONGKEKETQUACONGVIECDUAN;

[RegisterClassAsTransient]
public class THONGKEKETQUACONGVIECDUANService : ITHONGKEKETQUACONGVIECDUANService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;
    private IWebHostEnvironment _webHostEnvironment;

    public THONGKEKETQUACONGVIECDUANService(
        IHttpContextAccessor contextAccessor,
        IUnitOfWork unitOfWork,
        IMapper mapper,
        IWebHostEnvironment webHostEnvironment)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _webHostEnvironment = webHostEnvironment;
        _contextAccessor = contextAccessor;
    }
    public BaseResponse<List<MODELThongKeKetQuaCongViecDuAn>> ThongKeKetQuaCongViecDuan(GetByYearRequest request)
	{

        var response = new BaseResponse<List<MODELThongKeKetQuaCongViecDuAn>>();
        try
        {
			var parameters = new[]
			{
				new SqlParameter("@nam",request.Id)
			};
			var data = _unitOfWork.GetRepository<MODELThongKeKetQuaCongViecDuAn>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKeKetQuaDuAn", parameters)
            .ToList();


            response.Data = data;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;



    }

}