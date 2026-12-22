using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG.CHITIET
{
    [RegisterClassAsTransient]
    public class QUANLYTHANHTOANTAMUNG_CHITIETService : IQUANLYTHANHTOANTAMUNG_CHITIETService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public QUANLYTHANHTOANTAMUNG_CHITIETService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(PostThanhToanTamUngChiTietGetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iThanhToanTamUngId", request.ThanhToanTamUngId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThanhToanTamUngChiTiet>()
                    .ExcuteStoredProcedure("sp_DM_QUANLYTHANHTOANTAMUNG_CHITIET_GetListPaging", parameters)
                    .Select(x =>
                    {
                        x.ListTepDinhKem = GetListTepDinhKem(x.Id);
                        x.IsEdit = true;
                        return x;
                    })
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //INSERT
        public BaseResponse<MODELThanhToanTamUngChiTiet> Insert(PostThanhToanTamUngChiTietRequest request)
        {
            var response = new BaseResponse<MODELThanhToanTamUngChiTiet>();
            try
            {
                var add = _mapper.Map<DM_QUANLYTHANHTOANTAMUNG_CHITIET>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Add(add);

                // TỆP ĐÍNH KÈM
                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QuanLyThanhToanTamUng_ChiTiet", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM
                        {
                            Id = attachment.Id,
                            LienKetId = add.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>().Add(tepDinhKem);
                    }
                }

                var thanhToanTamUng = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == add.QuanLyThanhToanTamUngId);
                if (thanhToanTamUng != null)
                {
                    thanhToanTamUng.SoTienThanhToanTamUng += add.ThanhTien;
                    if (thanhToanTamUng.SoTienThanhToanTamUng > thanhToanTamUng.SoTienTamUngKyTruoc)
                    {
                        var tien = thanhToanTamUng.SoTienThanhToanTamUng - thanhToanTamUng.SoTienTamUngKyTruoc;
                        thanhToanTamUng.SoTienThanhToanTamUngThua = 0;
                        thanhToanTamUng.SoTienThanhToanTamUngDeNghi = tien;
                    }
                    else
                    {
                        var tien = thanhToanTamUng.SoTienTamUngKyTruoc - thanhToanTamUng.SoTienThanhToanTamUng;
                        thanhToanTamUng.SoTienThanhToanTamUngThua = tien;
                        thanhToanTamUng.SoTienThanhToanTamUngDeNghi = 0;
                    }
                    thanhToanTamUng.NgaySua = DateTime.Now;
                    thanhToanTamUng.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Update(thanhToanTamUng);
                }

                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELThanhToanTamUngChiTiet>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELThanhToanTamUngChiTiet> Update(PostThanhToanTamUngChiTietRequest request)
        {
            var response = new BaseResponse<MODELThanhToanTamUngChiTiet>();
            try
            {
                var update = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>()
                    .Find(x => x.Id == request.Id);
                if (update != null)
                {
                    var thanhTienCu = update.ThanhTien;
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Update(update);


                    // TỆP ĐÍNH KÈM
                    var dinhKemIds = JsonConvert.DeserializeObject<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>().GetAll(x => x.LienKetId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QuanLyThanhToanTamUng_ChiTiet", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            LienKetId = update.Id,
                            TenFile = attachment.TenFile,
                            TenMoRong = attachment.TenMoRong,
                            DoLon = attachment.DoLon.Value,
                            Url = attachment.Url
                        };
                        _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>().Add(tepDinhKem);
                    }

                    var thanhToanTamUng = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == update.QuanLyThanhToanTamUngId);
                    if (thanhToanTamUng != null)
                    {
                        thanhToanTamUng.SoTienThanhToanTamUng = thanhToanTamUng.SoTienThanhToanTamUng - thanhTienCu + update.ThanhTien;
                        if (thanhToanTamUng.SoTienThanhToanTamUng > thanhToanTamUng.SoTienTamUngKyTruoc)
                        {
                            var tien = thanhToanTamUng.SoTienThanhToanTamUng - thanhToanTamUng.SoTienTamUngKyTruoc;
                            thanhToanTamUng.SoTienThanhToanTamUngThua = 0;
                            thanhToanTamUng.SoTienThanhToanTamUngDeNghi = tien;
                        }
                        else
                        {
                            var tien = thanhToanTamUng.SoTienTamUngKyTruoc - thanhToanTamUng.SoTienThanhToanTamUng;
                            thanhToanTamUng.SoTienThanhToanTamUngThua = tien;
                            thanhToanTamUng.SoTienThanhToanTamUngDeNghi = 0;
                        }
                        thanhToanTamUng.NgaySua = DateTime.Now;
                        thanhToanTamUng.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Update(thanhToanTamUng);
                    }

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELThanhToanTamUngChiTiet>(update);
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

        //DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.NgayXoa = DateTime.Now;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.IsDeleted = true;
                        _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Update(delete);

                        var thanhToanTamUng = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == delete.QuanLyThanhToanTamUngId);
                        if (thanhToanTamUng != null)
                        {
                            thanhToanTamUng.SoTienThanhToanTamUng -= delete.ThanhTien;
                            if (thanhToanTamUng.SoTienThanhToanTamUng > thanhToanTamUng.SoTienTamUngKyTruoc)
                            {
                                var tien = thanhToanTamUng.SoTienThanhToanTamUng - thanhToanTamUng.SoTienTamUngKyTruoc;
                                thanhToanTamUng.SoTienThanhToanTamUngThua = 0;
                                thanhToanTamUng.SoTienThanhToanTamUngDeNghi = tien;
                            }
                            else
                            {
                                var tien = thanhToanTamUng.SoTienTamUngKyTruoc - thanhToanTamUng.SoTienThanhToanTamUng;
                                thanhToanTamUng.SoTienThanhToanTamUngThua = tien;
                                thanhToanTamUng.SoTienThanhToanTamUngDeNghi = 0;
                            }
                            thanhToanTamUng.NgaySua = DateTime.Now;
                            thanhToanTamUng.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Update(thanhToanTamUng);
                        }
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
        
        // Sao chép dữ liệu từ tạm ứng sang thanh toán tạm ứng
        public BaseResponse<bool> SaoChepChiTietTuTamUng(SaoChepChiTietTuTamUngRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var username = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty;

                // 1. Xóa mềm các chi tiết cũ của phiếu thanh toán tạm ứng này (nếu có)
                var chiTietCu = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>()
                    .GetAll(x => x.QuanLyThanhToanTamUngId == request.ThanhToanTamUngId && !x.IsDeleted)
                    .ToList();

                foreach (var item in chiTietCu)
                {
                    item.IsDeleted = true;
                    item.NgayXoa = DateTime.Now;
                    item.NguoiXoa = username;
                    _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Update(item);
                }

                // 2. Lấy danh sách chi tiết từ phiếu tạm ứng gốc
                var chiTietTamUng = _unitOfWork.GetRepository<DM_QUANLYTAMUNG_CHITIET>()
                    .GetAll(x => x.QuanLyTamUngId == request.TamUngId)
                    .ToList();

                // 3. Sao chép sang chi tiết thanh toán tạm ứng
                double tongTienChiTiet = 0;
                foreach (var item in chiTietTamUng)
                {
                    var chiTietMoi = new DM_QUANLYTHANHTOANTAMUNG_CHITIET
                    {
                        Id = Guid.NewGuid(),
                        QuanLyThanhToanTamUngId = request.ThanhToanTamUngId,
                        DonViTinh = item.DonViTinh,
                        SoLan = item.SoLuong, // Map SoLuong tạm ứng -> SoLan thanh toán
                        DonGia = item.DonGia,
                        ThanhTien = item.ThanhTien,
                        GhiChu = item.GhiChu,
                        NoiDung = item.NoiDung,
                        NgayTao = DateTime.Now,
                        NguoiTao = username,
                        NgaySua = DateTime.Now,
                        NguoiSua = username,
                        IsActived = true,
                        IsDeleted = false
                    };
                    tongTienChiTiet += item.ThanhTien ?? 0;
                    _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Add(chiTietMoi);
                }

                // 4. Cập nhật lại tổng tiền trên phiếu cha (nếu phiếu cha đã có trong DB)
                var thanhToanTamUng = _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>()
                    .Find(x => x.Id == request.ThanhToanTamUngId);

                if (thanhToanTamUng != null)
                {
                    thanhToanTamUng.SoTienThanhToanTamUng = tongTienChiTiet;
                    var soTienTamUngKyTruoc = thanhToanTamUng.SoTienTamUngKyTruoc ?? 0;

                    if (tongTienChiTiet > soTienTamUngKyTruoc)
                    {
                        thanhToanTamUng.SoTienThanhToanTamUngThua = 0;
                        thanhToanTamUng.SoTienThanhToanTamUngDeNghi = tongTienChiTiet - soTienTamUngKyTruoc;
                    }
                    else
                    {
                        thanhToanTamUng.SoTienThanhToanTamUngThua = soTienTamUngKyTruoc - tongTienChiTiet;
                        thanhToanTamUng.SoTienThanhToanTamUngDeNghi = 0;
                    }

                    thanhToanTamUng.NgaySua = DateTime.Now;
                    thanhToanTamUng.NguoiSua = username;
                    _unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().Update(thanhToanTamUng);
                }

                _unitOfWork.Commit();
                response.Data = true;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        #region HÀM HỖ TRỢ
        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>()
                .GetAll(x => x.LienKetId == Id)
                .Select(x => new MODELTepDinhKem
                {
                    Id = x.Id,
                    DoLon = x.DoLon,
                    LienKetId = x.LienKetId,
                    TenFile = x.TenFile,
                    TenMoRong = x.TenMoRong,
                    Url = x.Url,
                    TenTapTinFull = x.TenFile + x.TenMoRong
                }).ToList();
            return result;
        }
        #endregion
    }
}
