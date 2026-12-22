using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests;
using REPONSITORY.DUAN.QUANLYDUAN_QUAHAN;

namespace REPONSITORY.DUAN.QUANLYDUAN;

[RegisterClassAsTransient]
public class QUANLYDUAN_QUAHANService : IQUANLYDUAN_QUAHANService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;

    public QUANLYDUAN_QUAHANService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
    }

    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(GetListQuanLyDuAn_QuaHanRequest request)
        {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iLoaiDuAn", request.LoaiDuAn.HasValue ? request.LoaiDuAn : DBNull.Value),
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyDuAn_QuaHan>().ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_QUAHAN_GetListPaging", parameters).ToList();

            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value)
            };
            response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //GET BY ID
    public BaseResponse<MODELQuanLyDuAn_QuaHan> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELQuanLyDuAn_QuaHan>();
        try
        {
            var result = new MODELQuanLyDuAn_QuaHan();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data is null)
            {
                throw new Exception("Không tìm thấy thông tin");
            }
            else
            {
                result = _mapper.Map<MODELQuanLyDuAn_QuaHan>(data);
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

    //GET BY POST (INSERT/UPDATE)
    public BaseResponse<PostQuanLyDuAn_QuaHanRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostQuanLyDuAn_QuaHanRequest>();
        try
        {
            var result = new PostQuanLyDuAn_QuaHanRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.Id);
            if (data is null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostQuanLyDuAn_QuaHanRequest>(data);
                result.IsEdit = true;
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

  

    //UPDATE
    public BaseResponse<MODELQuanLyDuAn_QuaHan> Update(PostQuanLyDuAn_QuaHanRequest request)
    {
        var response = new BaseResponse<MODELQuanLyDuAn_QuaHan>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                .Find(x => x.Id != request.Id && x.MaDuAn == request.MaDuAn);
            if (isExist is not null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.Id);
            if (update is not null)
            {
                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanLyDuAn_QuaHan>(update);
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //DELETE
   

    public BaseResponse<List<MODELCombobox>> GetAllComboBox(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
            .GetAll(x => !x.IsDeleted && x.IsActived)
            .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn })
            .ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.MaDuAn + " - " + x.TenDuAn,
            Value = x.Id.ToString(),
        }).OrderBy(x => x.Text).ToList();

        return response;
    }

}
