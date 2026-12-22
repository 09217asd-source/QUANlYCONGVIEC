using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.KEHOACHMAU_CHITIET.Dtos;
using MODELS.DANHMUC.KEHOACHMAU_CHITIET.Requests;


namespace REPONSITORY.DANHMUC.KEHOACHMAU_CHITIET;

[RegisterClassAsTransient]
public class KEHOACHMAU_CHITIETService : IKEHOACHMAU_CHITIETService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;

    public KEHOACHMAU_CHITIETService(
        IHttpContextAccessor contextAccessor,
        IUnitOfWork unitOfWork,
        IMapper mapper
    )
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
    }

    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(PostKEHOACHMAU_CHITIETGetListPagingRequest request)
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
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iKeHoachMauId", request.KeHoachMauId.HasValue ? request.KeHoachMauId : Guid.Empty),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELKEHOACHMAU_CHITIET>().ExcuteStoredProcedure("sp_DM_KEHOACHMAU_CHITIET_GetListPaging", parameters).ToList();
            GetListPagingResponse responseData = new()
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
    public BaseResponse<MODELKEHOACHMAU_CHITIET> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELKEHOACHMAU_CHITIET>();
        try
        {
            var result = new MODELKEHOACHMAU_CHITIET();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data == null)
                throw new Exception("Không tìm thấy thông tin");
            else
            {
                result = _mapper.Map<MODELKEHOACHMAU_CHITIET>(data);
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
    public BaseResponse<PostKEHOACHMAU_CHITIETRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostKEHOACHMAU_CHITIETRequest>();
        try
        {
            var result = new PostKEHOACHMAU_CHITIETRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Find(x => x.Id == request.Id);
            if (data == null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostKEHOACHMAU_CHITIETRequest>(data);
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

    //INSERT
    public BaseResponse<MODELKEHOACHMAU_CHITIET> Insert(PostKEHOACHMAU_CHITIETRequest request)
    {
        var response = new BaseResponse<MODELKEHOACHMAU_CHITIET>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>()
                .Find(x => x.KeHoachMauId == request.KeHoachMauId && x.GiaiDoanId == request.GiaiDoanId);
            if (isExist != null)
            {
                throw new Exception("Kế hoạch và giai đoạn đã tồn tại");
            }
            var add = _mapper.Map<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>(request);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Add(add);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELKEHOACHMAU_CHITIET>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    public BaseResponse<MODELKEHOACHMAU_CHITIET> Update(PostKEHOACHMAU_CHITIETRequest request)
    {
        var response = new BaseResponse<MODELKEHOACHMAU_CHITIET>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>()
                .Find(x => x.Id != request.Id && (x.KeHoachMauId == request.KeHoachMauId && x.GiaiDoanId == request.GiaiDoanId));
            if (isExist != null)
            {
                throw new Exception("Kế hoạch và giai đoạn đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Find(x => x.Id == request.Id);
            if (update != null)
            {
                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELKEHOACHMAU_CHITIET>(update);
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
    public BaseResponse<string> Delete(DeleteRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Find(x => x.Id == request.Id);
            if (delete != null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Update(delete);
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
            _unitOfWork.Commit();
            response.Data = request.Id.ToString();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //DELETE LIST
    public BaseResponse<string> DeleteList(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            foreach (var id in request.Ids)
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Find(x => x.Id == id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_KEHOACHMAU_CHITIET>().Update(delete);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            _unitOfWork.Commit();
            response.Data = string.Join(',', request);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //GET ALL FOR COMBOBOX
    public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new();
        SqlParameter iTotalRow = new()
        {
            ParameterName = "@oTotalRow",
            SqlDbType = System.Data.SqlDbType.BigInt,
            Direction = System.Data.ParameterDirection.Output
        };

        var parameters = new[]
        {
                new SqlParameter("@iTextSearch", ""),
                new SqlParameter("@iPageIndex", 0),
                new SqlParameter("@iRowsPerPage", -1),
                iTotalRow
            };

        var result = _unitOfWork.GetRepository<MODELKEHOACHMAU_CHITIET>().ExcuteStoredProcedure("sp_DM_KEHOACHMAU_CHITIET_GetListPaging", parameters).ToList();
        response.Data = result.OrderBy(x => x.Sort)
            .Select(x => new MODELCombobox
            {
                Text = x.KeHoachMauText + " - " + x.GiaiDoanText,
                Value = x.Id.ToString(),
            })
            .ToList();

        return response;
    }
}