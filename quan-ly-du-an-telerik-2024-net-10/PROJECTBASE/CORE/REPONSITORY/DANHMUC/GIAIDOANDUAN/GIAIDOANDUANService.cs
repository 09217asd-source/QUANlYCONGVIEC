using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DANHMUC.GIAIDOANDUAN.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;


namespace REPONSITORY.DANHMUC.GIAIDOANDUAN;

[RegisterClassAsTransient]
public class GIAIDOANDUANService : IGIAIDOANDUANService
{
    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;

    public GIAIDOANDUANService(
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
    public BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request)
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
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELGiaiDoanDuAn>().ExcuteStoredProcedure("sp_DM_GIAIDOANDUAN_GetListPaging", parameters).ToList();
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
    public BaseResponse<MODELGiaiDoanDuAn> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELGiaiDoanDuAn>();
        try
        {
            var result = new MODELGiaiDoanDuAn();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data == null)
                throw new Exception("Không tìm thấy thông tin");
            else
            {
                result = _mapper.Map<MODELGiaiDoanDuAn>(data);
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
    public BaseResponse<PostGiaiDoanDuAnRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostGiaiDoanDuAnRequest>();
        try
        {
            var result = new PostGiaiDoanDuAnRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Find(x => x.Id == request.Id);
            if (data == null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostGiaiDoanDuAnRequest>(data);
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
    public BaseResponse<MODELGiaiDoanDuAn> Insert(PostGiaiDoanDuAnRequest request)
    {
        var response = new BaseResponse<MODELGiaiDoanDuAn>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>()
                .Find(x => x.Ma == request.Ma || x.TenGoi == request.TenGoi);
            if (isExist != null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var add = _mapper.Map<ENTITIES.DBContent.DM_GIAIDOANDUAN>(request);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Add(add);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELGiaiDoanDuAn>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    public BaseResponse<MODELGiaiDoanDuAn> Update(PostGiaiDoanDuAnRequest request)
    {
        var response = new BaseResponse<MODELGiaiDoanDuAn>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>()
                .Find(x => x.Id != request.Id && (x.Ma == request.Ma || x.TenGoi == request.TenGoi));
            if (isExist != null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Find(x => x.Id == request.Id);
            if (update != null)
            {
                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELGiaiDoanDuAn>(update);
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
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Find(x => x.Id == request.Id);
            if (delete != null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Update(delete);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Find(x => x.Id == id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>().Update(delete);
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
    public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iKeHoachMauId", request.KeHoachMauId.HasValue ? request.KeHoachMauId : DBNull.Value)
            };
            var result = _unitOfWork.GetRepository<MODELGiaiDoanDuAn>().ExcuteStoredProcedure("sp_DM_GIAIDOANDUAN_GetAllForCombobox", parameters).ToList();
            response.Data = result.OrderBy(x => x.Sort)
            .Select(x => new MODELCombobox
            {
                Text = x.TenGoi,
                Value = x.Id.ToString(),
            })
            .ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<List<MODELCombobox>> GetAllGiaiDoanNew()
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {

            var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_DM_GIAIDOANDUAN_GetCombo_WithCountCongViec").ToList();
            response.Data = result.ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<MODELGiaiDoanDuAn>> GetAllModelForCombobox(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<List<MODELGiaiDoanDuAn>> response = new BaseResponse<List<MODELGiaiDoanDuAn>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iKeHoachMauId", request.KeHoachMauId.HasValue ? request.KeHoachMauId : DBNull.Value)
            };
            var result = _unitOfWork.GetRepository<MODELGiaiDoanDuAn>().ExcuteStoredProcedure("sp_DM_GIAIDOANDUAN_GetAllForCombobox", parameters).ToList();
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetAllComboBoxNew(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {


            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage)
            };

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetListPaging_Quytrinh", parameters)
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
    #region GetAllGiaiDoan
    public BaseResponse<List<MODELCombobox>> GetAllGiaiDoan()
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DM_GiaiDoanDuAn_Combobox_WithCongViecCount")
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
}