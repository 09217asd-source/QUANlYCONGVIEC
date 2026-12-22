using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA
{
    [RegisterClassAsTransient]
    public class KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIAService : IKIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIAService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<GetListPagingResponse> GetListPaging(POSTThanhPhanThamGiaGetListPagingRequest request)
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

                var result = _unitOfWork.GetRepository<MODELThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .Select(data => new MODELThanhPhanThamGia
                    {
                        Id = data.Id,
                        DuAnId = data.DuAnId,
                        DaiDienDonVi = data.DaiDienDonVi,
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

        public BaseResponse<MODELThanhPhanThamGia> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELThanhPhanThamGia>();
            try
            {
                var result = new MODELThanhPhanThamGia();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELThanhPhanThamGia>(data);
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

        public BaseResponse<MODELThanhPhanThamGia> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELThanhPhanThamGia>();
            try
            {
                var result = new MODELThanhPhanThamGia();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<MODELThanhPhanThamGia>(data);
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

        public BaseResponse<MODELThanhPhanThamGia> Insert(POSTThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELThanhPhanThamGia>();
            try
            {
                var checkIn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>()
                    .Find(p => !p.IsDeleted && p.DuAnId == request.DuAnId &&
                    (
                        p.DaiDienDonVi.ToLower() == request.DaiDienDonVi.ToLower()
                        || p.TenDonVi.ToLower() == request.TenDonVi.ToLower()
                    ));

                if (checkIn is not null)
                {
                    throw new Exception("Dữ liệu bị trùng lặp, vui lòng nhập lại!!");
                }

                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELThanhPhanThamGia>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELThanhPhanThamGia> Update(POSTThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELThanhPhanThamGia>();
            try
            {
                var checkInUpdate = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>()
                    .Find(p => !p.IsDeleted && p.Id != request.Id && p.DuAnId == request.DuAnId
                    && (
                        p.DaiDienDonVi.ToLower() == request.DaiDienDonVi.ToLower()
                        || p.TenDonVi.ToLower() == request.TenDonVi.ToLower()
                    ));

                if (checkInUpdate is not null)
                {
                    throw new Exception("Dữ liệu cập nhật bị trùng lặp, vui lòng nhập lại!!");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELThanhPhanThamGia>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIum>().Update(delete);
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
    }
}
