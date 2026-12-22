using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA
{
    [RegisterClassAsTransient]
    public class BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIAService : IBIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIAService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIAService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<GetListPagingResponse> GetListPaging(POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaGetListPagingRequest request)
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

                var result = _unitOfWork.GetRepository<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>()
                    .ExcuteStoredProcedure("sp_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.IsEdit = true;
                        x.ClientCachGoi = new MODELCombobox
                        {
                            Value = x.CachGoi.ToString(),
                            Text = x.CachGoiText
                        };
                        x.ClientChucVu = new MODELCombobox
                        {
                            Value = x.ChucVuId.ToString(),
                            Text = x.ChucVu
                        };
                        x.ClientDonVi = new MODELCombobox
                        {
                            Value = x.DonViId.ToString(),
                            Text = x.DonVi
                        };

                        return x;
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

        public BaseResponse<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia> Insert(POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia> Update(POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequest request)
        {
            var response = new BaseResponse<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>(update);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIum>().Update(delete);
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
