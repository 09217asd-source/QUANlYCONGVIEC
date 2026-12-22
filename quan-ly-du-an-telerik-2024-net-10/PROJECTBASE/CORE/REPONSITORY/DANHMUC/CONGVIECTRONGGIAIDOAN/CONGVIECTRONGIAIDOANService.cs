using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Dtos;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Requests;

namespace REPONSITORY.DANHMUC.CONGVIECTRONGGIAIDOAN;

[RegisterClassAsTransient]
public class CONGVIECTRONGIAIDOANService : ICONGVIECTRONGIAIDOANService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;

    public CONGVIECTRONGIAIDOANService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
    }

    public BaseResponse<GetListPagingResponse> GetList(PostCongViecTrongGiaiDoanGetListRequest request)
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
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId),
                new SqlParameter("@iIsSoHoaChinhLy", request.IsSoHoaChinhLy),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELCongViecTrongGiaiDoan>().ExcuteStoredProcedure("sp_DM_CONGVIECTRONGGIAIDOAN_GetListPaging", parameters).ToList();
            var responseData = new GetListPagingResponse
            {
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value),
                PageIndex = request.PageIndex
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
    public BaseResponse<MODELCongViecTrongGiaiDoan> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELCongViecTrongGiaiDoan>();
        try
        {
            var result = new MODELCongViecTrongGiaiDoan();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == request.Id);
            if (data == null)
                throw new Exception("Không tìm thấy thông tin");
            else
            {
                result = _mapper.Map<MODELCongViecTrongGiaiDoan>(data);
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
    public BaseResponse<PostCongViecTrongGiaiDoanRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostCongViecTrongGiaiDoanRequest>();
        try
        {
            var result = new PostCongViecTrongGiaiDoanRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == request.Id);
            if (data == null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostCongViecTrongGiaiDoanRequest>(data);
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
    public BaseResponse<MODELCongViecTrongGiaiDoan> Insert(PostCongViecTrongGiaiDoanRequest request)
    {
        var response = new BaseResponse<MODELCongViecTrongGiaiDoan>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>()
                .Find(x => x.Ma == request.Ma || x.TenGoi == request.TenGoi);
            if (isExist != null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var add = _mapper.Map<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>(request);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Add(add);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELCongViecTrongGiaiDoan>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    public BaseResponse<MODELCongViecTrongGiaiDoan> Update(PostCongViecTrongGiaiDoanRequest request)
    {
        var response = new BaseResponse<MODELCongViecTrongGiaiDoan>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>()
                .Find(x => x.Id != request.Id && (x.Ma == request.Ma || x.TenGoi == request.TenGoi));
            if (isExist != null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == request.Id);
            if (update != null)
            {
                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELCongViecTrongGiaiDoan>(update);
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
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == request.Id);
            if (delete != null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Update(delete);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Update(delete);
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
    public BaseResponse<List<MODELCombobox>> GetAllCombobox(GetAllRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>()
            .GetAll(x => x.IsActived && !x.IsDeleted).ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenGoi,
            Value = x.Id.ToString(),
        }).OrderBy(x => x.Text).ToList();

        return response;
    }


    public BaseResponse<List<MODELCombobox>> GetAllComboboxByGiaiDoanId(PostCongViecTrongGiaiDoanGetAllRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>()
            .GetAll(x =>
                x.IsActived
                && !x.IsDeleted
                && x.GiaiDoanId == request.GiaiDoanId)
            .ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenGoi,
            Value = x.Id.ToString(),
        }).OrderBy(x => x.Text).ToList();

        return response;
    }

    #region GetCongViecGiaiDoan
    public BaseResponse<List<MODELCombobox>> GetCongViecGiaiDoan(PostCongViecTrongGiaiDoanGetAllRequest request)
    {

        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iIsSoHoaChinhLY", request.IsSoHoaChinhLy),
            };
            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_QUANLYCONGVIEC_From_GIAIDOANDUAN_GetList", parameters)
                .Select(x =>
                {
                    x.Value = x.Value?.ToLower();

                    return x;
                })
                .ToList();
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion



    #region
    public BaseResponse<PostCongViecTrongGiaiDoanRequest> GetByPostNew(GetByIdRequest request)
    {
        var response = new BaseResponse<PostCongViecTrongGiaiDoanRequest>();
        try
        {
            var result = new PostCongViecTrongGiaiDoanRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == request.Id);
            if (data == null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostCongViecTrongGiaiDoanRequest>(data);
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
    #endregion

    #region
    public BaseResponse<PostCongViecTrongGiaiDoanRequest> GetByPostFromGiaiDoan(PostCongViecTrongGiaiDoanRequest request)
    {
        var response = new BaseResponse<PostCongViecTrongGiaiDoanRequest>();
        try
        {
            var result = new PostCongViecTrongGiaiDoanRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CONGVIECTRONGGIAIDOAN>().Find(x => x.Id == request.Id);
            if (data == null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostCongViecTrongGiaiDoanRequest>(data);
                result.IsEdit = true;
            }
            result.GiaiDoanId = request.GiaiDoanId;
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
}