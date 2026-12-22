using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Dtos;
using System.Text.Json;
namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG
{
    namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG
    {
        [RegisterClassAsTransient]
        public class QUANLYTHANHTOANTAMUNGService : IQUANLYTHANHTOANTAMUNGService
        {
            private readonly IUnitOfWork _unitOfWork;
            private readonly IMapper _mapper;
            private readonly IHttpContextAccessor _contextAccessor;
            private readonly IWebHostEnvironment _webHostEnvironment;
            private readonly IConfiguration _configuration;

            public QUANLYTHANHTOANTAMUNGService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment, IConfiguration configuration)
            {
                _unitOfWork = unitOfWork;
                _mapper = mapper;
                _contextAccessor = contextAccessor;
                _webHostEnvironment = webHostEnvironment;
                _configuration = configuration;
            }

            //GET LIST
            public BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse> GetList(GetListQuanLyThanhToanTamUngRequest request)
            {
                var response = new BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse>();
                try
                {
                    SqlParameter iTotalRow = new()
                    {
                        ParameterName = "@oTotalRow",
                        SqlDbType = System.Data.SqlDbType.BigInt,
                        Direction = System.Data.ParameterDirection.Output
                    };

                    SqlParameter iTongTienThanhToan = new SqlParameter()
                    {
                        ParameterName = "@oTongTienThanhToan",
                        SqlDbType = System.Data.SqlDbType.VarChar,
                        Size = 256,
                        Direction = System.Data.ParameterDirection.Output
                    };

                    var parameters = new[]
                    {
                        new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                        new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                        new SqlParameter("@iTextSearch", request.TextSearch),
                        new SqlParameter("@iPageIndex", request.PageIndex),
                        new SqlParameter("@iRowsPerPage", request.RowPerPage),
                        new SqlParameter("@iTrangThaiDuyet", (object?)request.TrangThaiDuyet ?? DBNull.Value),
                        new SqlParameter("@iUsername",_contextAccessor.HttpContext.User.Identity.Name),
                        new SqlParameter("@iIsDuyet",request.IsDuyet),
                        new SqlParameter("@iNguoiYeuCauId",request.NguoiYeuCauId.HasValue ? request.NguoiYeuCauId : Guid.Empty),
                        new SqlParameter("@iDuAnId", request.DuAnId),
                        new SqlParameter("@iTrangThaiThuHoi", request.TrangThaiThuHoi),
                        iTotalRow,
                        iTongTienThanhToan
                    };

                    var result = _unitOfWork.GetRepository<MODELQuanLyThanhToanTamUng>()
                        .ExcuteStoredProcedure("sp_DM_QUANLYTHANHTOANTAMUNG_GetListPaging", parameters)
                        .ToList();

                    var responseData = new MODELQuanLyThanhToanTamUngGetListPagingResponse
                    {
                        PageIndex = request.PageIndex,
                        Data = result,
                        TotalRow = Convert.ToInt32(iTotalRow.Value),
                        TongTienThanhToan = iTongTienThanhToan.Value.ToString()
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
            public BaseResponse<MODELQuanLyThanhToanTamUng> GetById(GetByIdRequest request)
            {
                var response = new BaseResponse<MODELQuanLyThanhToanTamUng>();
                try
                {
                    var result = new MODELQuanLyThanhToanTamUng();
                    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>()
                        .Find(x => x.Id == request.Id && !x.isDeleted);
                    if (data is null)
                    {
                        throw new Exception("Không tìm thấy thông tin");
                    }
                    else
                    {
                        result = _mapper.Map<MODELQuanLyThanhToanTamUng>(data);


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
            public BaseResponse<PostQuanLyThanhToanTamUngRequest> GetByPost(GetByIdRequest request)
            {
                var response = new BaseResponse<PostQuanLyThanhToanTamUngRequest>();
                try
                {
                    var result = new PostQuanLyThanhToanTamUngRequest();
                    string mySetting = _configuration["Config:PhieuTaiChinhTuDong"] ?? bool.FalseString;

                    if (bool.Parse(mySetting))
                    {
                        result = GetByPostTuDong(request);
                    }
                    else
                    {
                        result = GetByPostThuCong(request);
                    }

                    // Lấy ra quy trình xử lý
                    result.IsQuyTrinhTuDong = bool.Parse(mySetting);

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
            public BaseResponse<MODELQuanLyThanhToanTamUng> Insert(PostQuanLyThanhToanTamUngRequest request)
            {
                var response = new BaseResponse<MODELQuanLyThanhToanTamUng>();
                try
                {
                    MODELQuanLyThanhToanTamUng data;
                    string mySetting = _configuration["Config:PhieuTaiChinhTuDong"] ?? bool.FalseString;

                    if (bool.Parse(mySetting))
                    {
                        data = InsertTuDong(request);
                    }
                    else
                    {
                        data = InsertThuCong(request);
                    }

                    response.Data = data;
                }
                catch (Exception ex)
                {
                    response.Error = true;
                    response.Message = ex.Message;
                }

                return response;
            }

            //UPDATE
            public BaseResponse<MODELQuanLyThanhToanTamUng> Update(PostQuanLyThanhToanTamUngRequest request)
            {
                var response = new BaseResponse<MODELQuanLyThanhToanTamUng>();
                try
                {
                    MODELQuanLyThanhToanTamUng data;
                    string mySetting = _configuration["Config:PhieuTaiChinhTuDong"] ?? bool.FalseString;

                    if (bool.Parse(mySetting))
                    {
                        data = UpdateTuDong(request);
                    }
                    else
                    {
                        data = UpdateThuCong(request);
                    }

                    response.Data = data;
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
                        var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == id);
                        if (delete is not null)
                        {
                            delete.isDeleted = true;
                            delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                            delete.NgayXoa = DateTime.Now;

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(delete);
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

            public BaseResponse<bool> CheckIsTraVe(POSTQuanLyThanhToanTamUng_KiemTraTraVeRequest request)
            {
                var response = new BaseResponse<bool>();
                try
                {
                    var userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                    var parameters = new[]
                    {
                        new SqlParameter("@iTamUngId", request.TamUngId),
                        new SqlParameter("@iAssignId", request.AssignId)
                    };
                    var kiemtra = _unitOfWork.GetRepository<MODELQuanLyTamUng>()
                        .ExcuteStoredProcedure("sp_DM_QUANLYTHANHTOANTAMUNG_CheckIsTraVe", parameters)
                        .ToList();

                    if (kiemtra.Any())
                    {
                        response.Data = true;
                    }
                    else
                    {
                        response.Data = false;
                    }
                }
                catch (Exception ex)
                {
                    response.Error = true;
                    response.Message = ex.Message;
                }
                return response;
            }

            //GET LIST TAM UNG CHUA DUOC SU DUNG
            public BaseResponse<GetListPagingResponse> GetListTamUngChuaDuocSuDung(GetListQuanLyTamUngRequest request)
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
                        new SqlParameter("@iUsername",_contextAccessor.HttpContext.User.Identity.Name),
                        iTotalRow
                    };

                    var result = _unitOfWork.GetRepository<MODELQuanLyTamUng>()
                        .ExcuteStoredProcedure("sp_DM_QUANLYTHANHTOANTAMUNG_GetListTamUngPopupDetail", parameters)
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

            private static readonly object _khoaDuyet = new();

            /// <summary>
            /// 14/12/2026 — luồng duyệt 4 bước: duyệt / trả lại nhanh theo Id (bàn duyệt, duyệt hàng loạt) — KHÔNG ghi lại nội dung phiếu
            /// (XetDuyet gọi Update với toàn bộ form). Chỉ quy trình tự động; DuyetTuDong tự kiểm người đang giữ phiếu / «Duyệt thay».
            /// </summary>
            public BaseResponse<string> DuyetNhanh(Guid id, bool duyet, string? lyDo)
            {
                var response = new BaseResponse<string>();
                try
                {
                    if (!bool.Parse(_configuration["Config:PhieuTaiChinhTuDong"] ?? bool.FalseString))
                        throw new Exception("Duyệt nhanh chỉ dùng với quy trình duyệt tự động.");
                    if (id == Guid.Empty) throw new Exception("Không tìm thấy phiếu.");
                    lock (_khoaDuyet)   // 16/12/2026: bấm hai lần / hai người cùng lúc → lần sau đọc lại phiếu, không ghi lịch sử trùng
                        DuyetTuDong(new PostQuanLyThanhToanTamUngRequest { Id = id, IsDuyet = duyet, LyDoTraVe = lyDo ?? "" });
                    response.Data = id.ToString();
                }
                catch (Exception ex)
                {
                    response.Error = true;
                    response.Message = ex.Message;
                }
                return response;
            }

            public BaseResponse<string> XetDuyet(PostQuanLyThanhToanTamUngRequest request)
            {
                var response = new BaseResponse<string>();
                System.Threading.Monitor.Enter(_khoaDuyet);
                try
                {
                    string mySetting = _configuration["Config:PhieuTaiChinhTuDong"] ?? bool.FalseString;

                    if (bool.Parse(mySetting))
                    {
                        request.IsGui = false;
                    }

                    var updateDuLieu = Update(request);
                    if (updateDuLieu.Error)
                    {
                        throw new Exception(updateDuLieu.Message);
                    }

                    if (bool.Parse(mySetting))
                    {
                        DuyetTuDong(request);
                    }
                    else
                    {
                        DuyetThuCong(request.Id);
                    }

                    response.Data = request.Id.ToString();
                }
                catch (Exception ex)
                {
                    response.Error = true;
                    response.Message = ex.Message;
                }
                finally { System.Threading.Monitor.Exit(_khoaDuyet); }

                return response;
            }

            public BaseResponse<List<MODELCombobox>> GetAllComboboxForQuanLyChi(POSTGetAllThanhToanTamUngForComboboxRequest request)
            {
                BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iPhieuChiId", request.PhieuChiId)
                };

                var data = _unitOfWork.GetRepository<MODELGetAllThanhToanTamUngForCombobox>()
                    .ExcuteStoredProcedure("sp_DM_QUANLYTHANHTOANTAMUNG_GetAllComboboxForQuanLyChi", parameters)
                    .ToList();

                response.Data = data.Select(x => new MODELCombobox
                {
                    Text = $"{x.NguoiYeuCau} - {x.NgayTao.ToString("dd/MM/yyyy")} | Còn lại: {x.SoTienConLai.ToString("N0")}",
                    Value = x.Id.ToString(),
                }).OrderBy(x => x.Sort).ToList();
                return response;
            }


            #region QUY TRÌNH THỦ CÔNG
            MODELQuanLyThanhToanTamUng InsertThuCong(PostQuanLyThanhToanTamUngRequest request)
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                var add = _mapper.Map<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>(request);
                add.NguoiDeNghi = _contextAccessor.HttpContext.User.Identity.Name;
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Add(add);

                #region Thêm tài liệu đính kèm

                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYTHANHTOANTAMUNG", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM
                        {
                            Id = attachment.Id,
                            QuanLyThanhToanTamUngId = add.Id,
                            TenTapTin = attachment.TenFile,
                            MoRong = attachment.TenMoRong,
                            KichThuoc = attachment.DoLon.Value,
                            URL = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().Add(tepDinhKem);
                    }
                }

                #endregion

                #region Thông tin khác
                var ThanhPhanIds = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>();
                if (request.ThanhPhanDiCongTacIds is not null)
                {
                    foreach (var t in request.ThanhPhanDiCongTacIds)
                    {
                        var ThanhPhaninsert = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC()
                        {

                            LienKetId = add.Id,
                            NguoiCongTacId = t
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>().Add(ThanhPhaninsert);

                    }
                    _unitOfWork.Commit();

                }
                //if (request.listTamUngChiTiet.Count() > 0)
                //{
                //    foreach (var item in request.listTamUngChiTiet)
                //    {
                //        var data_add_subTask = new DM_QUANLYTHANHTOANTAMUNG_CHITIET();
                //        data_add_subTask.SoLan = item.SoLan;
                //        data_add_subTask.DonGia = item.DonGia;
                //        data_add_subTask.ThanhTien = item.ThanhTien;
                //        data_add_subTask.DonViTinh = item.DonViTinh;
                //        data_add_subTask.GhiChu = item.GhiChu;
                //        data_add_subTask.NoiDung = item.NoiDung;
                //        data_add_subTask.NgaySua = DateTime.Now;
                //        data_add_subTask.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                //        data_add_subTask.QuanLyThanhToanTamUngId = Guid.Parse(add.Id.ToString());
                //        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Add(data_add_subTask);
                //    }
                //}
                //else
                //{
                //    throw new Exception("Vui lòng nhập chi tiết tạm ứng");
                //}
                #endregion

                #region XỬ LÝ LƯU VÀO BẢNG LỊCH SỬ
                // Trường hợp tạo rồi gửi đi luôn
                if (Guid.Parse(currentUserId) != request.NguoiXacNhanId)
                {
                    var taoThongtin = new DM_QUANLYTHANHTOANTAMUNG_LICHSU();
                    taoThongtin.Id = Guid.NewGuid();
                    taoThongtin.QuanLyThanhToanTamUngId = add.Id;
                    taoThongtin.NgayTao = DateTime.Now;
                    taoThongtin.NguoiNhanId = Guid.Parse(currentUserId);
                    taoThongtin.Action = "Tạo";
                    taoThongtin.NguoiThaoTacId = Guid.Parse(currentUserId);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(taoThongtin);

                    var thongtin = new DM_QUANLYTHANHTOANTAMUNG_LICHSU();
                    thongtin.Id = Guid.NewGuid();
                    thongtin.QuanLyThanhToanTamUngId = add.Id;
                    thongtin.NgayTao = DateTime.Now;
                    thongtin.NguoiNhanId = request.NguoiXacNhanId;
                    thongtin.Action = "Gửi";
                    thongtin.NguoiThaoTacId = Guid.Parse(currentUserId);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(thongtin);
                }
                else
                {
                    var taoThongtin = new DM_QUANLYTHANHTOANTAMUNG_LICHSU();
                    taoThongtin.Id = Guid.NewGuid();
                    taoThongtin.QuanLyThanhToanTamUngId = add.Id;
                    taoThongtin.NgayTao = DateTime.Now;
                    taoThongtin.NguoiNhanId = Guid.Parse(currentUserId);
                    taoThongtin.Action = "Tạo";
                    taoThongtin.NguoiThaoTacId = Guid.Parse(currentUserId);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(taoThongtin);
                }
                #endregion

                _unitOfWork.Commit();
                return _mapper.Map<MODELQuanLyThanhToanTamUng>(add);
            }

            MODELQuanLyThanhToanTamUng UpdateThuCong(PostQuanLyThanhToanTamUngRequest request)
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                if (update is not null)
                {
                    var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                    var currentUsername = _contextAccessor.HttpContext.User.Identity.Name;

                    //if (request.listTamUngChiTiet.Count() == 0)
                    //{
                    //    throw new Exception("Vui lòng nhập chi tiết tạm ứng");
                    //}

                    _mapper.Map(request, update);

                    update.NguoiDeNghi = request.NguoiDeNghi;
                    if (!(!request.IsGui.Value && global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoXem(_unitOfWork, currentUsername, "taichinh_hieuchinhhocontroller")))   // 12/12/2026 P0-3: trước currentUsername == "hieutc"
                    {
                        update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        update.NgaySua = DateTime.Now;
                    }

                    if (update.TruongPhongId != null && update.TongGiamDocId != null && update.KeToanId != null)
                    {
                        update.IsDuyet = true;
                    }
                    else
                    {
                        update.IsDuyet = false;
                    }

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(update);

                    #region Thêm tài liệu đính kèm
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().GetAll(x => x.QuanLyThanhToanTamUngId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.URL);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYTHANHTOANTAMUNG", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            QuanLyThanhToanTamUngId = update.Id,
                            TenTapTin = attachment.TenFile,
                            MoRong = attachment.TenMoRong,
                            KichThuoc = attachment.DoLon.Value,
                            URL = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().Add(tepDinhKem);
                    }
                    #endregion

                    #region Thông tin khác
                    var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>();
                    var danhSachHienTai = repo.GetAll(x => x.LienKetId == request.Id).ToList();
                    var danhSachMoi = request.ThanhPhanDiCongTacIds ?? new List<Guid>();
                    foreach (var item in danhSachHienTai)
                    {
                        if (!danhSachMoi.Contains(item.Id))
                        {
                            repo.Delete(item);
                        }
                    }
                    foreach (var id in danhSachMoi)
                    {
                        if (!danhSachHienTai.Any(x => x.Id == id))
                        {
                            var moi = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC
                            {
                                NguoiCongTacId = id,
                                LienKetId = request.Id
                            };
                            repo.Add(moi);
                        }
                    }
                    //so tien tam ung
                    //if (request.listTamUngChiTiet.Count() > 0 || request.listTamUngChiTiet.Count() == 0)
                    //{
                    //    request.SoTienTamUng = 0;

                    //    double sumtongsotientamung = 0;
                    //    foreach (var item in request.listTamUngChiTiet)
                    //    {
                    //        request.SoTienTamUng += item.ThanhTien;

                    //    }
                    //    var ids = request.listTamUngChiTiet
                    //            .Select(c => c.Id)
                    //            .ToList();

                    //    update.SoTienThanhToanTamUng = request.SoTienTamUng;

                    //}
                    ////luu chi tiet tam ung
                    //if (request.listTamUngChiTiet.Count() == 0)
                    //{
                    //    var ListChiTietConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().GetAll(x => x.QuanLyThanhToanTamUngId == update.Id).ToList();
                    //    var ListChiTietConLayId = request.listTamUngChiTiet.Select(x => x.Id).ToList();
                    //    var ListChiTietConCanXoa = ListChiTietConHienTai.Where(X => !ListChiTietConLayId.Contains(X.Id)).ToList();
                    //    if (ListChiTietConCanXoa.Count() > 0)
                    //    {
                    //        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().DeleteRange(ListChiTietConCanXoa);
                    //    }
                    //}
                    //if (request.listTamUngChiTiet.Count() > 0)
                    //{
                    //    var ListChiTietConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().GetAll(x => x.QuanLyThanhToanTamUngId == update.Id).ToList();
                    //    var ListChiTietConLayId = request.listTamUngChiTiet.Select(x => x.Id).ToList();
                    //    var ListChiTietConCanXoa = ListChiTietConHienTai.Where(X => !ListChiTietConLayId.Contains(X.Id)).ToList();
                    //    if (ListChiTietConCanXoa.Count() > 0)
                    //    {
                    //        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().DeleteRange(ListChiTietConCanXoa);
                    //    }
                    //    foreach (var item in request.listTamUngChiTiet)
                    //    {
                    //        var datachild_update = ListChiTietConHienTai.Find(x => x.Id == item.Id);
                    //        if (datachild_update != null)
                    //        {
                    //            datachild_update.SoLan = item.SoLan;
                    //            datachild_update.DonGia = item.DonGia;
                    //            datachild_update.ThanhTien = item.ThanhTien;
                    //            datachild_update.DonViTinh = item.DonViTinh;
                    //            datachild_update.GhiChu = item.GhiChu;
                    //            datachild_update.NoiDung = item.NoiDung;
                    //            datachild_update.NgaySua = DateTime.Now;
                    //            datachild_update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Update(datachild_update);
                    //        }
                    //        else
                    //        {
                    //            //add task nhỏ
                    //            var data_add_subTask = new DM_QUANLYTHANHTOANTAMUNG_CHITIET();
                    //            data_add_subTask.SoLan = item.SoLan;
                    //            data_add_subTask.DonGia = item.DonGia;
                    //            data_add_subTask.ThanhTien = item.ThanhTien;
                    //            data_add_subTask.DonViTinh = item.DonViTinh;
                    //            data_add_subTask.GhiChu = item.GhiChu;
                    //            data_add_subTask.NoiDung = item.NoiDung;
                    //            data_add_subTask.NgaySua = DateTime.Now;
                    //            data_add_subTask.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    //            data_add_subTask.QuanLyThanhToanTamUngId = Guid.Parse(update.Id.ToString());
                    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Add(data_add_subTask);
                    //        }
                    //    }
                    //}
                    #endregion

                    #region XỬ LÝ LƯU VÀO BẢNG LỊCH SỬ
                    if (!(!request.IsGui.Value && global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoXem(_unitOfWork, currentUsername, "taichinh_hieuchinhhocontroller")))   // 12/12/2026 P0-3: trước currentUsername == "hieutc"
                    {
                        if (Guid.Parse(currentUserId) != request.NguoiXacNhanId)
                        {
                            var thongtin = new DM_QUANLYTHANHTOANTAMUNG_LICHSU();
                            thongtin.Id = Guid.NewGuid();
                            thongtin.QuanLyThanhToanTamUngId = update.Id;
                            thongtin.NgayTao = DateTime.Now;
                            thongtin.NguoiNhanId = request.NguoiXacNhanId;
                            thongtin.IsTrangThai = request.IsTrangThai;
                            thongtin.Action = KiemTraGui(request.Id, request.NguoiXacNhanId) == false ? "Trả về" : "Gửi";
                            thongtin.NguoiThaoTacId = Guid.Parse(currentUserId);
                            thongtin.LyDoTraVe = request.LyDoTraVe;
                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(thongtin);
                        }
                    }
                    #endregion

                    _unitOfWork.Commit();

                    return _mapper.Map<MODELQuanLyThanhToanTamUng>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }

            string DuyetThuCong(Guid TamUngId)
            {
                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().First(x => x.UserName == username);
                int diem = 0;
                var duyet = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == TamUngId);
                if (duyet is not null)
                {
                    if (KiemTraKeToan(username))
                    {
                        diem++;
                        duyet.KeToanId = user.Id;
                    }
                    if (username == "ceo")
                    {
                        duyet.TongGiamDocId = user.Id;
                        diem++;
                    }
                    if (LayTenNguoiQuanLyTheoUserName(duyet.NguoiDeNghi) == username)
                    {
                        duyet.TruongPhongId = user.Id;
                        diem++;
                    }
                    else if (diem == 0)
                    {
                        throw new Exception("Tài Khoản này không có quyền duyệt");
                    }

                    duyet.NguoiSua = username;
                    if (duyet.TruongPhongId != null && duyet.TongGiamDocId != null && duyet.KeToanId != null)
                    {
                        duyet.IsDuyet = true;
                    }
                    else
                    {
                        duyet.IsDuyet = false;
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(duyet);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                _unitOfWork.Commit();
                return TamUngId.ToString();
            }

            PostQuanLyThanhToanTamUngRequest GetByPostThuCong(GetByIdRequest request)
            {
                var result = new PostQuanLyThanhToanTamUngRequest();

                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == username);

                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                if (data is null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NguoiXacNhanId = user.Id;
                    result.NguoiDeNghiId = user.Id;
                    result.IsTaiKhoanKeToan = KiemTraKeToan(username);
                    result.TrangThaiThuHoiId = 0;
                }
                else
                {
                    var thanhphancongtac = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>().GetAll(x => x.LienKetId == request.Id).ToList();

                    result = _mapper.Map<PostQuanLyThanhToanTamUngRequest>(data);
                    //result.listTamUngChiTiet = GetListTamUngChiTiet(data.Id);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.ThanhPhanDiCongTacIds = thanhphancongtac
                     .Where(x => x.NguoiCongTacId != Guid.Empty)
                     .Select(x => x.NguoiCongTacId)
                     .ToList();

                    if (LayTenNguoiQuanLyTheoUserName(data.NguoiDeNghi) == username)
                    {
                        if (data.TruongPhongId == Guid.Empty || data.TruongPhongId == null)
                        {
                            result.ChuaDuyet = true;
                        }
                        result.IsNguoiDuyet = true;
                    }
                    if ("ceo" == username)
                    {
                        if (data.TongGiamDocId == Guid.Empty || data.TongGiamDocId == null)
                        {
                            result.ChuaDuyet = true;
                        }
                        result.IsNguoiDuyet = true;
                    }
                    if (KiemTraKeToan(username) == true)
                    {
                        if (data.KeToanId == null || data.KeToanId == Guid.Empty)
                        {
                            result.ChuaDuyet = true;
                        }
                        result.IsNguoiDuyet = true;
                        result.IsTaiKhoanKeToan = true;
                    }

                    if (username == result.NguoiDeNghi)
                    {
                        result.XacNhanNguoiTao = true;
                    }

                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.IsNguoiNhan = KiemTraNguoiNhan(result.Id);
                    result.IsEdit = true;
                    result.LyDoTraVeText = getLyDo(result.Id, result.NguoiXacNhanId);

                    var nguoiTao = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == data.NguoiDeNghi);
                    result.NguoiDeNghiId = nguoiTao.Id;
                }

                return result;
            }
            #endregion

            #region QUY TRÌNH TỰ ĐỘNG
            /// <summary>16/12/2026 — một tạm ứng chỉ hoàn một lần, phải đã duyệt và của chính người hoàn (hoặc kế toán lập hộ); tiền tạm ứng gốc, thừa / thiếu tính ở máy chủ.</summary>
            void KiemVaTinhTien(ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG p, bool kiem)
            {
                var goc = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTAMUNG>().Find(x => x.Id == p.TamUngId && !x.isDeleted);
                if (goc is null)
                {
                    if (kiem) throw new Exception("Không tìm thấy phiếu tạm ứng gốc. Chọn lại phiếu tạm ứng.");
                    return;
                }
                if (kiem)
                {
                    if (!goc.IsDuyet) throw new Exception("Phiếu tạm ứng này chưa duyệt xong nên chưa hoàn ứng được.");
                    if (!string.Equals(goc.NguoiYeuCau, p.NguoiDeNghi, StringComparison.OrdinalIgnoreCase)
                        && !CheckKeToanQuyTrinhTuDong(Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value))) throw new Exception("Phiếu tạm ứng này của người khác — chỉ người đã nhận tạm ứng hoặc kế toán mới lập hoàn ứng.");
                    if (_unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => x.TamUngId == p.TamUngId && x.Id != p.Id && !x.isDeleted).Any())
                        throw new Exception("Phiếu tạm ứng này đã có phiếu hoàn ứng. Mở phiếu đó để sửa thay vì lập thêm.");
                    // 16/12/2026: đã ghi hoá đơn / nộp tiền ở màn «Tạm ứng và thu hồi» thì làm tiếp ở đó, không quyết toán hai nơi (CSDL chưa có thủ tục → như cũ)
                    var daThu = false;
                    try { daThu = _unitOfWork.GetRepository<MODELQuanLyTamUng>().ExcuteStoredProcedure("sp_TC_TamUng_CoThuHoi", new[] { new SqlParameter("@iTamUngId", p.TamUngId) }).ToList().Any(); }
                    catch (Exception ex) when ((ex.InnerException ?? ex).Message.Contains("sp_TC_TamUng_CoThuHoi")) { }
                    if (daThu) throw new Exception("Khoản tạm ứng này đang quyết toán ở màn «Tạm ứng và thu hồi». Mở màn đó để ghi tiếp.");
                }
                var dong = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>()
                    .GetAll(x => x.QuanLyThanhToanTamUngId == p.Id && x.IsDeleted != true).Select(x => x.ThanhTien).ToList();
                var tong = dong.Count > 0 ? dong.Sum(x => (double?)x ?? 0) : 0;
                if (tong < 0) throw new Exception("Tổng tiền các khoản không được âm.");
                var ky = (double?)goc.SoTienTamUng ?? 0;
                p.SoTienTamUngKyTruoc = ky;
                p.SoTienThanhToanTamUng = tong;
                p.SoTienThanhToanTamUngThua = Math.Max(ky - tong, 0);
                p.SoTienThanhToanTamUngDeNghi = Math.Max(tong - ky, 0);
            }

            MODELQuanLyThanhToanTamUng InsertTuDong(PostQuanLyThanhToanTamUngRequest request)
            {
                var existQuyTrinh = KiemTraQuyTrinhXuLy();
                if (existQuyTrinh.Error || !existQuyTrinh.Data)
                {
                    throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                }

                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                var add = _mapper.Map<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>(request);
                add.NguoiDeNghi = _contextAccessor.HttpContext.User.Identity.Name;
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.Level = 0;
                // 16/12/2026: phiếu mới luôn là nháp chưa ai duyệt, chưa chi — không nhận dấu duyệt / đã chi do trình duyệt gửi lên
                add.IsDuyet = false;
                add.TruongPhongId = null;
                add.KeToanId = null;
                add.TongGiamDocId = null;
                add.NguoiXacNhanId = Guid.Parse(currentUserId);
                if (!CheckKeToanQuyTrinhTuDong(Guid.Parse(currentUserId))) add.TrangThaiThuHoiId = 0;
                // 16/12/2026: số tiền tính lại ở máy chủ theo các khoản chi đã lưu, không lấy số do trình duyệt gửi
                KiemVaTinhTien(add, true);
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Add(add);

                #region Thêm tài liệu đính kèm

                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYTHANHTOANTAMUNG", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM
                        {
                            Id = attachment.Id,
                            QuanLyThanhToanTamUngId = add.Id,
                            TenTapTin = attachment.TenFile,
                            MoRong = attachment.TenMoRong,
                            KichThuoc = attachment.DoLon.Value,
                            URL = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().Add(tepDinhKem);
                    }
                }

                #endregion

                #region Thông tin khác
                var ThanhPhanIds = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>();
                if (request.ThanhPhanDiCongTacIds is not null)
                {
                    foreach (var t in request.ThanhPhanDiCongTacIds)
                    {
                        var ThanhPhaninsert = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC()
                        {

                            LienKetId = add.Id,
                            NguoiCongTacId = t
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>().Add(ThanhPhaninsert);

                    }
                    _unitOfWork.Commit();

                }
                //if (request.listTamUngChiTiet.Count() > 0)
                //{
                //    foreach (var item in request.listTamUngChiTiet)
                //    {
                //        var data_add_subTask = new DM_QUANLYTHANHTOANTAMUNG_CHITIET();
                //        data_add_subTask.SoLan = item.SoLan;
                //        data_add_subTask.DonGia = item.DonGia;
                //        data_add_subTask.ThanhTien = item.ThanhTien;
                //        data_add_subTask.DonViTinh = item.DonViTinh;
                //        data_add_subTask.GhiChu = item.GhiChu;
                //        data_add_subTask.NoiDung = item.NoiDung;
                //        data_add_subTask.NgaySua = DateTime.Now;
                //        data_add_subTask.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                //        data_add_subTask.QuanLyThanhToanTamUngId = Guid.Parse(add.Id.ToString());
                //        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Add(data_add_subTask);
                //    }
                //}
                //else
                //{
                //    throw new Exception("Vui lòng nhập chi tiết tạm ứng");
                //}
                #endregion

                #region XỬ LÝ LƯU VÀO BẢNG LỊCH SỬ
                var taoThongtin = new DM_QUANLYTHANHTOANTAMUNG_LICHSU();
                taoThongtin.Id = Guid.NewGuid();
                taoThongtin.QuanLyThanhToanTamUngId = add.Id;
                taoThongtin.NgayTao = DateTime.Now;
                taoThongtin.NguoiNhanId = Guid.Parse(currentUserId);
                taoThongtin.Action = "Tạo";
                taoThongtin.NguoiThaoTacId = Guid.Parse(currentUserId);
                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(taoThongtin);
                #endregion

                _unitOfWork.Commit();

                if (request.IsGui.HasValue && request.IsGui.Value)
                {
                    var ketQuaGui = GuiChoNguoiTiepTheo(new GetByIdRequest { Id = add.Id });
                    if (ketQuaGui.Error)
                    {
                        DeleteList(new DeleteListRequest { Ids = new List<Guid> { add.Id } });
                        throw new Exception(ketQuaGui.Message);
                    }
                }

                return _mapper.Map<MODELQuanLyThanhToanTamUng>(add);
            }

            MODELQuanLyThanhToanTamUng UpdateTuDong(PostQuanLyThanhToanTamUngRequest request)
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                if (update is not null)
                {
                    var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                    var currentUsername = _contextAccessor.HttpContext.User.Identity.Name;

                    //if (request.listTamUngChiTiet.Count() == 0)
                    //{
                    //    throw new Exception("Vui lòng nhập chi tiết tạm ứng");
                    //}

                    // 16/12/2026: người lập, bước, dấu duyệt, trạng thái chi giữ theo CSDL — chỉ kế toán / người được hiệu chỉnh hộ đổi được người giữ phiếu và trạng thái chi
                    var cu = new { update.NguoiDeNghi, update.Level, update.IsDuyet, update.TruongPhongId, update.KeToanId, update.TongGiamDocId, update.NguoiXacNhanId, update.TrangThaiThuHoiId };

                    _mapper.Map(request, update);

                    update.NguoiDeNghi = cu.NguoiDeNghi;
                    update.Level = cu.Level;
                    update.IsDuyet = cu.IsDuyet;
                    update.TruongPhongId = cu.TruongPhongId;
                    update.KeToanId = cu.KeToanId;
                    update.TongGiamDocId = cu.TongGiamDocId;
                    if (!CheckKeToanQuyTrinhTuDong(Guid.Parse(currentUserId))
                        && !global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoXem(_unitOfWork, currentUsername, "taichinh_hieuchinhhocontroller"))
                    {
                        update.NguoiXacNhanId = cu.NguoiXacNhanId;
                        update.TrangThaiThuHoiId = cu.TrangThaiThuHoiId;
                    }
                    // 16/12/2026: số tiền tính lại ở máy chủ theo các khoản chi đã lưu, không lấy số do trình duyệt gửi
                    KiemVaTinhTien(update, request.IsGui == true);

                    // Kế toán có quyền cập nhật luôn trạng thái duyệt của phiếu
                    if (CheckKeToanQuyTrinhTuDong(Guid.Parse(currentUserId)))
                    {
                        var quyTrinhXuLy = _unitOfWork.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                            .GetAll(
                                x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng)
                                && x.IsActived
                                && !x.IsDeleted
                            )
                            .FirstOrDefault();

                        if (quyTrinhXuLy is null)
                        {
                            throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                        }

                        var allThanhVien = _unitOfWork.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                            .GetAll
                            (
                                x => x.QuyTrinhId == quyTrinhXuLy.Id
                                && !x.IsDeleted
                            );

                        if (!(update.TruongPhongId.HasValue && update.TruongPhongId.Value != Guid.Empty) && request.IsTruongPhongDuyet == true)
                        {
                            var nguoiDeNghi = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == update.NguoiDeNghi && !x.IsDeleted);

                            var truongPhongId = allThanhVien
                                    .OrderBy(x => x.Level)
                                    .FirstOrDefault(x => x.VaiTroId == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong) && x.UserId == nguoiDeNghi.Id);

                            if (truongPhongId != null)
                            {
                                update.TruongPhongId = truongPhongId.UserId;
                            }
                            else
                            {
                                var listTruongPhong = allThanhVien
                                    .OrderBy(x => x.Level)
                                    .Where(x => x.VaiTroId == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong));

                                var quanLyId = LayNguoiQuanLyIdTheoUserName(update.NguoiDeNghi);
                                var quanLy = listTruongPhong.FirstOrDefault(x => x.UserId == quanLyId);
                                if (quanLy != null)
                                {
                                    update.TruongPhongId = quanLyId;

                                    var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                    {
                                        Id = Guid.NewGuid(),
                                        QuanLyThanhToanTamUngId = update.Id,
                                        NguoiNhanId = quanLy.Id,
                                        NgayTao = DateTime.Now,
                                        Action = "Gửi",
                                        NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                    };
                                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                                }
                                else
                                {
                                    // Code cũ (lấy ra trưởng phòng đầu tiên trong danh sách):
                                    //truongPhongId = listTruongPhong.FirstOrDefault();
                                    //update.TruongPhongId = truongPhongId.UserId;
                                    //var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                    //{
                                    //    Id = Guid.NewGuid(),
                                    //    QuanLyThanhToanTamUngId = update.Id,
                                    //    NguoiNhanId = truongPhongId.UserId,
                                    //    NgayTao = DateTime.Now,
                                    //    Action = "Gửi",
                                    //    NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                    //};
                                    //_unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);

                                    var taiKhoanMacDinh = LayTaiKhoanTruongPhongMacDinh(quyTrinhXuLy.Id);
                                    var targetTruongPhongId = taiKhoanMacDinh?.Id ?? listTruongPhong.FirstOrDefault()?.UserId;
                                    if (!targetTruongPhongId.HasValue || targetTruongPhongId.Value == Guid.Empty)
                                    {
                                        throw new Exception("Chưa thiết lập người duyệt là Trưởng phòng trong quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                                    }

                                    update.TruongPhongId = targetTruongPhongId.Value;

                                    var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                    {
                                        Id = Guid.NewGuid(),
                                        QuanLyThanhToanTamUngId = update.Id,
                                        NguoiNhanId = targetTruongPhongId.Value,
                                        NgayTao = DateTime.Now,
                                        Action = "Gửi",
                                        NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                    };

                                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                                }
                            }
                        }
                        else if (request.IsTruongPhongDuyet == false)
                        {
                            update.TruongPhongId = null;
                        }

                        if (!(update.TongGiamDocId.HasValue && update.TongGiamDocId.Value != Guid.Empty) && request.IsCEODuyet == true)
                        {
                            var tongGiamDocId = allThanhVien
                                    .OrderBy(x => x.Level)
                                    .FirstOrDefault(x => x.VaiTroId == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO));

                            if (tongGiamDocId == null)
                            {
                                throw new Exception("Chưa thiết lập người duyệt là Tổng Giám Đốc trong quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                            }

                            update.TongGiamDocId = tongGiamDocId.UserId;

                            var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                            {
                                Id = Guid.NewGuid(),
                                QuanLyThanhToanTamUngId = update.Id,
                                NguoiNhanId = tongGiamDocId.UserId,
                                NgayTao = DateTime.Now,
                                Action = "Gửi",
                                NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                            };

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                        }
                        else if (request.IsCEODuyet == false)
                        {
                            update.TongGiamDocId = null;
                        }

                        if (!(update.KeToanId.HasValue && update.KeToanId.Value != Guid.Empty) && request.IsKeToanDuyet == true)
                        {
                            update.KeToanId = Guid.Parse(currentUserId);

                            var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                            {
                                Id = Guid.NewGuid(),
                                QuanLyThanhToanTamUngId = update.Id,
                                NguoiNhanId = Guid.Parse(currentUserId),
                                NgayTao = DateTime.Now,
                                Action = "Gửi",
                                NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                            };

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                        }
                        else if (request.IsKeToanDuyet == false)
                        {
                            update.KeToanId = null;
                        }
                    }

                    if (update.TruongPhongId != null && update.TongGiamDocId != null && update.KeToanId != null)
                    {
                        update.IsDuyet = true;
                    }
                    else
                    {
                        update.IsDuyet = false;
                    }

                    if (!(!request.IsGui.Value && global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoXem(_unitOfWork, currentUsername, "taichinh_hieuchinhhocontroller")))   // 12/12/2026 P0-3: trước currentUsername == "hieutc"
                    {
                        update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        update.NgaySua = DateTime.Now;
                    }

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(update);

                    #region Thêm tài liệu đính kèm
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                    var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().GetAll(x => x.QuanLyThanhToanTamUngId == update.Id
                        && !dinhKemIds.Any(y => y == x.Id)).ToList();
                    foreach (var attachment in ListDinhKemCanXoa)
                    {
                        string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.URL);
                        if (System.IO.File.Exists(fileDelete))
                            MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                    List<MODELTepDinhKem> lstAttachment = new();
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYTHANHTOANTAMUNG", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM tepDinhKem = new()
                        {
                            Id = attachment.Id,
                            QuanLyThanhToanTamUngId = update.Id,
                            TenTapTin = attachment.TenFile,
                            MoRong = attachment.TenMoRong,
                            KichThuoc = attachment.DoLon.Value,
                            URL = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>().Add(tepDinhKem);
                    }
                    #endregion

                    #region Thông tin khác
                    var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>();
                    var danhSachHienTai = repo.GetAll(x => x.LienKetId == request.Id).ToList();
                    var danhSachMoi = request.ThanhPhanDiCongTacIds ?? new List<Guid>();
                    foreach (var item in danhSachHienTai)
                    {
                        if (!danhSachMoi.Contains(item.Id))
                        {
                            repo.Delete(item);
                        }
                    }
                    foreach (var id in danhSachMoi)
                    {
                        if (!danhSachHienTai.Any(x => x.Id == id))
                        {
                            var moi = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC
                            {
                                NguoiCongTacId = id,
                                LienKetId = request.Id
                            };
                            repo.Add(moi);
                        }
                    }
                    //so tien tam ung
                    //if (request.listTamUngChiTiet.Count() > 0 || request.listTamUngChiTiet.Count() == 0)
                    //{
                    //    request.SoTienTamUng = 0;

                    //    double sumtongsotientamung = 0;
                    //    foreach (var item in request.listTamUngChiTiet)
                    //    {
                    //        request.SoTienTamUng += item.ThanhTien;

                    //    }
                    //    var ids = request.listTamUngChiTiet
                    //            .Select(c => c.Id)
                    //            .ToList();

                    //    update.SoTienThanhToanTamUng = request.SoTienTamUng;

                    //}
                    ////luu chi tiet tam ung
                    //if (request.listTamUngChiTiet.Count() == 0)
                    //{
                    //    var ListChiTietConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().GetAll(x => x.QuanLyThanhToanTamUngId == update.Id).ToList();
                    //    var ListChiTietConLayId = request.listTamUngChiTiet.Select(x => x.Id).ToList();
                    //    var ListChiTietConCanXoa = ListChiTietConHienTai.Where(X => !ListChiTietConLayId.Contains(X.Id)).ToList();
                    //    if (ListChiTietConCanXoa.Count() > 0)
                    //    {
                    //        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().DeleteRange(ListChiTietConCanXoa);
                    //    }
                    //}
                    //if (request.listTamUngChiTiet.Count() > 0)
                    //{
                    //    var ListChiTietConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().GetAll(x => x.QuanLyThanhToanTamUngId == update.Id).ToList();
                    //    var ListChiTietConLayId = request.listTamUngChiTiet.Select(x => x.Id).ToList();
                    //    var ListChiTietConCanXoa = ListChiTietConHienTai.Where(X => !ListChiTietConLayId.Contains(X.Id)).ToList();
                    //    if (ListChiTietConCanXoa.Count() > 0)
                    //    {
                    //        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().DeleteRange(ListChiTietConCanXoa);
                    //    }
                    //    foreach (var item in request.listTamUngChiTiet)
                    //    {
                    //        var datachild_update = ListChiTietConHienTai.Find(x => x.Id == item.Id);
                    //        if (datachild_update != null)
                    //        {
                    //            datachild_update.SoLan = item.SoLan;
                    //            datachild_update.DonGia = item.DonGia;
                    //            datachild_update.ThanhTien = item.ThanhTien;
                    //            datachild_update.DonViTinh = item.DonViTinh;
                    //            datachild_update.GhiChu = item.GhiChu;
                    //            datachild_update.NoiDung = item.NoiDung;
                    //            datachild_update.NgaySua = DateTime.Now;
                    //            datachild_update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Update(datachild_update);
                    //        }
                    //        else
                    //        {
                    //            //add task nhỏ
                    //            var data_add_subTask = new DM_QUANLYTHANHTOANTAMUNG_CHITIET();
                    //            data_add_subTask.SoLan = item.SoLan;
                    //            data_add_subTask.DonGia = item.DonGia;
                    //            data_add_subTask.ThanhTien = item.ThanhTien;
                    //            data_add_subTask.DonViTinh = item.DonViTinh;
                    //            data_add_subTask.GhiChu = item.GhiChu;
                    //            data_add_subTask.NoiDung = item.NoiDung;
                    //            data_add_subTask.NgaySua = DateTime.Now;
                    //            data_add_subTask.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    //            data_add_subTask.QuanLyThanhToanTamUngId = Guid.Parse(update.Id.ToString());
                    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().Add(data_add_subTask);
                    //        }
                    //    }
                    //}
                    #endregion

                    _unitOfWork.Commit();

                    if (request.IsGui.HasValue && request.IsGui.Value)
                    {
                        // Nếu kế toán gửi phiếu mà phiếu này chưa được duyệt
                        // thì sẽ tự động đưa phiếu này tới người và level chưa duyệt trong quy trình
                        if (CheckKeToanQuyTrinhTuDong(Guid.Parse(currentUserId)) && !update.IsDuyet)
                        {
                            var quyTrinhXuLy = _unitOfWork.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                                .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng) && x.IsActived && !x.IsDeleted)
                                .FirstOrDefault();

                            if (quyTrinhXuLy is null)
                            {
                                throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                            }

                            var allThanhVien = _unitOfWork.GetRepository<TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                                .GetAll(x => x.QuyTrinhId == quyTrinhXuLy.Id && !x.IsDeleted)
                                .ToList();

                            // Kiểm tra nếu người yêu cầu chính là Trưởng phòng trong quy trình
                            var nguoiDeNghi = _unitOfWork.GetRepository<TAIKHOAN>()
                                .Find(x => x.UserName == update.NguoiDeNghi && !x.IsDeleted);

                            var laTruongPhong = nguoiDeNghi != null && allThanhVien.Any(x =>
                                x.UserId == nguoiDeNghi.Id &&
                                x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong);

                            if (laTruongPhong && (!update.TruongPhongId.HasValue || update.TruongPhongId == Guid.Empty))
                            {
                                update.TruongPhongId = nguoiDeNghi.Id;
                            }

                            if (update.TruongPhongId != null && update.TongGiamDocId != null && update.KeToanId != null)
                            {
                                update.IsDuyet = true;
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(update);
                                _unitOfWork.Commit();
                            }

                            // 1. Xác định vai trò cần duyệt tiếp theo
                            // 14/12/2026: vai trò đầu tiên chưa duyệt theo thứ tự Level của quy trình (Trưởng phòng → Kế toán → CEO duyệt chi)
                            int? targetVaiTroId = global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.VaiTroChuaDuyet(allThanhVien, update.TruongPhongId, update.KeToanId, update.TongGiamDocId);

                            // 2. Tìm thành viên duyệt tương ứng
                            if (targetVaiTroId.HasValue)
                            {
                                var listTarget = allThanhVien
                                    .Where(x => x.VaiTroId == targetVaiTroId.Value)
                                    .OrderBy(x => x.Level)
                                    .ToList();

                                // Code cũ (lấy trưởng phòng đầu tiên nếu không có quản lý trong danh sách):
                                //if (!listTarget.Any())
                                //    throw new Exception("Không tìm thấy người duyệt cho vai trò này trong quy trình.");
                                //Guid targetUserId;
                                //var targetMember = listTarget.First();
                                //if (targetVaiTroId.Value == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong)
                                //{
                                //    var quanLyId = LayNguoiQuanLyIdTheoUserName(update.NguoiDeNghi);
                                //    var quanLy = listTarget.FirstOrDefault(x => x.UserId == quanLyId);
                                //    targetMember = quanLy ?? listTarget.First();
                                //}
                                //targetUserId = targetMember.UserId;
                                //update.Level = targetMember.Level;
                                //update.NguoiXacNhanId = targetUserId;

                                Guid targetUserId;
                                int targetLevel;

                                if (targetVaiTroId.Value == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong)
                                {
                                    var quanLyId = LayNguoiQuanLyIdTheoUserName(update.NguoiDeNghi);
                                    var quanLy = listTarget.FirstOrDefault(x => x.UserId == quanLyId);
                                    if (quanLy != null)
                                    {
                                        targetUserId = quanLy.UserId;
                                        targetLevel = quanLy.Level;
                                    }
                                    else
                                    {
                                        var taiKhoanMacDinh = LayTaiKhoanTruongPhongMacDinh(quyTrinhXuLy.Id);
                                        if (taiKhoanMacDinh == null && !listTarget.Any())
                                            throw new Exception("Không tìm thấy người duyệt cho vai trò này trong quy trình.");

                                        targetUserId = taiKhoanMacDinh?.Id ?? listTarget.First().UserId;
                                        if (listTarget.Any())
                                        {
                                            targetLevel = listTarget.First().Level;
                                        }
                                        else
                                        {
                                            var ceoLevel = allThanhVien
                                                .Where(x => x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO)
                                                .Select(x => (int?)x.Level)
                                                .Min();
                                            targetLevel = ceoLevel.HasValue && ceoLevel.Value > 1 ? ceoLevel.Value - 1 : 2;
                                        }
                                    }
                                }
                                else
                                {
                                    if (!listTarget.Any())
                                        throw new Exception("Không tìm thấy người duyệt cho vai trò này trong quy trình.");

                                    var targetMember = global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.ThanhVienChinh(listTarget);   // 14/12/2026: người chính của bước
                                    targetUserId = targetMember.UserId;
                                    targetLevel = targetMember.Level;
                                }

                                // 3. Gán Level và Người xác nhận tiếp theo
                                update.Level = targetLevel;
                                update.NguoiXacNhanId = targetUserId;
                                update.NgaySua = DateTime.Now;
                                update.NguoiSua = currentUsername;

                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(update);
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                {
                                    Id = Guid.NewGuid(),
                                    QuanLyThanhToanTamUngId = update.Id,
                                    NguoiNhanId = targetUserId,
                                    NgayTao = DateTime.Now,
                                    Action = "Gửi",
                                    NguoiThaoTacId = Guid.Parse(currentUserId)
                                });
                                _unitOfWork.Commit();
                            }
                        }
                        else
                        {
                            var ketQuaGui = GuiChoNguoiTiepTheo(new GetByIdRequest { Id = update.Id });
                            if (ketQuaGui.Error)
                            {
                                // 16/12/2026: trước đây xoá luôn phiếu khi gửi lỗi → mất phiếu cũ của người dùng. Nay giữ phiếu, chỉ báo lỗi.
                                throw new Exception(ketQuaGui.Message);
                            }
                        }
                    }

                    return _mapper.Map<MODELQuanLyThanhToanTamUng>(update);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }

            string DuyetTuDong(PostQuanLyThanhToanTamUngRequest request, int lienTiep = 0)
            {
                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().First(x => x.UserName == username);
                // Duyệt và gửi cho người tiếp theo
                if (request.IsDuyet)
                {
                    var duyet = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);

                    if (duyet is not null)
                    {
                        var levelDau = duyet.Level;   // duyệt liền bước chỉ đi tiếp khi phiếu đã sang bước khác
                        // Chỉ có người đang được Assign mới có thể xử lý phiếu này
                        // 14/12/2026: hoặc người được admin phân công «Duyệt thay» (mọi bước) — ghi vào đúng vai trò của bước đang chờ
                        var duyetThay = false;
                        if (duyet.NguoiXacNhanId != user.Id)
                        {
                            if (duyet.IsDuyet || duyet.Level <= 0 || !(global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.CoDuyetThay(_contextAccessor.HttpContext)
                                || global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.DuocUyQuyen(_unitOfWork, duyet.NguoiXacNhanId, user.Id, "TT")))
                            {
                                throw new Exception("Phiếu đang chờ người khác xử lý — bạn không duyệt được.");
                            }
                            duyetThay = true;
                        }

                        if (duyetThay)
                        {
                            switch (global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.VaiTroTaiLevel(_unitOfWork, (int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng, duyet.Level))
                            {
                                case (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong: duyet.TruongPhongId = user.Id; break;
                                case (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.KeToan: duyet.KeToanId = user.Id; break;
                                case (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO: duyet.TongGiamDocId = user.Id; break;
                                default: throw new Exception("Không xác định được bước đang chờ để duyệt thay.");
                            }
                        }
                        else if (IsDangChoTruongPhongMacDinhDuyet(duyet, user.Id))
                        {
                            duyet.TruongPhongId = user.Id;
                        }
                        else
                        {
                            var thanhPhanThamGia = GetThanhPhanThamGia(duyet.Id, user.Id);
                            if (thanhPhanThamGia != null)
                            {
                                switch (thanhPhanThamGia.VaiTroId)
                                {
                                    case ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong):
                                        duyet.TruongPhongId = user.Id;
                                        break;
                                    case ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.KeToan):
                                        duyet.KeToanId = user.Id;
                                        break;
                                    case ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO):
                                        duyet.TongGiamDocId = user.Id;
                                        break;
                                    default:
                                        // Nếu người duyệt này nằm ngoài vai trò chính
                                        // nhưng nếu trong vai trò có người này là trường phòng
                                        // thì sẽ duyệt cho trường phòng
                                        if (IsTruongPhongInQuyTrinh(user.Id))
                                        {
                                            var taikhoanTruongPhong = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll()
                                                 .First(x => x.UserName == LayTenNguoiQuanLyTheoUserName(duyet.NguoiDeNghi));
                                            if (taikhoanTruongPhong != null && taikhoanTruongPhong.Id == user.Id)
                                            {
                                                duyet.TruongPhongId = user.Id;
                                            }
                                        }
                                        break;
                                }
                            }
                        }

                        duyet.NguoiSua = username;
                        if (duyet.TruongPhongId != null && duyet.TongGiamDocId != null && duyet.KeToanId != null)
                        {
                            duyet.IsDuyet = true;
                        }
                        else
                        {
                            duyet.IsDuyet = false;
                        }

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(duyet);

                        // Gửi cho người tiếp theo
                        var ketQuaGui = GuiChoNguoiTiepTheo(new GetByIdRequest { Id = request.Id });
                        if (ketQuaGui.Error)
                        {
                            throw new Exception(ketQuaGui.Message);
                        }
                        // 14/12/2026 trưa: hạn mức CEO duyệt chi (TC_DUYET_HANMUC, mặc định không có = mọi phiếu đi đủ bước) — phiếu dưới hạn mức
                        // vừa tới bước CEO → người vừa duyệt ghi vào ô CEO (duyệt xong), nhật ký TC_DUYET_HANMUC_LS hiện «Không cần — dưới hạn mức».
                        if (global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.HanMucBoQua(_unitOfWork, "TT", request.Id) != null)
                        {
                            var hm = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                            if (hm != null)
                            {
                                hm.TongGiamDocId = user.Id;
                                hm.IsDuyet = hm.TruongPhongId != null && hm.KeToanId != null;
                                hm.NguoiSua = username;
                                hm.NgaySua = DateTime.Now;
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(hm);
                                _unitOfWork.Commit();
                                var ketQuaHm = GuiChoNguoiTiepTheo(new GetByIdRequest { Id = request.Id });
                                if (ketQuaHm.Error) throw new Exception(ketQuaHm.Message);
                                global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.GhiHanMuc(_unitOfWork, "TT", request.Id, username);
                            }
                        }
                        // 14/12/2026 chiều — duyệt liền bước: bước kế tiếp vẫn do chính người này giữ (hoặc họ được uỷ quyền) → duyệt luôn, ghi lịch sử từng bước
                        if (lienTiep < 5 && global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.DuyetLienTiepBat(_unitOfWork))
                        {
                            var ke = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                            if (ke != null && !ke.IsDuyet && ke.Level > 0 && ke.Level != levelDau && ke.NguoiXacNhanId != null
                                && (ke.NguoiXacNhanId == user.Id || global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.DuocUyQuyen(_unitOfWork, ke.NguoiXacNhanId, user.Id, "TT")))
                            {
                                DuyetTuDong(new PostQuanLyThanhToanTamUngRequest { Id = request.Id, IsDuyet = true, LyDoTraVe = "" }, lienTiep + 1);
                            }
                        }
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                // Trả về người tạo
                else
                {
                    var traVe = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                    if (traVe is not null)
                    {
                        // 14/12/2026: trả lại bắt buộc lý do; chỉ người đang giữ phiếu hoặc người có «Duyệt thay»
                        if (string.IsNullOrWhiteSpace(request.LyDoTraVe))
                            throw new Exception("Vui lòng nhập lý do trả lại.");
                        if (traVe.NguoiXacNhanId != user.Id && !global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.CoDuyetThay(_contextAccessor.HttpContext)
                            && !global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.DuocUyQuyen(_unitOfWork, traVe.NguoiXacNhanId, user.Id, "TT"))
                            throw new Exception("Phiếu đang chờ người khác xử lý — bạn không trả lại được.");
                        if (traVe.IsDuyet || traVe.Level <= 0)
                            throw new Exception("Chỉ trả lại được phiếu đang chờ duyệt.");
                        var nguoiTao = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == traVe.NguoiDeNghi);
                        traVe.NguoiXacNhanId = nguoiTao.Id;
                        traVe.NguoiSua = username;
                        traVe.TruongPhongId = null;
                        traVe.TongGiamDocId = null;
                        traVe.KeToanId = null;
                        traVe.IsDuyet = false;
                        traVe.Level = 0;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(traVe);

                        // Lưu vào bảng lịch sử
                        var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                        {
                            Id = Guid.NewGuid(),
                            QuanLyThanhToanTamUngId = traVe.Id,
                            NguoiNhanId = nguoiTao.Id,
                            NgayTao = DateTime.Now,
                            Action = "Trả về",
                            LyDoTraVe = request.LyDoTraVe,
                            NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                        };

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);

                        _unitOfWork.Commit();
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                return request.Id.ToString();
            }

            PostQuanLyThanhToanTamUngRequest GetByPostTuDong(GetByIdRequest request)
            {
                var result = new PostQuanLyThanhToanTamUngRequest();

                var username = _contextAccessor.HttpContext.User.Identity.Name;
                var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == username);

                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == request.Id);
                if (data is null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NguoiXacNhanId = user.Id;
                    result.NguoiDeNghiId = user.Id;
                    result.IsTaiKhoanKeToan = KiemTraKeToan(username);
                    result.TrangThaiThuHoiId = 0;
                }
                else
                {
                    var thanhphancongtac = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_THANHPHANCONGTAC>().GetAll(x => x.LienKetId == request.Id).ToList();

                    result = _mapper.Map<PostQuanLyThanhToanTamUngRequest>(data);
                    //result.listTamUngChiTiet = GetListTamUngChiTiet(data.Id);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.ThanhPhanDiCongTacIds = thanhphancongtac
                     .Where(x => x.NguoiCongTacId != Guid.Empty)
                     .Select(x => x.NguoiCongTacId)
                     .ToList();

                    var thanhPhanThamGia = GetThanhPhanThamGia(result.Id, user.Id);
                    if (thanhPhanThamGia != null)
                    {
                        result.IsNguoiDuyet = true;
                        // Cùng level sẽ là chưa duyệt
                        // Vì nếu được duyệt thì phiếu sẽ tự động lên level tiếp theo
                        result.ChuaDuyet = thanhPhanThamGia.Level == result.Level && !result.IsDuyet;
                    }
                    else if (IsDangChoTruongPhongMacDinhDuyet(data, user.Id))
                    {
                        result.IsNguoiDuyet = true;
                        result.ChuaDuyet = !result.IsDuyet;
                    }

                    result.IsTaiKhoanKeToan = CheckKeToanQuyTrinhTuDong(user.Id);

                    if (username == result.NguoiDeNghi)
                    {
                        result.XacNhanNguoiTao = true;
                    }

                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.IsNguoiNhan = KiemTraNguoiNhan(result.Id);
                    result.IsEdit = true;
                    result.LyDoTraVeText = getLyDo(result.Id, result.NguoiXacNhanId);

                    var nguoiTao = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == data.NguoiDeNghi);
                    result.NguoiDeNghiId = nguoiTao.Id;
                }

                return result;
            }

            /// <summary>
            /// B1: Lấy quy trình xử lý ở bảng TAICHINH_QUYTRINHXULYPHIEUTAICHINH và phiếu tạm ứng ở bảng DM_QUANLYTAMUNG
            /// B2: Xác định Level tiếp theo. Nếu Level tiếp theo null thì người dùng đã hoàn thành xong phiếu
            /// B3: Gửi cho người tiếp theo:
            /// + Nếu có vai trò là 1 (Trưởng phòng thì sẽ ưu tiên trưởng phòng có trong quy trình của mình. Nếu không có thì sẽ random
            /// + Vai trò khác sẽ random người nhận
            /// </summary>
            public BaseResponse<bool> GuiChoNguoiTiepTheo(GetByIdRequest request)
            {
                var response = new BaseResponse<bool>();
                try
                {
                    // Lấy quy trình xử lý
                    var quyTrinhXuLy = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                        .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng)
                            && x.IsActived
                            && !x.IsDeleted)
                        .FirstOrDefault();

                    if (quyTrinhXuLy is null)
                    {
                        throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                    }

                    // Lấy thông tin phiếu tạm ứng
                    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>()
                        .Find(x => x.Id == request.Id);

                    if (data is null)
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }

                    // Nếu trưởng phòng chưa duyệt thì kiểm tra xem người yêu cầu của phiếu có phải là trưởng phòng không
                    if (data.TruongPhongId == null || data.TruongPhongId == Guid.Empty)
                    {
                        var nguoiDeNghi = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == data.NguoiDeNghi && !x.IsDeleted);

                        var allQuyTrinhXuLy = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                            .GetAll(x => x.QuyTrinhId == quyTrinhXuLy.Id
                            && !x.IsDeleted);

                        var checkTruongPhong = allQuyTrinhXuLy.FirstOrDefault(x => x.UserId == nguoiDeNghi.Id && x.VaiTroId == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong));
                        if (checkTruongPhong != null)
                        {
                            data.Level = checkTruongPhong.Level;
                            data.TruongPhongId = checkTruongPhong.UserId;

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);
                            _unitOfWork.Commit();

                            GuiChoNguoiTiepTheo(request);
                            response.Data = true;
                            return response;
                        }
                    }

                    // Xác định Level người nhận tiếp theo dựa trên quy trình xử lý
                    var LevelTiepTheo = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                        .GetAll(x => x.QuyTrinhId == quyTrinhXuLy.Id
                            && x.Level > data.Level     // Người nhận tiếp theo phải có Level lớn hơn Level hiện tại
                            && !x.IsDeleted)
                        .GroupBy(x => x.Level)          // Nhóm tất cả các bản ghi theo Level
                        .ToList()                       // Xử lý lỗi "The LINQ expression could not be translated"
                        .OrderBy(g => g.Key)            // Sắp xếp các nhóm dựa trên key (chính là Level)
                        .FirstOrDefault();              // Lấy ra nhóm đầu tiên (nhóm có Level nhỏ nhất)

                    if (LevelTiepTheo is not null)
                    {
                        var vaiTroLevelHienTai = LevelTiepTheo.Select(x => x.VaiTroId).FirstOrDefault();
                        var listNguoiNhanTiepTheo = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .GetAll(x => LevelTiepTheo.Select(l => l.UserId).Contains(x.Id) // Lấy những người trong Level tiếp theo
                            && x.IsDeleted == false)
                        .ToList();

                        // Nếu bước tiếp theo là CEO mà trưởng phòng chưa duyệt và quy trình không cấu hình bước Trưởng phòng, đưa về trưởng phòng default (hoặc tramttb) ở level trưởng phòng
                        if (vaiTroLevelHienTai == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO)
                            && (!data.TruongPhongId.HasValue || data.TruongPhongId == Guid.Empty))
                        {
                            var taiKhoanMacDinh = LayTaiKhoanTruongPhongMacDinh(quyTrinhXuLy.Id);
                            if (taiKhoanMacDinh != null)
                            {
                                int levelTruongPhong = LevelTiepTheo.Key > 1 && (LevelTiepTheo.Key - 1) > data.Level
                                    ? LevelTiepTheo.Key - 1
                                    : data.Level;

                                data.NguoiXacNhanId = taiKhoanMacDinh.Id;
                                data.Level = levelTruongPhong;
                                data.NgaySua = DateTime.Now;
                                data.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                                data.IsDuyet = false;

                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);

                                var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                {
                                    Id = Guid.NewGuid(),
                                    QuanLyThanhToanTamUngId = data.Id,
                                    NguoiNhanId = taiKhoanMacDinh.Id,
                                    NgayTao = DateTime.Now,
                                    Action = "Gửi",
                                    NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                };

                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                                _unitOfWork.Commit();
                                response.Data = true;
                                return response;
                            }
                        }

                        if (vaiTroLevelHienTai == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong))
                        {
                            // Nếu trường phòng đã duyệt thì sẽ bỏ qua và gửi cho người tiếp theo
                            if (data.TruongPhongId.HasValue && data.TruongPhongId != Guid.Empty)
                            {
                                // Lưu vào database level hiện tại
                                data.Level = LevelTiepTheo.Key;
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);
                                _unitOfWork.Commit();

                                // Gọi lại hàm gửi cho người tiếp theo
                                // Lúc này do đã commit nên level đã được cập nhật
                                // Và khi gọi lại hàm sẽ lấy được đúng người nhận tiếp theo
                                GuiChoNguoiTiepTheo(request);
                                response.Data = true;
                                return response;
                            }

                            // Ưu tiên gửi cho Người quản lý của mình
                            var usernameQuanLy = LayTenNguoiQuanLyTheoUserName(data.NguoiDeNghi);
                            var quanLy = listNguoiNhanTiepTheo.FirstOrDefault(x => x.UserName == usernameQuanLy);
                            if (quanLy != null)
                            {
                                // Cập nhật người nhận tiếp theo và Level hiện tại của phiếu tạm ứng
                                data.NguoiXacNhanId = quanLy.Id;
                                data.Level = LevelTiepTheo.Key;
                                data.NgaySua = DateTime.Now;
                                data.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                                if (data.TruongPhongId != null && data.TongGiamDocId != null && data.KeToanId != null)
                                {
                                    data.IsDuyet = true;
                                }
                                else
                                {
                                    data.IsDuyet = false;
                                }


                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);

                                // Lưu vào bảng lịch sử
                                var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                {
                                    Id = Guid.NewGuid(),
                                    QuanLyThanhToanTamUngId = data.Id,
                                    NguoiNhanId = quanLy.Id,
                                    NgayTao = DateTime.Now,
                                    Action = "Gửi",
                                    NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                };
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                            }
                            // Nếu trong quy trình không có người quản lý của mình thì kiểm tra trưởng phòng default (lấy first nếu có nhiều), nếu không có thì đưa về tài khoản tramttb
                            else
                            {
                                // Code cũ (Random trưởng phòng trong danh sách):
                                //if (listNguoiNhanTiepTheo.Count == 0)
                                //{
                                //    throw new Exception("Không tìm thấy người nhận tiếp theo trong quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                                //}
                                //var random = new Random();
                                //var index = random.Next(listNguoiNhanTiepTheo.Count);
                                //var nguoiNhanTiepTheo = listNguoiNhanTiepTheo[index];

                                var nguoiNhanTiepTheo = LayTaiKhoanTruongPhongMacDinh(quyTrinhXuLy.Id);
                                if (nguoiNhanTiepTheo == null)
                                {
                                    if (listNguoiNhanTiepTheo.Count == 0)
                                    {
                                        throw new Exception("Không tìm thấy người nhận tiếp theo trong quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                                    }

                                    // 14/12/2026: người chính của bước (cờ «Người chính» ở quy trình), không chọn ngẫu nhiên; không tự duyệt phiếu của mình
                                    nguoiNhanTiepTheo = global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.NguoiChinh(listNguoiNhanTiepTheo, LevelTiepTheo, data.NguoiDeNghi);
                                }

                                // Cập nhật người nhận tiếp theo và Level hiện tại của phiếu tạm ứng
                                data.NguoiXacNhanId = nguoiNhanTiepTheo.Id;
                                data.Level = LevelTiepTheo.Key;
                                data.NgaySua = DateTime.Now;
                                data.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                                if (data.TruongPhongId != null && data.TongGiamDocId != null && data.KeToanId != null)
                                {
                                    data.IsDuyet = true;
                                }
                                else
                                {
                                    data.IsDuyet = false;
                                }

                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);

                                // Lưu vào bảng lịch sử
                                var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                                {
                                    Id = Guid.NewGuid(),
                                    QuanLyThanhToanTamUngId = data.Id,
                                    NguoiNhanId = nguoiNhanTiepTheo.Id,
                                    NgayTao = DateTime.Now,
                                    Action = "Gửi",
                                    NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                                };

                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                            }
                        }
                        // Các vai trò khác
                        else
                        {
                            if (listNguoiNhanTiepTheo.Count == 0)
                            {
                                throw new Exception("Không tìm thấy người nhận tiếp theo trong quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                            }

                            // CEO đã duyệt thì bỏ qua và gửi tiếp
                            if ((vaiTroLevelHienTai == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO)
                                && data.TongGiamDocId.HasValue && data.TongGiamDocId != Guid.Empty)
                                || (vaiTroLevelHienTai == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.KeToan)   // 14/12/2026: Kế toán đã kiểm thì bỏ qua
                                && data.KeToanId.HasValue && data.KeToanId != Guid.Empty))
                            {
                                data.Level = LevelTiepTheo.Key;
                                _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);
                                _unitOfWork.Commit();

                                GuiChoNguoiTiepTheo(request);
                                response.Data = true;
                                return response;
                            }

                            // 14/12/2026: người chính của bước (cờ «Người chính» ở quy trình), không chọn ngẫu nhiên; không tự duyệt phiếu của mình
                            var nguoiNhanTiepTheo = global::REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.DuyetPhieuBuoc.NguoiChinh(listNguoiNhanTiepTheo, LevelTiepTheo, data.NguoiDeNghi);

                            // Cập nhật người nhận tiếp theo và Level hiện tại của phiếu tạm ứng
                            data.NguoiXacNhanId = nguoiNhanTiepTheo.Id;
                            data.Level = LevelTiepTheo.Key;
                            data.NgaySua = DateTime.Now;
                            data.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                            if (data.TruongPhongId != null && data.TongGiamDocId != null && data.KeToanId != null)
                            {
                                data.IsDuyet = true;
                            }
                            else
                            {
                                data.IsDuyet = false;
                            }

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Update(data);

                            // Lưu vào bảng lịch sử
                            var lichSu = new ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU
                            {
                                Id = Guid.NewGuid(),
                                QuanLyThanhToanTamUngId = data.Id,
                                NguoiNhanId = nguoiNhanTiepTheo.Id,
                                NgayTao = DateTime.Now,
                                Action = "Gửi",
                                NguoiThaoTacId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value)
                            };

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>().Add(lichSu);
                        }

                    }
                    else
                    {
                        //throw new Exception("Phiếu tạm ứng đã hoàn thành quy trình xử lý.");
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
            #endregion

            #region HỖ TRỢ LOGIC
            bool KiemTraKeToan(string ten)
            {
                var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.UserName == ten && x.IsDeleted == false).First();
                bool TKkeToan = user.IsTaiKhoanKeToan;
                return TKkeToan;
            }

            string? LayTenNguoiQuanLyTheoUserName(string gt)
            {
                var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().FirstOrDefault(x => x.UserName == gt && x.IsDeleted == false);
                if (taikhoan is null)
                {
                    return string.Empty;
                }
                var NguoiQuanLy = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().FirstOrDefault(x => x.Id == taikhoan.NguoiQuanLyId);
                return NguoiQuanLy?.UserName ?? string.Empty;
            }

            private Guid? LayNguoiQuanLyIdTheoUserName(string gt)
            {
                var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().FirstOrDefault(x => x.UserName == gt && x.IsDeleted == false);
                if (taikhoan is null)
                {
                    return Guid.Empty;
                }
                var NguoiQuanLy = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().FirstOrDefault(x => x.Id == taikhoan.NguoiQuanLyId);
                return NguoiQuanLy?.Id ?? Guid.Empty;
            }

            //CHECK DU LIEU DA DUOC GOI CHUA
            bool KiemTraNguoiNhan(Guid id)
            {
                var nguoinhan = _contextAccessor.HttpContext.User.Identity.Name;
                var nguoinhanid = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == nguoinhan);
                var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => x.Id == id && x.NguoiXacNhanId == nguoinhanid.Id).ToList();
                return true ? result != null && result.Count() != 0 : false;
            }

            //GET NỘI DUNG LÝ DO TRẢ VỀ
            string getLyDo(Guid Id, Guid? NguoiNhanId)
            {
                string lydo = "";
                var thongtin = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>()
                    .GetAll().Where(x => x.QuanLyThanhToanTamUngId == Id && x.NguoiNhanId == NguoiNhanId)
                    .OrderByDescending(x => x.NgayTao).FirstOrDefault();
                if (thongtin is not null)
                {
                    lydo = thongtin.LyDoTraVe;
                }
                return lydo;
            }

            //List<PostThanhToanTamUngChiTietRequest> GetListTamUngChiTiet(Guid Id)
            //{
            //    var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_CHITIET>().GetAll(x => x.QuanLyThanhToanTamUngId == Id).Select(x => new
            //    {
            //        Id = x.Id,
            //        SoLan = x.SoLan,
            //        DonGia = x.DonGia,
            //        ThanhTien = x.ThanhTien,
            //        GhiChu = x.GhiChu,
            //        NoiDung = x.NoiDung,
            //        DonViTinh = x.DonViTinh,

            //    });
            //    //}).OrderByDescending(x => x.NgayTao).ToList();
            //    List<PostThanhToanTamUngChiTietRequest> list = new List<PostThanhToanTamUngChiTietRequest>();
            //    foreach (var item in result)
            //    {
            //        var ctcv = new PostThanhToanTamUngChiTietRequest();
            //        ctcv.Id = item.Id;
            //        ctcv.SoLan = item.SoLan;
            //        ctcv.DonGia = item.DonGia;
            //        ctcv.ThanhTien = item.ThanhTien;
            //        ctcv.GhiChu = item.GhiChu;
            //        ctcv.NoiDung = item.NoiDung;
            //        ctcv.DonViTinh = item.DonViTinh;
            //        list.Add(ctcv);
            //    }
            //    return list;
            //}

            //CHECK DU LIEU DA DUOC GOI CHUA
            bool KiemTraGui(Guid? id, Guid? nguoinhanid)
            {
                var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG_LICHSU>()
                    .GetAll(x => x.QuanLyThanhToanTamUngId == id && x.NguoiThaoTacId == nguoinhanid)
                    .OrderByDescending(x => x.NgayTao)
                    .FirstOrDefault();

                return result != null && result.Action == "Gửi";
            }

            //GET TEP DINH KEM
            List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
            {
                var entities = _unitOfWork
                    .GetRepository<ENTITIES.DBContent.QUANLYTHANHTOANTAMUNG_DINHKEM>()
                    .GetAll(x => x.QuanLyThanhToanTamUngId == Id)
                    .ToList();

                var list = new List<MODELTepDinhKem>();

                foreach (var e in entities)
                {
                    var model = new MODELTepDinhKem
                    {
                        Id = e.Id,
                        TenFile = e.TenTapTin,
                        Url = e.URL,
                        TenTapTinFull = e.TenTapTin + (e.MoRong ?? "")
                    };

                    list.Add(model);
                }

                return list;
            }

            BaseResponse<bool> KiemTraQuyTrinhXuLy()
            {
                var response = new BaseResponse<bool>();
                try
                {
                    var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                        .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng)
                            && x.IsActived
                            && !x.IsDeleted)
                        .ToList();

                    response.Data = checkExist.Any();
                }
                catch (Exception ex)
                {
                    response.Error = true;
                    response.Message = ex.Message;
                }
                return response;
            }

            // Kiểm tra người được Assign hiện tại có phải là vai trò đang kiểm tra hay không?
            MODELQuyTrinhXuLy_ThanhPhanThamGia GetThanhPhanThamGia(Guid TamUngId, Guid UserId)
            {
                var tamUng = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG>().Find(x => x.Id == TamUngId);
                if (tamUng is null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }

                var quyTrinh = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng)
                        && x.IsActived
                        && !x.IsDeleted)
                    .FirstOrDefault();
                if (quyTrinh is null)
                {
                    throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                }

                var thanhPhan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .GetAll(x => x.QuyTrinhId == quyTrinh.Id
                        && x.Level == tamUng.Level
                        && x.UserId == UserId
                        && !x.IsDeleted)
                    .FirstOrDefault();

                return _mapper.Map<MODELQuyTrinhXuLy_ThanhPhanThamGia>(thanhPhan);
            }

            bool IsTruongPhongInQuyTrinh(Guid UserId)
            {
                var quyTrinh = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng) // Loại phiếu thanh toán tạm ứng
                        && x.IsActived
                        && !x.IsDeleted)
                    .FirstOrDefault();
                if (quyTrinh is null)
                {
                    throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                }

                var thanhPhan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .GetAll(x => x.QuyTrinhId == quyTrinh.Id
                        && x.UserId == UserId
                        && !x.IsDeleted)
                    .Any(x => x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong);
                return thanhPhan;
            }

            bool CheckKeToanQuyTrinhTuDong(Guid UserId)
            {
                var quyTrinh = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng)
                        && x.IsActived
                        && !x.IsDeleted)
                    .FirstOrDefault();
                if (quyTrinh is null)
                {
                    throw new Exception("Chưa thiết lập quy trình xử lý. Vui lòng liên hệ quản trị hệ thống để được hỗ trợ.");
                }

                var thanhPhan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .GetAll(x => x.QuyTrinhId == quyTrinh.Id
                        && x.UserId == UserId
                        && !x.IsDeleted)
                    .Any(x => x.VaiTroId == ((int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.KeToan));

                return thanhPhan;
            }

            private ENTITIES.DBContent.TAIKHOAN? LayTaiKhoanTruongPhongMacDinh(Guid quyTrinhId)
            {
                var defaultThanhVien = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .GetAll(x => x.QuyTrinhId == quyTrinhId && !x.IsDeleted && x.IsDefaultTruongPhong && x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong)   // 14/12/2026: chỉ bước Trưởng phòng
                    .OrderBy(x => x.Level)
                    .ThenBy(x => x.NgayTao)
                    .ToList();

                foreach (var thanhVien in defaultThanhVien)
                {
                    var taiKhoanDefault = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .Find(x => x.Id == thanhVien.UserId && !x.IsDeleted && x.IsActived);

                    if (taiKhoanDefault != null)
                    {
                        return taiKhoanDefault;
                    }
                }

                return null;   // 14/12/2026: bỏ viết cứng «tramttb» — người mặc định do admin đánh dấu «Người chính» ở bước Trưởng phòng
            }

            private bool IsDangChoTruongPhongMacDinhDuyet(ENTITIES.DBContent.DM_QUANLYTHANHTOANTAMUNG phieu, Guid userId)
            {
                if (phieu.IsDuyet || phieu.Level <= 0 || phieu.NguoiXacNhanId != userId)
                {
                    return false;
                }

                if (phieu.TruongPhongId.HasValue && phieu.TruongPhongId.Value != Guid.Empty)
                {
                    return false;
                }

                var quyTrinh = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH>()
                    .GetAll(x => x.LoaiPhieuTaiChinhId == ((int)MODELS.COMMON.LoaiPhieuTaiChinh.ThanhToanTamUng)
                        && x.IsActived
                        && !x.IsDeleted)
                    .FirstOrDefault();

                if (quyTrinh is null)
                {
                    return false;
                }

                var allThanhVien = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIum>()
                    .GetAll(x => x.QuyTrinhId == quyTrinh.Id && !x.IsDeleted)
                    .ToList();

                var laTruongPhongStep = allThanhVien.Any(x =>
                    x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong
                    && x.Level == phieu.Level);

                if (!laTruongPhongStep)
                {
                    var hasTruongPhongStep = allThanhVien.Any(x =>
                        x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong);

                    if (hasTruongPhongStep)
                    {
                        return false;
                    }

                    var ceoMinLevel = allThanhVien
                        .Where(x => x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.CEO)
                        .Select(x => (int?)x.Level)
                        .Min();

                    if (ceoMinLevel.HasValue && phieu.Level >= ceoMinLevel.Value)
                    {
                        return false;
                    }
                }

                if (allThanhVien.Any(x => x.UserId == userId && x.IsDefaultTruongPhong && x.VaiTroId == (int)MODELS.COMMON.VaiTroThanhPhanThamGiaPhieuTaiChinh.TruongPhong))
                {
                    return true;
                }

                return false;   // 14/12/2026: bỏ viết cứng «tramttb»
            }
            #endregion
        }
    }
}



