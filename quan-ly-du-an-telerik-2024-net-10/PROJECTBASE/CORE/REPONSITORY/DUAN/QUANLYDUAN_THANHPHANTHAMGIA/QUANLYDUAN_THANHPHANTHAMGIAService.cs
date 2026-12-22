using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_THANHPHANTHAMGIA
{
    [RegisterClassAsTransient]
    public class QUANLYDUAN_THANHPHANTHAMGIAService : IQUANLYDUAN_THANHPHANTHAMGIAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public QUANLYDUAN_THANHPHANTHAMGIAService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<GetListPagingResponse> GetListPaging(POSTQuanLyDuAn_ThanhPhanThamGiaGetListPagingRequest request)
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
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuanlyDuAn_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .Select(data => new MODELQuanlyDuAn_ThanhPhanThamGia
                    {
                        Id = data.Id,
                        DuAnId = data.DuAnId,
                        ClientDaiDienDonVi = new MODELCombobox
                        {
                            Value = data.DaiDienDonViId.ToString(),
                            Text = data.DaiDienDonViText
                        },
                        TenDonVi = data.TenDonVi,
                        CachGoi = data.CachGoi,
                        CachGoiText = data.CachGoiText,
                        ClientCachGoi = new MODELCombobox
                        {
                            Value = data.CachGoi.ToString(),
                            Text = data.CachGoiText
                        },
                        HoVaTen = data.HoVaTen,
                        ChucVu = data.ChucVu,
                        SapXep = data.SapXep,
                        IsEdit = true
                    })
                    .ToList();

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

        public BaseResponse<MODELQuanlyDuAn_ThanhPhanThamGia> Insert(POSTQuanLyDuan_ThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELQuanlyDuAn_ThanhPhanThamGia>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIum>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIum>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanlyDuAn_ThanhPhanThamGia>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELQuanlyDuAn_ThanhPhanThamGia> Update(POSTQuanLyDuan_ThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELQuanlyDuAn_ThanhPhanThamGia>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIum>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIum>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuanlyDuAn_ThanhPhanThamGia>(update);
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

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIum>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIum>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<MODELQuanlyDuAn_ThanhPhanThamGia>> GetAllByDuAnId(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELQuanlyDuAn_ThanhPhanThamGia>>();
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
                    new SqlParameter("@iDuAnId", request.Id),
                    new SqlParameter("@iIsExport", true),
                    new SqlParameter("@iTextSearch", ""),
                    new SqlParameter("@iPageIndex", 0),
                    new SqlParameter("@iRowsPerPage", 0),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuanlyDuAn_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_THANHPHANTHAMGIA_GetListPaging", parameters)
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

        public BaseResponse<List<MODELCombobox>> GetAllDaiDienDonViForCombobox()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_THANHPHANTHAMGIA_DAIDIENDONVI>().GetAll().ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = x.Value,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
    }
}
