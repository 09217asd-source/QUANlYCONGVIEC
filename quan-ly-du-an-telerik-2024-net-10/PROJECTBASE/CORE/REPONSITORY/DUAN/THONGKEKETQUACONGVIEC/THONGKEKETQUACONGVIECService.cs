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


namespace REPONSITORY.DUAN.THONGKEKETQUACONGVIEC;

[RegisterClassAsTransient]
public class THONGKEKETQUACONGVIECService : ITHONGKEKETQUACONGVIECService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;
    private IWebHostEnvironment _webHostEnvironment;

    public THONGKEKETQUACONGVIECService(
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

   
    public BaseResponse<List<MODELThongKeKetQuaCongViec>> ThongKeKetQuaCongViec(GetByYearRequest request)
    {

        var response = new BaseResponse<List<MODELThongKeKetQuaCongViec>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@CurrentYear",request.Id)
            };
            var data = _unitOfWork.GetRepository<MODELThongKeKetQuaCongViec>()
                .ExcuteStoredProcedure("sp_DUAN_THONGKEKETQUACONGVIEC_ThongKeKetQuaCongViec", parameters)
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
    public BaseResponse<List<MODELThongKeKetQuaCongViec>> ThongKeKetQuaCongViecP(GetByYearRequest request)
    {

        var response = new BaseResponse<List<MODELThongKeKetQuaCongViec>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@CurrentYear",request.Id)
            };
            var data = _unitOfWork.GetRepository<MODELThongKeKetQuaCongViec>()
                .ExcuteStoredProcedure("sp_DUAN_THONGKEKETQUACONGVIEC_PThongKeKetQuaCongViec", parameters)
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
    public BaseResponse<List<MODELThongKeKetQuaCongViecTuan>> ThongKeKetQuaCongViecTuan(GetByThangYearRequest request)
    {

        var response = new BaseResponse<List<MODELThongKeKetQuaCongViecTuan>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@CurrentYear",request.Year),
                new SqlParameter("@CurrentThang",request.Thang)
            };
            var data = _unitOfWork.GetRepository<MODELThongKeKetQuaCongViecTuan>()
                .ExcuteStoredProcedure("sp_DUAN_THONGKEKETQUACONGVIEC_ThongKeKetQuaCongViecTuan", parameters)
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
    public BaseResponse<List<MODELThongKeKetQuaCongViecTuan>> ThongKeKetQuaCongViecTuanP(GetByThangYearRequest request)
    {

        var response = new BaseResponse<List<MODELThongKeKetQuaCongViecTuan>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@CurrentYear",request.Year),
                new SqlParameter("@CurrentThang",request.Thang)
            };
            var data = _unitOfWork.GetRepository<MODELThongKeKetQuaCongViecTuan>()
                .ExcuteStoredProcedure("sp_DUAN_THONGKEKETQUACONGVIEC_PThongKeKetQuaCongViecTuan", parameters)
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