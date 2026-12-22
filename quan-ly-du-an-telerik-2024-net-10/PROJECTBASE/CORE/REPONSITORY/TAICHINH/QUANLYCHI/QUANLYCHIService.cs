using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUANLYCHI.Dtos;
using MODELS.TAICHINH.QUANLYCHI.Requests;
using REPONSITORY.TAICHINH.QUANLYCHI;
using System.Text.Json;
using REPONSITORY.THONGKE.THONGKEGIOCONG;


namespace REPONSITORY.DANHMUC
{
    [RegisterClassAsTransient]
    public class QUANLYCHIService : IQUANLYCHIService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public QUANLYCHIService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET TEP DINH KEM
        private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
        {
            var entities = _unitOfWork
                .GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM>()
                .GetAll(x => x.QuanLyChiId == Id)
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

        // Lấy chi tiết chi phí theo STT tăng dần bằng stored procedure.
        private List<PostQuanLyChiChiTietRequest> GetListChiTiet(Guid phieuChiId)
        {
            var parameters = new[]
            {
                new SqlParameter("@PhieuChiId", phieuChiId)
            };

            return _unitOfWork
                .GetRepository<PostQuanLyChiChiTietRequest>()
                .ExcuteStoredProcedure("sp_TAICHINH_QUANLYCHI_GetListChiTiet", parameters)
                .ToList();
        }

        // Lấy định khoản theo STT tăng dần bằng stored procedure.
        private List<PostQuanLyChiDinhKhoanRequest> GetListDinhKhoan(Guid phieuChiId)
        {
            var parameters = new[]
            {
                new SqlParameter("@PhieuChiId", phieuChiId)
            };

            return _unitOfWork
                .GetRepository<PostQuanLyChiDinhKhoanRequest>()
                .ExcuteStoredProcedure("sp_TAICHINH_QUANLYCHI_GetListDinhKhoan", parameters)
                .ToList();
        }

        //GET LIST
        public BaseResponse<MODELQuanLyChiGetListPagingResponse> GetList(PostQuanLyChiGetListPaging request)
        {
            var response = new BaseResponse<MODELQuanLyChiGetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTienChi = new SqlParameter()
                {
                    ParameterName = "@oTongTienChi",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iDuAnId", request.DuAnId),
                    new SqlParameter("@iPhuongThucThanhToan", request.PhuongThucThanhToan),
                    new SqlParameter("@iTuNgay", request.TuNgay),
                    new SqlParameter("@iDenNgay", request.DenNgay),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow, iTongTienChi
                };

                var result = _unitOfWork.GetRepository<MODELQuanLyChi>().ExcuteStoredProcedure("sp_TAICHINH_QUANLYCHI_GetListPaging", parameters).ToList();
                var responseData = new MODELQuanLyChiGetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongTienChi = iTongTienChi.Value.ToString();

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
        public BaseResponse<MODELQuanLyChi> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChi>();
            try
            {
                var result = new MODELQuanLyChi();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == request.Id);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");
                else
                {
                    result = _mapper.Map<MODELQuanLyChi>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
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
        public BaseResponse<PostQuanLyChiRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostQuanLyChiRequest>();
            try
            {
                var result = new PostQuanLyChiRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == request.Id);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.PhuongThucThanhToan = 1;
                    result.LoaiPhieuChiId = 1;
                    result.NgayChungTu = DateTime.Now;
                    result.SoPhieu = string.Format("PC{0}-{1}",
                        DateTime.Now.ToString("yyyy"),
                        (_unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll().Count() + 1).ToString("D4")
                    );
                }
                else
                {
                    result = _mapper.Map<PostQuanLyChiRequest>(data);
                    result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                    result.ListChiTiet = GetListChiTiet(result.Id);
                    result.ListDinhKhoan = GetListDinhKhoan(result.Id);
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
        public BaseResponse<MODELQuanLyChi> Insert(PostQuanLyChiRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChi>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.SoPhieu == request.SoPhieu);
                if (checkExist.Any())
                {
                    throw new Exception("Số phiếu đã tồn tại trong hệ thống");
                }

                var add = _mapper.Map<ENTITIES.DBContent.TAICHINH_QUANLYCHI>(request);
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "admin";
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "admin";
                add.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Add(add);

                // Lưu Chi tiết chi phí
                if (request.ListChiTiet != null && request.ListChiTiet.Any())
                {
                    int stt = 1;
                    foreach (var item in request.ListChiTiet)
                    {
                        var ct = new ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET
                        {
                            Id = Guid.NewGuid(),
                            PhieuChiId = add.Id,
                            STT = item.STT ?? stt++,
                            NoiDungChiPhi = item.NoiDungChiPhi,
                            DonViTinh = item.DonViTinh,
                            KhoiLuong = item.KhoiLuong,
                            DonGia = item.DonGia,
                            SoTien = item.SoTien ?? 0,
                            PhanTramThueVAT = item.PhanTramThueVAT,
                            TienThueVAT = item.TienThueVAT,
                            ThanhTienSauThue = item.ThanhTienSauThue,
                            GhiChu = item.GhiChu,
                            NgayTao = DateTime.Now,
                            NguoiTao = add.NguoiTao,
                            NgaySua = DateTime.Now,
                            NguoiSua = add.NguoiTao,
                            IsDeleted = false
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Add(ct);
                    }
                }

                // Lưu Định khoản kế toán
                if (request.ListDinhKhoan != null && request.ListDinhKhoan.Any())
                {
                    int stt = 1;
                    foreach (var item in request.ListDinhKhoan)
                    {
                        if (item.TaiKhoanNoId != Guid.Empty && item.TaiKhoanCoId != Guid.Empty)
                        {
                            var dk = new ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKHOAN
                            {
                                Id = Guid.NewGuid(),
                                PhieuChiId = add.Id,
                                STT = item.STT > 0 ? item.STT : stt++,
                                TaiKhoanNoId = item.TaiKhoanNoId,
                                TaiKhoanCoId = item.TaiKhoanCoId,
                                SoTien = item.SoTien,
                                DienGiai = item.DienGiai,
                                NgayTao = DateTime.Now,
                                NguoiTao = add.NguoiTao,
                                NgaySua = DateTime.Now,
                                NguoiSua = add.NguoiTao,
                                IsDeleted = false
                            };
                            _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKHOAN>().Add(dk);
                        }
                    }
                }

                #region Thêm tài liệu đính kèm

                if (request.TepDinhKemIDs != null)
                {
                    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

                    List<MODELTepDinhKem> lstAttachment = [];
                    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYCHI", request.FolderUpload);
                    foreach (var attachment in lstAttachment)
                    {
                        var tepDinhKem = new ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM
                        {
                            Id = attachment.Id,
                            QuanLyChiId = add.Id,
                            TenTapTin = attachment.TenFile,
                            MoRong = attachment.TenMoRong,
                            KichThuoc = attachment.DoLon.Value,
                            URL = attachment.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM>().Add(tepDinhKem);
                    }
                }

                #endregion

                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanLyChi>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELQuanLyChi> Update(PostQuanLyChiRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChi>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.SoPhieu == request.SoPhieu && x.Id != request.Id);
                if (checkExist.Any())
                {
                    throw new Exception("Số phiếu đã tồn tại trong hệ thống");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == request.Id);
                if (update != null)
                {
                    if (LaPhieuLuong(update.SoPhieu) && (request.SoPhieu != update.SoPhieu || (request.TongTien ?? 0) != (update.TongTien ?? 0)))
                        throw new Exception($"Phiếu {update.SoPhieu} lập từ bảng lương: không đổi được số phiếu và số tiền. Hãy huỷ chi ở Bảng lương rồi chi lại.");
                    _mapper.Map(request, update);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Update(update);

                    var nguoiXoa = update.NguoiSua;
                    var ngayXoa = DateTime.Now;

                    // Xóa mềm các dòng chi tiết/định khoản hiện tại trước khi thêm danh sách mới.
                    var existingChiTiet = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>()
                        .GetAll(x => x.PhieuChiId == update.Id && !x.IsDeleted)
                        .ToList();
                    foreach (var chiTiet in existingChiTiet)
                    {
                        chiTiet.IsDeleted = true;
                        chiTiet.NgayXoa = ngayXoa;
                        chiTiet.NguoiXoa = nguoiXoa;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Update(chiTiet);
                    }

                    if (request.ListChiTiet != null && request.ListChiTiet.Any())
                    {
                        int stt = 1;
                        foreach (var item in request.ListChiTiet)
                        {
                            var ct = new ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET
                            {
                                Id = Guid.NewGuid(),
                                PhieuChiId = update.Id,
                                STT = item.STT ?? stt++,
                                NoiDungChiPhi = item.NoiDungChiPhi,
                                DonViTinh = item.DonViTinh,
                                KhoiLuong = item.KhoiLuong,
                                DonGia = item.DonGia,
                                SoTien = item.SoTien ?? 0,
                                PhanTramThueVAT = item.PhanTramThueVAT,
                                TienThueVAT = item.TienThueVAT,
                                ThanhTienSauThue = item.ThanhTienSauThue,
                                GhiChu = item.GhiChu,
                                NgayTao = DateTime.Now,
                                NguoiTao = update.NguoiSua,
                                NgaySua = DateTime.Now,
                                NguoiSua = update.NguoiSua,
                                IsDeleted = false
                            };
                            _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Add(ct);
                        }
                    }

                    // Xóa mềm các dòng định khoản hiện tại trước khi thêm danh sách mới.
                    var existingDinhKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKHOAN>()
                        .GetAll(x => x.PhieuChiId == update.Id && !x.IsDeleted)
                        .ToList();
                    foreach (var dinhKhoan in existingDinhKhoan)
                    {
                        dinhKhoan.IsDeleted = true;
                        dinhKhoan.NgayXoa = ngayXoa;
                        dinhKhoan.NguoiXoa = nguoiXoa;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKHOAN>().Update(dinhKhoan);
                    }

                    if (request.ListDinhKhoan != null && request.ListDinhKhoan.Any())
                    {
                        int stt = 1;
                        foreach (var item in request.ListDinhKhoan)
                        {
                            if (item.TaiKhoanNoId != Guid.Empty && item.TaiKhoanCoId != Guid.Empty)
                            {
                                var dk = new ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKHOAN
                                {
                                    Id = Guid.NewGuid(),
                                    PhieuChiId = update.Id,
                                    STT = item.STT > 0 ? item.STT : stt++,
                                    TaiKhoanNoId = item.TaiKhoanNoId,
                                    TaiKhoanCoId = item.TaiKhoanCoId,
                                    SoTien = item.SoTien,
                                    DienGiai = item.DienGiai,
                                    NgayTao = DateTime.Now,
                                    NguoiTao = update.NguoiSua,
                                    NgaySua = DateTime.Now,
                                    NguoiSua = update.NguoiSua,
                                    IsDeleted = false
                                };
                                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKHOAN>().Add(dk);
                            }
                        }
                    }

                    #region Thêm tài liệu đính kèm
                    if (request.TepDinhKemIDs != null)
                    {
                        var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                        var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM>().GetAll(x => x.QuanLyChiId == update.Id
                            && !dinhKemIds.Any(y => y == x.Id)).ToList();
                        foreach (var attachment in ListDinhKemCanXoa)
                        {
                            string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.URL);
                            if (System.IO.File.Exists(fileDelete))
                                MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                        }
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                        List<MODELTepDinhKem> lstAttachment = new();
                        lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYCHI", request.FolderUpload);
                        foreach (var attachment in lstAttachment)
                        {
                            ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM tepDinhKem = new()
                            {
                                Id = attachment.Id,
                                QuanLyChiId = update.Id,
                                TenTapTin = attachment.TenFile,
                                MoRong = attachment.TenMoRong,
                                KichThuoc = attachment.DoLon.Value,
                                URL = attachment.Url
                            };
                            _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_DINHKEM>().Add(tepDinhKem);
                        }
                    }
                    #endregion

                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuanLyChi>(update);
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

        // Phiếu chi lương do Bảng lương quản lý (PL202610-01): xoá ở đây thì bảng lương vẫn ghi đã chi
        private static bool LaPhieuLuong(string? soPhieu) => System.Text.RegularExpressions.Regex.IsMatch(soPhieu ?? "", @"^PL\d{6}-\d{2,}$");

        private static void ChanPhieuLuong(TAICHINH_QUANLYCHI phieu)
        {
            if (!phieu.IsDeleted && LaPhieuLuong(phieu.SoPhieu))
                throw new Exception($"Phiếu {phieu.SoPhieu} lập từ bảng lương. Hãy huỷ chi ở Bảng lương, phiếu sẽ tự huỷ theo.");
        }

        //DELETE
        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    ChanPhieuLuong(delete);
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        ChanPhieuLuong(delete);
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Update(delete);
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

        //GET ALL FOR COMBOBOX
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();

            return response;
        }

        //CHECK DU LIEU DA DUOC GOI CHUA
        public bool KiemTraGui(Guid? id, Guid? nguoinhanid)
        {

            var result = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_LICHSU>().GetAll(x => x.QuanLyChiId == id && x.NguoiThaoTacId == nguoinhanid).OrderByDescending(x => x.NgayTao).FirstOrDefault();
            return true ? result != null && result.Action == "Gửi" : false;
        }

        public BaseResponse<string> Duyet(DeleteListRequest request)
        {
            var username = _contextAccessor.HttpContext.User.Identity.Name;
            var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().First(x => x.UserName == username);
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var duyet = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == id);
                    if (duyet is not null)
                    {
                        duyet.NguoiSua = username;
                        if (duyet.NguoiDuyetId != null)
                        {
                            duyet.IsDuyet = true;
                        }
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Update(duyet);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(",", request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<string> GuiThongTin(QuanLyChiDuyetRequest request)
        {
            var username = _contextAccessor.HttpContext.User.Identity.Name;
            var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().First(x => x.UserName == username);
            var response = new BaseResponse<string>();
            try
            {
                if (request.Id is not null)
                {
                    var duyet = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Find(x => x.Id == request.Id);
                    if (duyet is not null)
                    {
                        if (KiemTraGui(request.Id, request.NguoiNhanId) == true && request.LyDoTraVe == null || request.LyDoTraVe == "")
                        {
                            throw new Exception("Lý do trả về bắt buộc nhập");

                        }
                        #region XỬ LÝ LƯU VÀO BẢNG LỊCH SỬ
                        var thongtin = new TAICHINH_QUANLYCHI_LICHSU();
                        thongtin.Id = Guid.NewGuid();
                        thongtin.QuanLyChiId = duyet.Id;
                        thongtin.NgayTao = DateTime.Now;
                        thongtin.NguoiNhanId = request.NguoiNhanId;
                        thongtin.IsTrangThai = request.IsTrangThai;
                        thongtin.Action = KiemTraGui(request.Id, request.NguoiNhanId) == false ? "Gửi" : "Trả về";
                        thongtin.NguoiThaoTacId = user.Id;
                        thongtin.LyDoTraVe = request.LyDoTraVe;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_LICHSU>().Add(thongtin);
                        #endregion
                        #region XỬ LÝ LOGIC VÀO BẢN CHÍNH
                        duyet.NguoiSua = username;
                        duyet.NgaySua = DateTime.Now;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI>().Update(duyet);
                        #endregion
                    }
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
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

        public BaseResponse<GetListPagingResponse> GetListChiTiet(PostQuanLyChiChiTietGetListRequest request)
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
                new SqlParameter("@iPhieuChiId", request.PhieuChiId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELQuanLyChiChiTiet>().ExcuteStoredProcedure("sp_TAICHINH_QUANLYCHI_CHITIET_GetListPaging", parameters).ToList();
                foreach (var item in result)
                {
                    item.ClientPhuongThucThanhToanAsText = item.ClientPhuongThucThanhToan switch
                    {
                        1 => "Chuyển khoản",
                        2 => "Tiền mặt",
                        _ => ""
                    };
                }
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

        public BaseResponse<MODELQuanLyChiChiTiet> InsertChiTiet(PostQuanLyChiChiTietRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChiChiTiet>();
            try
            {
                var add = _mapper.Map<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanLyChiChiTiet>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELQuanLyChiChiTiet> UpdateChiTiet(PostQuanLyChiChiTietRequest request)
        {
            var response = new BaseResponse<MODELQuanLyChiChiTiet>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Find(x => x.Id == request.Id);
                if (update is not null)
                {
                    _mapper.Map(request, update);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELQuanLyChiChiTiet>(update);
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

        public BaseResponse<string> DeleteListChiTiet(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Find(x => x.Id == id);
                    if (delete is not null)
                    {
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYCHI_CHITIET>().Delete(delete);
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

        // CẢNH BÁO THEO DÕI TRÊN HEADER – mỗi nhóm chỉ lấy khi người dùng có quyền xem chức năng tương ứng.
        // Một nhóm lỗi thì bỏ qua nhóm đó, không làm mất các nhóm còn lại.
        public BaseResponse<List<MODELCanhBaoTheoDoi>> GetCanhBaoTheoDoi(Func<string, bool> duocXem)
        {
            const int soDong = 30, soNgayBienDong = 7, soNgayBaoTruoc = 30;
            var response = new BaseResponse<List<MODELCanhBaoTheoDoi>> { Data = new List<MODELCanhBaoTheoDoi>() };
            var homNay = DateTime.Today;
            var tu = homNay.AddDays(-soNgayBienDong);
            var den = homNay.AddDays(soNgayBaoTruoc);

            void Them(string quyen, Func<MODELCanhBaoTheoDoi> lay)
            {
                if (!duocXem(quyen)) return;
                try
                {
                    var nhom = lay();
                    if (nhom.SoLuong > 0) response.Data.Add(nhom);
                }
                catch (Exception ex)
                {
                    response.Message = string.IsNullOrEmpty(response.Message) ? ex.Message : response.Message + " | " + ex.Message;
                }
            }

            static string TrangThai(bool isDeleted, bool? isDuyet, DateTime? ngaySua) =>
                isDeleted ? "đã xoá" : isDuyet == true ? "đã duyệt" : ngaySua.HasValue ? "vừa sửa" : "mới lập";

            static string Han(DateTime ngay, DateTime homNay) =>
                ngay.Date < homNay ? $"Đã quá hạn {(homNay - ngay.Date).Days} ngày" : ngay.Date == homNay ? "Hết hạn hôm nay" : $"Còn {(ngay.Date - homNay).Days} ngày";

            Them("quanlychicontroller", () =>
            {
                var ds = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>()
                    .GetAll(x => x.NgayTao >= tu || x.NgaySua >= tu || x.NgayXoa >= tu)
                    .OrderByDescending(x => x.NgayXoa ?? x.NgaySua ?? x.NgayTao).Take(soDong)
                    .Select(x => new { x.Id, x.SoPhieu, x.NoiDungChi, x.TongTien, x.NguoiTao, x.NguoiSua, x.NguoiXoa, x.NgayTao, x.NgaySua, x.NgayXoa, x.IsDuyet, x.IsDeleted }).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "CHI", TenGoi = "Chi trong 7 ngày", MucDo = "danger", SoLuong = ds.Count,
                    ChiTiet = ds.Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = x.Id + "|" + (x.NgayXoa ?? x.NgaySua ?? x.NgayTao).Ticks,
                        TieuDe = $"Phiếu chi {x.SoPhieu} {TrangThai(x.IsDeleted, x.IsDuyet, x.NgaySua)}",
                        MoTa = string.Join(" · ", new[] { x.NguoiXoa ?? x.NguoiSua ?? x.NguoiTao, x.NoiDungChi }.Where(s => !string.IsNullOrWhiteSpace(s))),
                        SoTien = x.TongTien,
                        ThoiDiem = x.NgayXoa ?? x.NgaySua ?? x.NgayTao
                    }).ToList()
                };
            });

            Them("quanlythucontroller", () =>
            {
                var ds = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>()
                    .GetAll(x => x.NgayTao >= tu || x.NgaySua >= tu || x.NgayXoa >= tu)
                    .OrderByDescending(x => x.NgayXoa ?? x.NgaySua ?? x.NgayTao).Take(soDong)
                    .Select(x => new { x.Id, x.SoPhieu, x.NoiDungThu, x.TongThu, x.NguoiTao, x.NguoiSua, x.NguoiXoa, x.NgayTao, x.NgaySua, x.NgayXoa, x.IsDuyet, x.IsDeleted }).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "THU", TenGoi = "Thu trong 7 ngày", MucDo = "info", SoLuong = ds.Count,
                    ChiTiet = ds.Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = x.Id + "|" + (x.NgayXoa ?? x.NgaySua ?? x.NgayTao).Ticks,
                        TieuDe = $"Phiếu thu {x.SoPhieu} {TrangThai(x.IsDeleted, x.IsDuyet, x.NgaySua)}",
                        MoTa = string.Join(" · ", new[] { x.NguoiXoa ?? x.NguoiSua ?? x.NguoiTao, x.NoiDungThu }.Where(s => !string.IsNullOrWhiteSpace(s))),
                        SoTien = x.TongThu,
                        ThoiDiem = x.NgayXoa ?? x.NgaySua ?? x.NgayTao
                    }).ToList()
                };
            });

            Them("payrollcontroller", () =>
            {
                // Kỳ lương là tháng trước, hạn chốt ngày 5: chưa tính hoặc chưa chốt thì cảnh báo, quá hạn chuyển đỏ
                const int hanChot = 5;
                var ky = homNay.AddMonths(-1);
                var tatCa = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .GetAll(x => !x.IsDeleted && x.Nam == ky.Year && x.Thang == ky.Month)
                    .Select(x => x.TrangThaiDuyet).ToList();
                var chuaChot = tatCa.Count(x => x < 2);
                var tre = homNay.Day - hanChot;
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "CHOTLUONG", TenGoi = "Đến kỳ chốt lương", MucDo = tre > 0 ? "danger" : "warning", SoLuong = tatCa.Count == 0 || chuaChot > 0 ? 1 : 0,
                    ChiTiet = new List<MODELCanhBaoTheoDoiChiTiet>
                    {
                        new()
                        {
                            Khoa = $"C{ky:yyyyMM}{(tre > 0 ? "T" : "")}",
                            TieuDe = tatCa.Count == 0 ? $"Chưa tính lương tháng {ky.Month}/{ky.Year}" : $"Lương tháng {ky.Month}/{ky.Year}: {chuaChot}/{tatCa.Count} người chưa chốt",
                            MoTa = tre > 0 ? $"Quá hạn chốt {tre} ngày (hạn ngày {hanChot})" : tre == 0 ? "Hôm nay là hạn chốt" : $"Còn {-tre} ngày đến hạn chốt"
                        }
                    }
                };
            });

            Them("payrollcontroller", () =>
            {
                // Đã chốt nhưng chưa chi
                var ky = homNay.AddMonths(-1);
                var ds = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>()
                    .GetAll(x => !x.IsDeleted && x.Nam == ky.Year && x.Thang == ky.Month && x.TrangThaiDuyet == 2)
                    .Select(x => x.TrangThaiDuyet).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "LUONG", TenGoi = "Lương chưa chi", MucDo = "warning", SoLuong = ds.Count == 0 ? 0 : 1,
                    ChiTiet = new List<MODELCanhBaoTheoDoiChiTiet>
                    {
                        new() { Khoa = $"L{ky:yyyyMM}", TieuDe = $"Lương tháng {ky.Month}/{ky.Year}: còn {ds.Count} người chưa chi", MoTa = "Đã chốt, chờ chi" }
                    }
                };
            });

            Them("thongtinnhansucontroller", () =>
            {
                var ds = _unitOfWork.GetRepository<THONGTINNHANSU>()
                    .GetAll(x => !x.IsDeleted && x.IsActived && x.NgayKetThucHopDong != null && x.NgayKetThucHopDong <= den)
                    .OrderBy(x => x.NgayKetThucHopDong).Select(x => new { x.Id, x.MaNhanSu, x.HoTen, x.NgayKetThucHopDong }).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "HOPDONG", TenGoi = "Hợp đồng lao động đến hạn", MucDo = "warning", SoLuong = ds.Count,
                    ChiTiet = ds.Take(soDong).Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = "H" + x.Id, TieuDe = $"{x.HoTen} ({x.MaNhanSu})",
                        MoTa = $"{Han(x.NgayKetThucHopDong!.Value, homNay)}, hết hạn {x.NgayKetThucHopDong:dd/MM/yyyy}"
                    }).ToList()
                };
            });

            Them("quanlyxecontroller", () =>
            {
                var ds = _unitOfWork.GetRepository<DM_QUANLYXE>()
                    .GetAll(x => !x.IsDeleted && x.IsActived && (x.HanDangKiem <= den || x.HanBaoDuong <= den))
                    .Select(x => new { x.Id, x.TenXe, x.BienSoXe, x.HanDangKiem, x.HanBaoDuong }).ToList();
                var ct = ds.SelectMany(x => new[]
                    {
                        (x, Loai: "Đăng kiểm", Ngay: x.HanDangKiem),
                        (x, Loai: "Bảo dưỡng", Ngay: x.HanBaoDuong)
                    })
                    .Where(x => x.Ngay.HasValue && x.Ngay.Value.Date <= den).OrderBy(x => x.Ngay)
                    .Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = x.Loai + x.x.Id, TieuDe = $"{x.x.TenXe} {x.x.BienSoXe}: {x.Loai.ToLower()}",
                        MoTa = $"{Han(x.Ngay!.Value, homNay)}, hạn {x.Ngay:dd/MM/yyyy}"
                    }).ToList();
                return new MODELCanhBaoTheoDoi { Ma = "XE", TenGoi = "Xe đến hạn đăng kiểm, bảo dưỡng", MucDo = "warning", SoLuong = ct.Count, ChiTiet = ct.Take(soDong).ToList() };
            });

            Them("dashboardtaichinhcontroller", () =>
            {
                var ds = LoiNhuanDeCanhBao().DuAn.Where(x => x.MucDo is "LO" or "VUOT" or "DUBAOLO" or "SAPVUOT").ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "LOINHUAN", TenGoi = "Dự án vượt chi, có nguy cơ lỗ", MucDo = ds.Any(x => x.MucDo != "SAPVUOT") ? "danger" : "warning", SoLuong = ds.Count,
                    ChiTiet = ds.Take(soDong).Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = "P" + x.DuAnId + x.MucDo, TieuDe = $"{x.TenDuAn}",
                        MoTa = x.MucDo switch
                        {
                            "LO" => "Chi phí đã vượt giá trị hợp đồng",
                            "VUOT" => $"Đã dùng {x.TyLeNganSach:0.#}% ngân sách",
                            "DUBAOLO" => "Theo tiến độ hiện tại sẽ vượt giá trị hợp đồng",
                            _ => $"Đã dùng {x.TyLeNganSach:0.#}% ngân sách, sắp hết"
                        },
                        SoTien = x.TongChiPhi
                    }).ToList()
                };
            });

            Them("dashboardtaichinhcontroller", () =>
            {
                var ds = LoiNhuanDeCanhBao().DuAn.Where(x => x.PhaiThu > 0 && x.SoNgayQuaHan > 0).OrderByDescending(x => x.PhaiThu).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "CONGNO", TenGoi = "Công nợ phải thu quá hạn", MucDo = "warning", SoLuong = ds.Count,
                    ChiTiet = ds.Take(soDong).Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = "N" + x.DuAnId, TieuDe = $"{x.TenDuAn}", MoTa = $"Quá hạn {x.SoNgayQuaHan} ngày · {x.ChuDauTu}", SoTien = x.PhaiThu
                    }).ToList()
                };
            });

            Them("payrollcontroller", () =>
            {
                // Đã chi lương mà chưa lập phiếu nộp bảo hiểm, hoặc phiếu lương còn chờ duyệt. Chỉ nhắc khi đã dùng phiếu chi lương
                var ky = homNay.AddMonths(-1);
                var ma = $"{ky:yyyyMM}";
                var phieu = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>()
                    .GetAll(x => !x.IsDeleted && x.SoPhieu != null && (x.SoPhieu.StartsWith("PL" + ma + "-") || x.SoPhieu == "BH" + ma || x.SoPhieu == "CTV" + ma))
                    .Select(x => new { x.SoPhieu, x.TongTien, x.IsDuyet }).ToList();
                var ct = phieu.Where(x => x.IsDuyet != true).Select(x => new MODELCanhBaoTheoDoiChiTiet { Khoa = "K" + x.SoPhieu, TieuDe = $"Phiếu {x.SoPhieu} chờ duyệt", MoTa = "Chưa vào sổ kế toán", SoTien = x.TongTien }).ToList();
                if (phieu.Any(x => x.SoPhieu!.StartsWith("PL")) && phieu.All(x => x.SoPhieu != "BH" + ma) && homNay.Day >= 15)
                    ct.Insert(0, new MODELCanhBaoTheoDoiChiTiet { Khoa = "KBH" + ma, TieuDe = $"Chưa lập phiếu nộp bảo hiểm tháng {ky.Month}/{ky.Year}", MoTa = "Mở Bảng lương, mục Kế toán lương" });
                return new MODELCanhBaoTheoDoi { Ma = "KTLUONG", TenGoi = "Kế toán lương", MucDo = "warning", SoLuong = ct.Count, ChiTiet = ct.Take(soDong).ToList() };
            });

            Them("thongtintaisancontroller", () =>
            {
                // Chỉ nhắc việc phải làm: người giữ đã nghỉ, quá hạn xác nhận, đang chờ sửa chữa
                var ds = REPONSITORY.QUANLYTAISAN.ThongTinTaiSanService.TinhGiaTri(_unitOfWork, homNay)
                    .Where(x => x.ChuY.Contains("NGUOINGHI") || x.ChuY.Contains("CHUAXACNHAN") || x.ChuY.Contains("CHOXULY")).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "TAISAN", TenGoi = "Tài sản cần xử lý", MucDo = ds.Any(x => x.ChuY.Contains("NGUOINGHI")) ? "danger" : "warning", SoLuong = ds.Count,
                    ChiTiet = ds.OrderByDescending(x => x.ChuY.Contains("NGUOINGHI")).Take(soDong).Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = "S" + x.Id + x.ChuY[0], TieuDe = $"{x.TenTaiSan} {x.MaTaiSan}".Trim(),
                        MoTa = x.ChuY.Contains("NGUOINGHI") ? $"Người giữ đã nghỉ: {x.NguoiQuanLy}" : x.ChuY.Contains("CHOXULY") ? "Đang chờ xử lý" : $"Chưa xác nhận nhận {x.SoNgayCho} ngày"
                    }).ToList()
                };
            });

            Them("thongkesogiocongtheoduancontroller", () =>
            {
                // Chỉ nhắc hợp đồng còn việc đang làm: hợp đồng đã xong thì không còn xử lý được
                var ds = THONGKESOGIOCONGTHEODUANService.TinhGioCongHopDong(_unitOfWork)
                    .Where(x => x.SoViecDangLam > 0 && (x.MucDo == "VUOT" || x.MucDo == "SAPVUOT")).ToList();
                return new MODELCanhBaoTheoDoi
                {
                    Ma = "GIOCONG", TenGoi = "Hợp đồng vượt giờ công", MucDo = ds.Any(x => x.MucDo == "VUOT") ? "danger" : "warning", SoLuong = ds.Count,
                    ChiTiet = ds.Take(soDong).Select(x => new MODELCanhBaoTheoDoiChiTiet
                    {
                        Khoa = "G" + x.DuAnId + x.MucDo, TieuDe = x.TenDuAn ?? x.MaDuAn ?? "Dự án",
                        MoTa = x.MucDo == "VUOT" ? $"Vượt {x.Vuot:0.#} giờ, đã dùng {x.DaDung:0.#}/{x.HanMuc:0.#} giờ"
                            : $"Đã dùng {x.TyLe:0.#}% quỹ giờ, dự báo {x.DuBao:0.#}/{x.HanMuc:0.#} giờ"
                    }).ToList()
                };
            });

            // Chỉ báo lỗi khi không lấy được nhóm nào
            response.Error = response.Data.Count == 0 && !string.IsNullOrEmpty(response.Message);
            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetAllComboboxNguonChi(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_TAICHINH_NGUONCHI>()
                .GetAll()
                .OrderBy(x => x.Id)
                .Select(x => new MODELCombobox
                {
                    Text = x.TenGoi,
                    Value = x.Id.ToString(),
                })
                .ToList();

            response.Data = data;

            return response;
        }

        #region daskboard

        #endregion
    
        #region CHI PHÍ – LỢI NHUẬN
        public BaseResponse<MODELBaoCaoLoiNhuan> BaoCaoLoiNhuan(BaoCaoLoiNhuanRequest request)
        {
            var response = new BaseResponse<MODELBaoCaoLoiNhuan>();
            try
            {
                var den = (request.DenNgay ?? DateTime.Today).Date;
                var tu = (request.TuNgay ?? new DateTime(den.Year, 1, 1)).Date;
                if (tu > den) throw new Exception("Từ ngày phải trước đến ngày.");
                if (tu < den.AddYears(-5)) throw new Exception("Kỳ báo cáo tối đa 5 năm.");
                response.Data = TinhLoiNhuan(_unitOfWork, tu, den, request.Nguon);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Ngân sách còn lại của dự án, hiện khi lập phiếu chi
        public BaseResponse<MODELNganSachDuAn> NganSachDuAn(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELNganSachDuAn>();
            try
            {
                var id = request.Id ?? Guid.Empty;
                var phieu = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>()
                    .GetAll(x => !x.IsDeleted && x.DuAnId == id && (x.LoaiPhieuChiId == null || x.LoaiPhieuChiId != 2))
                    .Select(x => new { x.TongTien, x.IsDuyet }).ToList();
                var nganSach = NganSachTheoDuAn(_unitOfWork, _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => x.Id == id)
                    .Select(x => new { x.Id, x.TongDuToan }).ToList().ToDictionary(x => x.Id, x => x.TongDuToan));
                response.Data = new MODELNganSachDuAn
                {
                    NganSach = nganSach.GetValueOrDefault(id),
                    DaChi = MoiKhoanChi(_unitOfWork, id).Where(x => x.Tinh).Sum(x => x.SoTien),
                    ChoDuyet = phieu.Where(x => x.IsDuyet != true).Sum(x => x.TongTien ?? 0),
                    NhanCong = LoiNhuanDeCanhBao().DuAn.FirstOrDefault(x => x.DuAnId == id)?.NhanCong ?? 0
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Cảnh báo header được gọi thường xuyên: giữ kết quả 10 phút
        private static Tuple<DateTime, MODELBaoCaoLoiNhuan>? _loiNhuanTam;

        private MODELBaoCaoLoiNhuan LoiNhuanDeCanhBao()
        {
            var tam = _loiNhuanTam;
            if (tam == null || tam.Item1 < DateTime.Now.AddMinutes(-10))
                _loiNhuanTam = tam = Tuple.Create(DateTime.Now, TinhLoiNhuan(_unitOfWork, new DateTime(DateTime.Today.Year, 1, 1), DateTime.Today, null));
            return tam.Item2;
        }

        // Ngân sách = kế hoạch chi phí đã duyệt mới nhất, chưa có thì lấy tổng dự toán
        private static Dictionary<Guid, decimal> NganSachTheoDuAn(IUnitOfWork unitOfWork, Dictionary<Guid, double?> duToan)
        {
            var keHoach = unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                .GetAll(x => !x.IsDeleted && x.TrangThai == 2)
                .Select(x => new { x.DuAnId, x.PhienBan, x.NgayDuyet, x.TongChiPhiKeHoach }).ToList()
                .GroupBy(x => x.DuAnId)
                .ToDictionary(g => g.Key, g => (decimal)g.OrderByDescending(x => x.PhienBan).ThenByDescending(x => x.NgayDuyet).First().TongChiPhiKeHoach);
            return duToan.ToDictionary(x => x.Key, x => keHoach.TryGetValue(x.Key, out var kh) && kh > 0 ? kh : (decimal)(x.Value ?? 0));
        }

        internal static string KhongDau(string? s) =>
            new string((s ?? "").Normalize(System.Text.NormalizationForm.FormD)
                .Where(ch => System.Globalization.CharUnicodeInfo.GetUnicodeCategory(ch) != System.Globalization.UnicodeCategory.NonSpacingMark).ToArray())
                .Replace('đ', 'd').Replace('Đ', 'D').ToLowerInvariant();

        /* Mọi khoản chi của hệ thống, mỗi dòng nói rõ tính hay không và vì sao. Thứ tự xét: phiếu chi, đề nghị thanh toán, tạm ứng, hoàn ứng, tự chi,
           chi thực tế theo kế hoạch, ghi nhận chi phí dự án. Dòng sau trùng số tiền, cùng dự án, lệch không quá 62 ngày với dòng trước thì coi là một khoản. */
        internal static List<MODELChiDong> MoiKhoanChi(IUnitOfWork unitOfWork, Guid? chiDuAn)
        {
            var pl = unitOfWork.GetRepository<DM_PHANLOAITHUCHI>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var hm = unitOfWork.GetRepository<DM_LOAICHIPHI>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var kq = new List<MODELChiDong>();
            // Sổ để so trùng: mỗi dòng chỉ khớp một lần
            var so = new Dictionary<Guid, List<(decimal Tien, DateTime Ngay, string Ten)>>();
            void GhiSo(MODELChiDong d) { if (!so.TryGetValue(d.DuAnId, out var l)) so[d.DuAnId] = l = new(); l.Add((d.SoTien, d.Ngay ?? DateTime.MinValue, (d.Nguon + " " + d.So).Trim())); }
            string? Trung(Guid duAnId, decimal tien, DateTime ngay)
            {
                if (tien == 0 || !so.TryGetValue(duAnId, out var l)) return null;
                var i = l.Select((x, k) => (x, k)).Where(v => Math.Abs(v.x.Tien - tien) <= 1 && Math.Abs((v.x.Ngay - ngay).TotalDays) <= 62).OrderBy(v => Math.Abs((v.x.Ngay - ngay).TotalDays)).Select(v => (int?)v.k).FirstOrDefault();
                if (i == null) return null;
                var ten = l[i.Value].Ten; l.RemoveAt(i.Value); return ten;
            }
            bool Lay(Guid id) => chiDuAn == null || id == chiDuAn;

            foreach (var x in unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && (chiDuAn == null || x.DuAnId == chiDuAn)).Select(x => new { x.DuAnId, x.SoPhieu, x.NgayChungTu, x.NgayTao, x.NoiDungChi, x.LyDo, x.TongTien, x.IsDuyet, x.LoaiPhieuChiId, x.PhanLoaiThuChiId, x.HangMucChiPhiId }).ToList())
            {
                var hmTen = x.HangMucChiPhiId.HasValue ? hm.GetValueOrDefault(x.HangMucChiPhiId.Value) : null; var plTen = x.PhanLoaiThuChiId.HasValue ? pl.GetValueOrDefault(x.PhanLoaiThuChiId.Value) : null;
                // Thù lao cộng tác viên (CTV) không nằm trong bảng lương nên vẫn là chi phí
                var luong = LaPhieuLuong(x.SoPhieu) || !System.Text.RegularExpressions.Regex.IsMatch(x.SoPhieu ?? "", @"^CTV\d{6}$") && System.Text.RegularExpressions.Regex.IsMatch(KhongDau(hmTen + " " + plTen), @"\b(tien|chi|tra|thanh toan|quy) luong\b|^\s*luong\b");
                var d = new MODELChiDong { DuAnId = x.DuAnId, Nguon = "Phiếu chi", So = x.SoPhieu, Ngay = x.NgayChungTu ?? x.NgayTao, NoiDung = string.IsNullOrWhiteSpace(x.NoiDungChi) ? x.LyDo : x.NoiDungChi, Nhom = hmTen ?? plTen ?? "Chưa phân loại", SoTien = x.TongTien ?? 0, Loai = x.LoaiPhieuChiId ?? 1 };
                d.Tinh = x.IsDuyet == true && x.LoaiPhieuChiId != 2 && !luong;
                d.LyDo = x.IsDuyet != true ? "phiếu chưa duyệt" : x.LoaiPhieuChiId == 2 ? "tạm ứng, chờ quyết toán mới là chi phí" : luong ? "chi lương, đã nằm trong nhân công quy đổi" : x.LoaiPhieuChiId == 3 ? "quyết toán tạm ứng" : "phiếu chi đã duyệt";
                kq.Add(d); if (!luong) GhiSo(d);
            }
            var coUng = kq.Where(x => x.Loai is 2 or 3).Select(x => x.DuAnId).ToHashSet();
            void Them(Guid duAnId, string nguon, string? soCt, DateTime? ngay, string? noiDung, string? nhom, decimal tien, string? chua)
            {
                var d = new MODELChiDong { DuAnId = duAnId, Nguon = nguon, So = soCt, Ngay = ngay, NoiDung = noiDung, Nhom = nhom, SoTien = tien };
                var trung = chua == null ? Trung(duAnId, tien, ngay ?? DateTime.MinValue) : null;
                d.Tinh = chua == null && trung == null; d.LyDo = chua ?? (trung != null ? "đã có " + trung + " cùng số tiền" : "đã chi, chưa thấy phiếu chi cùng số tiền");
                kq.Add(d); if (d.Tinh) GhiSo(d);
            }
            foreach (var x in unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().GetAll(x => !x.isDeleted).Select(x => new { x.DuAnId, x.NgayDeNghi, x.NgayTao, x.LyDo, x.SoTienThanhToan, x.TrangThaiChiId }).ToList().Where(x => Lay(x.DuAnId ?? Guid.Empty)).OrderBy(x => x.NgayTao))
                Them(x.DuAnId ?? Guid.Empty, "Đề nghị thanh toán", null, x.NgayDeNghi ?? x.NgayTao, x.LyDo, null, (decimal)(x.SoTienThanhToan ?? 0), x.TrangThaiChiId != 1 ? "chưa chi" : null);
            foreach (var x in unitOfWork.GetRepository<DM_QUANLYTAMUNG>().GetAll(x => !x.isDeleted).Select(x => new { x.DuAnId, x.SoTamUng, x.NgayTamUng, x.NgayTao, x.LyDo, x.SoTienTamUng, x.TrangThaiChiId, x.IsTamUngLuong }).ToList().Where(x => Lay(x.DuAnId)).OrderBy(x => x.NgayTao))
                Them(x.DuAnId, "Tạm ứng", x.SoTamUng, x.NgayTamUng ?? x.NgayTao, x.LyDo, null, (decimal)(x.SoTienTamUng ?? 0), x.IsTamUngLuong == true ? "tạm ứng lương, đã nằm trong nhân công" : x.TrangThaiChiId != 1 ? "chưa chi" : coUng.Contains(x.DuAnId) ? "dự án theo dõi ứng bằng phiếu chi, tính khi quyết toán" : null);
            foreach (var x in unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => !x.isDeleted).Select(x => new { x.DuAnId, x.NgayThanhToanTamUng, x.NgayTao, x.SoTienThanhToanTamUngDeNghi, x.SoTienThanhToanTamUngThua, x.TrangThaiThuHoiId }).ToList().Where(x => Lay(x.DuAnId ?? Guid.Empty)).OrderBy(x => x.NgayTao))
                Them(x.DuAnId ?? Guid.Empty, "Hoàn ứng", null, x.NgayThanhToanTamUng ?? x.NgayTao, "Chi thêm trừ phần hoàn lại khi quyết toán ứng", null, (decimal)((x.SoTienThanhToanTamUngDeNghi ?? 0) - (x.SoTienThanhToanTamUngThua ?? 0)), x.TrangThaiThuHoiId != 1 ? "chưa quyết toán" : coUng.Contains(x.DuAnId ?? Guid.Empty) ? "dự án theo dõi ứng bằng phiếu chi, tính khi quyết toán" : null);
            foreach (var x in unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().GetAll(x => !x.IsDeleted && (chiDuAn == null || x.DuAnId == chiDuAn)).ToList().OrderBy(x => x.NgayChi))
                Them(x.DuAnId, "Tự chi", null, x.NgayChi, x.NoiDungChi, null, (decimal)x.SoTien, null);
            var keHoach = unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().GetAll(x => !x.IsDeleted && (chiDuAn == null || x.DuAnId == chiDuAn)).Select(x => new { x.Id, x.DuAnId }).ToList().GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First().DuAnId);
            foreach (var x in unitOfWork.GetRepository<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>().GetAll(x => x.KeHoachId != null).ToList().Where(x => keHoach.ContainsKey(x.KeHoachId!.Value)).OrderBy(x => x.NgayChi))
                Them(keHoach[x.KeHoachId!.Value], "Chi thực tế theo kế hoạch", null, x.NgayChi, x.NoiDungChi, x.TenNhomViec, (decimal)(x.ThanhTienThucTe ?? 0), x.TrangThaiId != 1 ? "chưa duyệt chi" : null);
            foreach (var x in unitOfWork.GetRepository<DUAN_CAYDUAN_CHIPHI>().GetAll(x => !x.IsDeleted && (chiDuAn == null || x.DuAnId == chiDuAn)).ToList().OrderBy(x => x.NgayTao))
                Them(x.DuAnId, "Ghi nhận chi phí dự án", null, x.NgayTao, x.GhiChu, hm.GetValueOrDefault(x.LoaiChiPhiId), (decimal)x.ThanhTien, null);
            return kq;
        }

        /// <param name="ct">Truyền vào thì ghi lại từng dòng nhân công của dự án đó để chứng minh cách tính</param>
        public static MODELBaoCaoLoiNhuan TinhLoiNhuan(IUnitOfWork unitOfWork, DateTime tu, DateTime den, string? nguon, MODELChiPhiDuAn? ct = null)
        {
            var kq = new MODELBaoCaoLoiNhuan { TuNgay = tu, DenNgay = den };
            var homNay = DateTime.Today;
            var truocDen = tu.AddDays(-1);
            var truocTu = truocDen.AddDays(-(den - tu).Days);
            bool TrongKy(DateTime d) => d.Date >= tu && d.Date <= den;
            bool KyTruoc(DateTime d) => d.Date >= truocTu && d.Date <= truocDen;

            // ----- Thu
            var thu = unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted && x.IsDuyet == true)
                .Select(x => new { x.DuAnId, x.NgayChungTu, x.NgayTao, x.TongThu }).ToList()
                .Select(x => (x.DuAnId, Ngay: x.NgayChungTu ?? x.NgayTao, Tien: x.TongThu ?? 0)).ToList();

            // ----- Chi theo phiếu chi: tạm ứng (2) chưa phải chi phí cho tới khi quyết toán; phiếu chi lương đã nằm trong quỹ lương
            var tenNhom = unitOfWork.GetRepository<DM_PHANLOAITHUCHI>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var tenHangMuc = unitOfWork.GetRepository<DM_LOAICHIPHI>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var phieuChi = unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.IsDuyet == true)
                .Select(x => new { x.DuAnId, x.NgayChungTu, x.NgayTao, x.TongTien, x.LoaiPhieuChiId, x.PhanLoaiThuChiId, x.HangMucChiPhiId, x.SoPhieu }).ToList()
                .Select(x =>
                {
                    var hangMuc = x.HangMucChiPhiId.HasValue ? tenHangMuc.GetValueOrDefault(x.HangMucChiPhiId.Value) : null;
                    var nhom = x.PhanLoaiThuChiId.HasValue ? tenNhom.GetValueOrDefault(x.PhanLoaiThuChiId.Value) : null;
                    return new
                    {
                        x.DuAnId, Ngay = x.NgayChungTu ?? x.NgayTao, Tien = x.TongTien ?? 0, Loai = x.LoaiPhieuChiId ?? 1,
                        Nhom = hangMuc ?? nhom ?? "Chưa phân loại",
                        // Thù lao cộng tác viên (CTV) không nằm trong bảng lương nên vẫn là chi phí
                        Luong = System.Text.RegularExpressions.Regex.IsMatch(x.SoPhieu ?? "", @"^(PL\d{6}-\d+|BH\d{6})$") || !System.Text.RegularExpressions.Regex.IsMatch(x.SoPhieu ?? "", @"^CTV\d{6}$") && System.Text.RegularExpressions.Regex.IsMatch(KhongDau(hangMuc + " " + nhom), @"\b(tien|chi|tra|thanh toan|quy) luong\b|^\s*luong\b")
                    };
                }).ToList();
            kq.LuongChiQuaPhieu = phieuChi.Where(x => x.Luong && x.Loai != 2 && TrongKy(x.Ngay)).Sum(x => x.Tien);
            // Tạm ứng theo dự án trừ phần đã quyết toán; dự án quyết toán dư thì không bù sang dự án khác
            kq.TamUngChuaQuyetToan = phieuChi.GroupBy(x => x.DuAnId)
                .Sum(g => Math.Max(0, g.Where(x => x.Loai == 2).Sum(x => x.Tien) - g.Where(x => x.Loai == 3).Sum(x => x.Tien)));
            var chiPhieu = phieuChi.Where(x => x.Loai != 2 && !x.Luong).Select(x => (x.DuAnId, x.Ngay, x.Tien, x.Nhom)).ToList();

            // ----- Chi theo đề nghị đã chi (cùng công thức màn hình Chi phí dự án) cộng khoản tự chi; tạm ứng lương không tính
            var chiDeNghi = unitOfWork.GetRepository<DM_QUANLYTAMUNG>().GetAll(x => !x.isDeleted && x.TrangThaiChiId == 1 && x.IsTamUngLuong != true)
                .Select(x => new { x.DuAnId, x.NgayTamUng, x.NgayTao, x.SoTienTamUng }).ToList()
                .Select(x => (x.DuAnId, Ngay: x.NgayTamUng ?? x.NgayTao, Tien: (decimal)(x.SoTienTamUng ?? 0), Nhom: "Tạm ứng"))
                .Concat(unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => !x.isDeleted && x.TrangThaiThuHoiId == 1)
                    .Select(x => new { x.DuAnId, x.NgayThanhToanTamUng, x.NgayTao, x.SoTienThanhToanTamUngDeNghi, x.SoTienThanhToanTamUngThua }).ToList()
                    .Select(x => (DuAnId: x.DuAnId ?? Guid.Empty, Ngay: x.NgayThanhToanTamUng ?? x.NgayTao, Tien: (decimal)((x.SoTienThanhToanTamUngDeNghi ?? 0) - (x.SoTienThanhToanTamUngThua ?? 0)), Nhom: "Hoàn ứng")))
                .Concat(unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().GetAll(x => !x.isDeleted && x.TrangThaiChiId == 1)
                    .Select(x => new { x.DuAnId, x.NgayDeNghi, x.NgayTao, x.SoTienThanhToan }).ToList()
                    .Select(x => (DuAnId: x.DuAnId ?? Guid.Empty, Ngay: x.NgayDeNghi ?? x.NgayTao, Tien: (decimal)(x.SoTienThanhToan ?? 0), Nhom: "Đề nghị thanh toán")))
                .Concat(unitOfWork.GetRepository<DUAN_CHIPHI_TUCHI>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.DuAnId, x.NgayChi, x.SoTien }).ToList()
                    .Select(x => (x.DuAnId, Ngay: x.NgayChi, Tien: (decimal)x.SoTien, Nhom: "Tự chi")))
                .ToList();

            // Chưa chọn nguồn: tính mọi khoản chi của mọi chức năng, khoản nào đã có phiếu chi thì chỉ tính một lần
            kq.Nguon = nguon is "DENGHI" or "PHIEUCHI" ? nguon : "TATCA";
            var chi = kq.Nguon == "DENGHI" ? chiDeNghi : kq.Nguon == "PHIEUCHI" ? chiPhieu : MoiKhoanChi(unitOfWork, null).Where(x => x.Tinh).Select(x => (x.DuAnId, Ngay: x.Ngay ?? DateTime.MinValue, Tien: x.SoTien, Nhom: x.Nhom ?? x.Nguon)).ToList();
            var doiChieu = (kq.Nguon == "DENGHI" ? chiPhieu : chiDeNghi).GroupBy(x => x.DuAnId).ToDictionary(g => g.Key, g => g.Sum(x => x.Tien));

            // ----- Quỹ lương từng người từng tháng, gồm phần bảo hiểm công ty đóng
            var baoHiem = unitOfWork.GetRepository<HR_CAUHINH_BAOHIEM>().GetAll(x => !x.IsDeleted).ToList();
            decimal HeSoBaoHiem(int nam, int thang)
            {
                var d = new DateOnly(nam, thang, 1);
                var bh = baoHiem.Where(x => x.TuNgay <= d && (x.DenNgay == null || x.DenNgay >= d)).OrderByDescending(x => x.TuNgay).FirstOrDefault();
                var nld = bh == null ? 0 : bh.TyLeBhxhNld + bh.TyLeBhytNld + bh.TyLeBhtnNld;
                return nld <= 0 ? 0 : (bh!.TyLeBhxhDv + bh.TyLeBhytDv + bh.TyLeBhtnDv + (bh.TyLeKpcdDv ?? 0)) / nld;
            }
            var tangCa = unitOfWork.GetRepository<HR_TANGCA_THANG>().GetAll(x => !x.IsDeleted && x.TrangThaiDuyet == 2)
                .Select(x => new { x.NhanSuId, x.Nam, x.Thang, x.TongThucLanh }).ToList().GroupBy(x => (x.NhanSuId, x.Nam, x.Thang)).ToDictionary(g => g.Key, g => g.Sum(x => x.TongThucLanh));
            var kpi = unitOfWork.GetRepository<HR_CHITAMUNG_NHANSU>().GetAll(x => !x.IsDeleted)
                .Select(x => new { x.NhanSuId, x.Nam, x.Thang, x.SoTien }).ToList().GroupBy(x => (x.NhanSuId, x.Nam, x.Thang)).ToDictionary(g => g.Key, g => g.Sum(x => x.SoTien));
            var luong = unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted)
                .Select(x => new { x.NhanSuId, x.Nam, x.Thang, x.TongThuNhap, x.ThuongKhac, x.OvertimeAmount, x.KpiAmount, BaoHiem = x.BhxhNlD + x.BhytNlD + x.BhtnNlD, x.SoNgayCongThucTe, x.SoNgayCongChuan }).ToList()
                .GroupBy(x => (x.NhanSuId, x.Nam, x.Thang)).Select(g => g.First())
                .ToDictionary(x => (x.NhanSuId, x.Nam, x.Thang), x => (
                    // Tổng thu nhập đã gồm tăng ca, KPI thì không cộng lần nữa
                    Tien: Math.Round(x.TongThuNhap + x.ThuongKhac + x.BaoHiem * HeSoBaoHiem(x.Nam, x.Thang)
                        + (x.OvertimeAmount > 0 ? 0 : tangCa.GetValueOrDefault((x.NhanSuId, x.Nam, x.Thang))) + (x.KpiAmount > 0 ? 0 : kpi.GetValueOrDefault((x.NhanSuId, x.Nam, x.Thang)))),
                    Gio: (double)(x.SoNgayCongThucTe > 0 ? x.SoNgayCongThucTe : x.SoNgayCongChuan) * 8));

            // ----- Giờ làm dự án từng người từng tháng: giờ việc, giờ sửa lỗi, giờ kiểm thử
            var viec = unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted)
                .Select(x => new { x.Id, x.DuAnId, x.NguoiThucHienId }).ToList().ToDictionary(x => x.Id, x => (x.DuAnId, x.NguoiThucHienId));
            var taiKhoan = unitOfWork.GetRepository<V_TAIKHOAN_NHANSU>().GetAll().Select(x => new { x.TaiKhoanId, x.NhanSuId, x.UserName }).ToList();
            var nhanSu = taiKhoan.GroupBy(x => x.TaiKhoanId).ToDictionary(g => g.Key, g => g.First().NhanSuId);
            var nhanSuTheoTen = taiKhoan.Where(x => !string.IsNullOrEmpty(x.UserName)).GroupBy(x => x.UserName.ToLower()).ToDictionary(g => g.Key, g => g.First().NhanSuId);

            var gioThang = new Dictionary<(Guid NhanSuId, int Nam, int Thang), Dictionary<Guid, double>>();
            var viecCt = new Dictionary<(Guid NhanSuId, int Nam, int Thang), Dictionary<Guid, double>>();
            void CongGio(Guid? nhanSuId, Guid congViecId, int nam, int thang, double gio)
            {
                if (gio <= 0 || !viec.TryGetValue(congViecId, out var v)) return;
                var ns = nhanSuId ?? (v.NguoiThucHienId.HasValue && nhanSu.TryGetValue(v.NguoiThucHienId.Value, out var n) ? n : Guid.Empty);
                if (!gioThang.TryGetValue((ns, nam, thang), out var theoDuAn)) gioThang[(ns, nam, thang)] = theoDuAn = new();
                theoDuAn[v.DuAnId] = theoDuAn.GetValueOrDefault(v.DuAnId) + gio;
                if (ct != null && v.DuAnId == ct.DuAnId)
                {
                    if (!viecCt.TryGetValue((ns, nam, thang), out var tv)) viecCt[(ns, nam, thang)] = tv = new();
                    tv[congViecId] = tv.GetValueOrDefault(congViecId) + gio;
                }
            }
            foreach (var x in unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && x.SoGioCong > 0)
                .GroupBy(x => new { x.CongViecId, x.NgayHoanThanh.Year, x.NgayHoanThanh.Month })
                .Select(g => new { g.Key.CongViecId, g.Key.Year, g.Key.Month, Gio = g.Sum(v => v.SoGioCong ?? 0) }).ToList())
                CongGio(null, x.CongViecId, x.Year, x.Month, x.Gio);
            foreach (var x in unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>().GetAll(x => !x.IsDeleted && (x.SoGioFix > 0 || x.SoGioTest > 0))
                .Select(x => new { x.CongViecId, x.NgayFix, x.SoGioFix, x.NgayTest, x.SoGioTest, x.NguoiTao }).ToList())
            {
                if (x.NgayFix.HasValue) CongGio(null, x.CongViecId, x.NgayFix.Value.Year, x.NgayFix.Value.Month, x.SoGioFix ?? 0);
                if (x.NgayTest.HasValue && nhanSuTheoTen.TryGetValue((x.NguoiTao ?? "").ToLower(), out var kt))
                    CongGio(kt, x.CongViecId, x.NgayTest.Value.Year, x.NgayTest.Value.Month, x.SoGioTest ?? 0);
            }

            // ----- Chia quỹ lương vào dự án theo giờ. Mẫu số là số lớn hơn giữa giờ ghi nhận và giờ công tháng:
            //       làm ít giờ dự án thì phần lương còn lại là chi phí chung, không dồn hết vào dự án
            var donGia = luong.Where(x => x.Value.Gio > 0).GroupBy(x => x.Key.NhanSuId)
                .ToDictionary(g => g.Key, g => g.Sum(x => x.Value.Tien) / (decimal)g.Sum(x => x.Value.Gio));
            // Người hưởng lương tháng (nhân viên chính thức) mà chưa có bảng lương nào: tạm theo mức lương hồ sơ, 22 ngày x 8 giờ
            var hoSo = unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.HoTen, x.LoaiNhanVienId, x.MucLuong }).ToList().GroupBy(x => x.Id).ToDictionary(g => g.Key, g => g.First());
            var theoHoSo = new HashSet<Guid>();
            foreach (var x in hoSo.Values.Where(x => x.LoaiNhanVienId == 1 && x.MucLuong > 0 && donGia.GetValueOrDefault(x.Id) <= 0)) { donGia[x.Id] = Math.Round((decimal)x.MucLuong!.Value / (22 * 8)); theoHoSo.Add(x.Id); }
            var nhanCong = new List<(Guid DuAnId, int Nam, int Thang, decimal Tien, double Gio, Guid NhanSuId)>();
            foreach (var (khoa, theoDuAn) in gioThang)
            {
                var tongGio = theoDuAn.Values.Sum();
                var coLuong = luong.TryGetValue(khoa, out var l) && l.Tien > 0;
                var gia = coLuong ? l.Tien / (decimal)Math.Max(tongGio, l.Gio) : donGia.GetValueOrDefault(khoa.NhanSuId);
                if (gia <= 0) kq.GioChuaCoDonGia += tongGio;
                foreach (var (duAnId, gio) in theoDuAn) nhanCong.Add((duAnId, khoa.Nam, khoa.Thang, Math.Round(gia * (decimal)gio), gio, khoa.NhanSuId));
                if (ct != null && theoDuAn.TryGetValue(ct.DuAnId, out var gioCt)) ct.NhanCongDong.Add(DongNhanCong(khoa.NhanSuId, khoa.Nam, khoa.Thang, gioCt, tongGio, coLuong ? l.Tien : 0, coLuong ? l.Gio : 0, gia));
            }
            // Ghi chú chứng minh: số nào lấy ở đâu, nhân chia ra sao
            MODELNhanCongDong DongNhanCong(Guid nsId, int nam, int thang, double gio, double tongGio, decimal luongThang, double gioCong, decimal gia)
            {
                string S(decimal v) => v.ToString("N0", new System.Globalization.CultureInfo("vi-VN")); string G(double v) => v.ToString("0.##", new System.Globalization.CultureInfo("vi-VN"));
                var hs = hoSo.GetValueOrDefault(nsId);
                var d = new MODELNhanCongDong { NhanSuId = nsId, Ten = hs?.HoTen ?? (nsId == Guid.Empty ? "Chưa giao người thực hiện" : "Chưa có hồ sơ nhân sự"), Nam = nam, Thang = thang, Gio = Math.Round(gio, 2), TongGioThang = Math.Round(tongGio, 2), GioCongThang = gioCong, LuongThang = luongThang, DonGia = Math.Round(gia), ThanhTien = Math.Round(gia * (decimal)gio) };
                d.MauSo = luongThang > 0 ? Math.Round(Math.Max(tongGio, gioCong), 2) : 0;
                if (luongThang > 0)
                {
                    d.Nguon = "BANGLUONG"; d.HuongLuong = true;
                    d.GhiChu = $"Bảng lương {thang}/{nam} gồm bảo hiểm công ty đóng: {S(luongThang)} đ. Giờ công tháng {G(gioCong)}, giờ ghi nhận mọi dự án {G(tongGio)}, chia cho số lớn hơn là {G(d.MauSo)} giờ = {S(d.DonGia)} đ/giờ. {G(gio)} giờ x {S(d.DonGia)} = {S(d.ThanhTien)} đ.";
                }
                else if (gia > 0 && !theoHoSo.Contains(nsId))
                {
                    var cac = luong.Where(x => x.Key.NhanSuId == nsId && x.Value.Gio > 0).ToList();
                    d.Nguon = "BINHQUAN"; d.HuongLuong = true;
                    d.GhiChu = $"Tháng {thang}/{nam} chưa có bảng lương. Dùng mức bình quân {cac.Count} tháng có lương: {S(cac.Sum(x => x.Value.Tien))} đ chia {G(cac.Sum(x => x.Value.Gio))} giờ công = {S(d.DonGia)} đ/giờ. {G(gio)} giờ x {S(d.DonGia)} = {S(d.ThanhTien)} đ.";
                }
                else if (gia > 0)
                {
                    d.Nguon = "HOSO"; d.HuongLuong = true;
                    d.GhiChu = $"Hưởng lương tháng nhưng chưa có bảng lương nào. Tạm theo mức lương hồ sơ {S((decimal)(hs?.MucLuong ?? 0))} đ chia 176 giờ = {S(d.DonGia)} đ/giờ. {G(gio)} giờ x {S(d.DonGia)} = {S(d.ThanhTien)} đ.";
                }
                else
                {
                    d.Nguon = "KHONG"; d.HuongLuong = hs?.LoaiNhanVienId == 1;
                    d.GhiChu = nsId == Guid.Empty ? $"{G(gio)} giờ của việc chưa giao người, chưa tính được." : d.HuongLuong ? $"{G(gio)} giờ chưa tính được: chưa có bảng lương và mức lương hồ sơ." : $"Không hưởng lương tháng (cộng tác viên, thuê khoán): {G(gio)} giờ không quy đổi, chi phí tính theo phiếu chi trả cho người này.";
                }
                if (viecCt.TryGetValue((nsId, nam, thang), out var tv)) d.ViecGio = tv.OrderByDescending(x => x.Value).Select(x => new MODELViecGio { CongViecId = x.Key, Gio = Math.Round(x.Value, 2) }).ToList();
                return d;
            }
            kq.GioChuaCoDonGia = Math.Round(kq.GioChuaCoDonGia, 1);
            bool ThangTrongKy(int nam, int thang) => new DateTime(nam, thang, 1) >= new DateTime(tu.Year, tu.Month, 1) && new DateTime(nam, thang, 1) <= den;
            bool ThangKyTruoc(int nam, int thang) => new DateTime(nam, thang, 1) >= new DateTime(truocTu.Year, truocTu.Month, 1) && new DateTime(nam, thang, 1) <= truocDen && !ThangTrongKy(nam, thang);
            decimal QuyLuong(Func<int, int, bool> thuoc) => luong.Where(x => thuoc(x.Key.Nam, x.Key.Thang)).Sum(x => x.Value.Tien);

            // ----- Tổng hợp kỳ
            kq.DoanhThu = thu.Where(x => TrongKy(x.Ngay)).Sum(x => x.Tien);
            kq.ChiDuAn = chi.Where(x => x.DuAnId != Guid.Empty && TrongKy(x.Ngay)).Sum(x => x.Tien);
            kq.ChiChung = chi.Where(x => x.DuAnId == Guid.Empty && TrongKy(x.Ngay)).Sum(x => x.Tien);
            kq.NhanCongDuAn = nhanCong.Where(x => ThangTrongKy(x.Nam, x.Thang)).Sum(x => x.Tien);
            kq.NhanCongChung = Math.Max(0, QuyLuong(ThangTrongKy) - kq.NhanCongDuAn);
            kq.DoanhThuKyTruoc = thu.Where(x => KyTruoc(x.Ngay)).Sum(x => x.Tien);
            var ncTruoc = nhanCong.Where(x => ThangKyTruoc(x.Nam, x.Thang)).Sum(x => x.Tien);
            kq.ChiPhiKyTruoc = chi.Where(x => KyTruoc(x.Ngay)).Sum(x => x.Tien) + Math.Max(ncTruoc, QuyLuong(ThangKyTruoc));

            kq.NhomChi = chi.Where(x => TrongKy(x.Ngay) || KyTruoc(x.Ngay)).GroupBy(x => x.Nhom)
                .Select(g => new MODELChiPhiNhom { TenNhom = g.Key, SoTien = g.Where(x => TrongKy(x.Ngay)).Sum(x => x.Tien), KyTruoc = g.Where(x => KyTruoc(x.Ngay)).Sum(x => x.Tien) })
                .Append(new MODELChiPhiNhom { TenNhom = "Lương và bảo hiểm", SoTien = kq.NhanCongDuAn + kq.NhanCongChung, KyTruoc = Math.Max(ncTruoc, QuyLuong(ThangKyTruoc)) })
                .Where(x => x.SoTien != 0 || x.KyTruoc != 0).OrderByDescending(x => x.SoTien).ToList();

            decimal luyKe = 0;
            for (var m = new DateTime(tu.Year, tu.Month, 1); m <= den; m = m.AddMonths(1))
            {
                bool Cung(DateTime d) => d.Year == m.Year && d.Month == m.Month && TrongKy(d);
                var nc = nhanCong.Where(x => x.Nam == m.Year && x.Thang == m.Month).Sum(x => x.Tien);
                var t = new MODELLoiNhuanThang
                {
                    Nam = m.Year, Thang = m.Month,
                    DoanhThu = thu.Where(x => Cung(x.Ngay)).Sum(x => x.Tien),
                    ChiDuAn = chi.Where(x => x.DuAnId != Guid.Empty && Cung(x.Ngay)).Sum(x => x.Tien),
                    ChiChung = chi.Where(x => x.DuAnId == Guid.Empty && Cung(x.Ngay)).Sum(x => x.Tien),
                    NhanCong = Math.Max(nc, QuyLuong((n, th) => n == m.Year && th == m.Month))
                };
                luyKe += t.LoiNhuan;
                t.LuyKe = luyKe;
                kq.Thang.Add(t);
            }

            // ----- Từng dự án (luỹ kế từ đầu)
            var thuDA = thu.ToLookup(x => x.DuAnId); var chiDA = chi.ToLookup(x => x.DuAnId); var ncDA = nhanCong.ToLookup(x => x.DuAnId);
            var duAn = unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted)
                .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.TienDo, x.GiaTriHD, x.TongDuToan, x.HoanThanh_NgayNghiemThu, x.ThoiGianKetThuc }).ToList();
            var nganSach = NganSachTheoDuAn(unitOfWork, duAn.ToDictionary(x => x.Id, x => x.TongDuToan));
            kq.DuAn = duAn.Select(x =>
                {
                    var d = new MODELLoiNhuanDuAn
                    {
                        DuAnId = x.Id, MaDuAn = x.MaDuAn, TenDuAn = x.TenDuAn, ChuDauTu = x.ChuDauTu, TienDo = Math.Round(x.TienDo ?? 0, 1),
                        GiaTriHD = (decimal)(x.GiaTriHD ?? 0), NganSach = nganSach[x.Id], HanThu = x.HoanThanh_NgayNghiemThu ?? x.ThoiGianKetThuc,
                        DaThu = thuDA[x.Id].Sum(v => v.Tien), ThuTrongKy = thuDA[x.Id].Where(v => TrongKy(v.Ngay)).Sum(v => v.Tien),
                        ChiTrucTiep = chiDA[x.Id].Sum(v => v.Tien), ChiDoiChieu = doiChieu.GetValueOrDefault(x.Id),
                        NhanCong = ncDA[x.Id].Sum(v => v.Tien), GioCong = Math.Round(ncDA[x.Id].Sum(v => v.Gio), 1), SoNguoi = ncDA[x.Id].Where(v => v.Gio > 0 && v.NhanSuId != Guid.Empty).Select(v => v.NhanSuId).Distinct().Count(), SoNguoiQuyDoi = ncDA[x.Id].Where(v => v.Tien > 0).Select(v => v.NhanSuId).Distinct().Count(),
                        ChiTrongKy = chiDA[x.Id].Where(v => TrongKy(v.Ngay)).Sum(v => v.Tien) + ncDA[x.Id].Where(v => ThangTrongKy(v.Nam, v.Thang)).Sum(v => v.Tien)
                    };
                    if (d.PhaiThu > 0 && d.HanThu.HasValue && d.HanThu.Value.Date < homNay) d.SoNgayQuaHan = (homNay - d.HanThu.Value.Date).Days;
                    return d;
                })
                .Where(x => x.GiaTriHD > 0 || x.DaThu != 0 || x.TongChiPhi != 0)
                .OrderBy(x => Array.IndexOf(new[] { "LO", "VUOT", "DUBAOLO", "SAPVUOT", "THUCHAM", "TOT", "KHONGHD" }, x.MucDo)).ThenByDescending(x => x.TongChiPhi)
                .ToList();
            kq.PhaiThu = kq.DuAn.Sum(x => x.PhaiThu);
            kq.PhaiThuQuaHan = kq.DuAn.Where(x => x.SoNgayQuaHan > 0).Sum(x => x.PhaiThu);
            return kq;
        }
        #endregion

        #region BÁO CÁO THÔNG MINH, SỔ KẾ TOÁN, KHÁCH HÀNG
        private static string Tien(decimal v) =>
            Math.Abs(v) >= 1_000_000_000 ? (v / 1_000_000_000).ToString("0.##", new System.Globalization.CultureInfo("vi-VN")) + " tỷ"
            : Math.Abs(v) >= 1_000_000 ? (v / 1_000_000).ToString("0.#", new System.Globalization.CultureInfo("vi-VN")) + " triệu"
            : v.ToString("N0", new System.Globalization.CultureInfo("vi-VN")) + " đ";

        // Đường thẳng khớp nhất qua các tháng đã có, dùng để ước tháng sau
        public static decimal DuBaoThang(IReadOnlyList<decimal> day, int buoc)
        {
            var n = day.Count;
            if (n == 0) return 0;
            if (n < 3) return Math.Max(0, day.Average());
            decimal tx = 0, ty = 0, txy = 0, txx = 0;
            for (var x = 0; x < n; x++) { tx += x; ty += day[x]; txy += x * day[x]; txx += x * x; }
            var doc = (n * txy - tx * ty) / (n * txx - tx * tx);
            return Math.Max(0, Math.Round((ty - doc * tx) / n + doc * (n - 1 + buoc)));
        }

        // Nhận định tự động. Nhóm nào không có quyền xem chức năng tương ứng thì không tính, không trả về.
        public BaseResponse<MODELBaoCaoThongMinh> BaoCaoThongMinh(Func<string, bool> duocXem, bool xemLoiNhuan)
        {
            var response = new BaseResponse<MODELBaoCaoThongMinh> { Data = new MODELBaoCaoThongMinh() };
            var kq = response.Data;
            var homNay = DateTime.Today;
            void Them(string nhom, string mucDo, string tieuDe, string? moTa = null, string? lienKet = null) =>
                kq.NhanDinh.Add(new MODELNhanDinh { Nhom = nhom, MucDo = mucDo, TieuDe = tieuDe, MoTa = moTa, LienKet = lienKet });
            // Một khối lỗi không làm mất các khối còn lại
            void Khoi(string ten, bool duoc, Action lay)
            {
                if (!duoc) return;
                try { lay(); kq.Khoi.Add(ten); }
                catch (Exception ex) { response.Message = string.IsNullOrEmpty(response.Message) ? ten + ": " + ex.Message : response.Message + " | " + ten + ": " + ex.Message; }
            }

            Khoi("TAICHINH", xemLoiNhuan, () =>
            {
                var dauThang = new DateTime(homNay.Year, homNay.Month, 1);
                var nam = TinhLoiNhuan(_unitOfWork, dauThang.AddMonths(-12), homNay, null);
                // Tháng hiện tại chưa trọn nên không dùng để dự báo
                var tron = nam.Thang.Take(nam.Thang.Count - 1).SkipWhile(x => x.DoanhThu == 0 && x.TongChiPhi == 0).TakeLast(12).ToList();
                kq.DuBao = tron.Select(x => new MODELDiem { Ten = $"{x.Thang}/{x.Nam}", GiaTri = x.DoanhThu, GiaTri2 = x.TongChiPhi }).ToList();
                if (tron.Count >= 3)
                {
                    var gan = tron.TakeLast(6).ToList();
                    for (var b = 1; b <= 3; b++)
                        kq.DuBao.Add(new MODELDiem
                        {
                            Ten = dauThang.AddMonths(b - 1).ToString("M/yyyy"), So = 1,
                            GiaTri = DuBaoThang(gan.Select(x => x.DoanhThu).ToList(), b), GiaTri2 = DuBaoThang(gan.Select(x => x.TongChiPhi).ToList(), b)
                        });
                    var ba = kq.DuBao.TakeLast(3).ToList();
                    var lai = ba.Sum(x => x.GiaTri - x.GiaTri2);
                    Them("TAICHINH", lai < 0 ? "bad" : "info", lai < 0 ? $"Theo đà hiện tại, 3 tháng tới thiếu khoảng {Tien(-lai)}" : $"Theo đà hiện tại, 3 tháng tới dư khoảng {Tien(lai)}",
                        $"Ước thu {Tien(ba.Sum(x => x.GiaTri))}, chi {Tien(ba.Sum(x => x.GiaTri2))} theo xu hướng 6 tháng gần nhất. Chưa tính hợp đồng sắp ký.", "/DashBoardTaiChinh/Index#loi-nhuan");
                    var cuoi = tron[^1]; var truoc = tron[^2];
                    if (truoc.TongChiPhi > 0 && cuoi.TongChiPhi > truoc.TongChiPhi * 1.15m)
                        Them("TAICHINH", "warn", $"Chi phí tháng {cuoi.Thang} tăng {(cuoi.TongChiPhi / truoc.TongChiPhi - 1) * 100:0}%", $"{Tien(truoc.TongChiPhi)} lên {Tien(cuoi.TongChiPhi)}", "/DashBoardTaiChinh/Index#loi-nhuan");
                    var am = tron.AsEnumerable().Reverse().TakeWhile(x => x.LoiNhuan < 0).Count();
                    if (am >= 2) Them("TAICHINH", "bad", $"{am} tháng liền chi nhiều hơn thu", $"Tổng thiếu {Tien(-tron.TakeLast(am).Sum(x => x.LoiNhuan))}", "/DashBoardTaiChinh/Index#loi-nhuan");
                }
                var quy = nam.NhanCongChung + nam.NhanCongDuAn;
                if (quy > 0 && nam.NhanCongChung / quy > 0.4m)
                    Them("TAICHINH", "warn", $"{nam.NhanCongChung / quy * 100:0}% quỹ lương chưa gắn với dự án nào", "Kiểm tra việc ghi giờ công, hoặc phân bổ lại người.", "/DashBoardTaiChinh/Index#loi-nhuan");
                foreach (var x in nam.NhomChi.Where(x => x.KyTruoc > 0 && x.SoTien > x.KyTruoc * 1.3m && x.SoTien - x.KyTruoc > nam.TongChiPhi * 0.03m).Take(3))
                    Them("TAICHINH", "warn", $"{x.TenNhom} tăng {(x.SoTien / x.KyTruoc - 1) * 100:0}% so với kỳ trước", $"{Tien(x.KyTruoc)} lên {Tien(x.SoTien)}");
                if (nam.TamUngChuaQuyetToan > 0) Them("TAICHINH", "info", $"Còn {Tien(nam.TamUngChuaQuyetToan)} tạm ứng chưa quyết toán");

                foreach (var x in nam.DuAn.Where(x => x.MucDo is "LO" or "VUOT" or "DUBAOLO").Take(5))
                    Them("DUAN", "bad", $"{x.TenDuAn}: " + (x.MucDo == "LO" ? "đang lỗ" : x.MucDo == "VUOT" ? "vượt ngân sách" : "nguy cơ lỗ"),
                        x.MucDo == "DUBAOLO" ? $"Tiến độ {x.TienDo:0}% đã dùng {Tien(x.TongChiPhi)}, ước khi xong {Tien(x.ChiPhiDuBao)} trên hợp đồng {Tien(x.GiaTriHD)}" : $"Đã chi {Tien(x.TongChiPhi)} trên {(x.MucDo == "LO" ? "hợp đồng " + Tien(x.GiaTriHD) : "ngân sách " + Tien(x.NganSach))}", "/DashBoardTaiChinh/Index#du-an");
                var ganNhat = nam.DuAn.Where(x => x.BienDuBao > 0 && x.TienDo >= 30).OrderByDescending(x => x.BienDuBao).FirstOrDefault();
                if (ganNhat != null) Them("DUAN", "ok", $"Lãi tốt nhất: {ganNhat.TenDuAn}", $"Biên dự báo {ganNhat.BienDuBao:0.#}%", "/DashBoardTaiChinh/Index#du-an");
                if (nam.PhaiThuQuaHan > 0)
                    Them("KHACHHANG", "bad", $"Công nợ quá hạn {Tien(nam.PhaiThuQuaHan)}", $"{nam.DuAn.Count(x => x.SoNgayQuaHan > 0)} dự án, lâu nhất {nam.DuAn.Max(x => x.SoNgayQuaHan)} ngày", "/DashBoardTaiChinh/Index#cong-no");
            });

            Khoi("NHANSU", duocXem("thongtinnhansucontroller"), () =>
            {
                var ns = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => !x.IsDeleted && x.IsActived)
                    .Select(x => new { x.NgayVaoCty, x.NgayKetThucHopDong, x.SoTaiKhoan, x.CCCD, x.MaSoBHXH }).ToList();
                var moi = ns.Count(x => x.NgayVaoCty.HasValue && x.NgayVaoCty.Value >= homNay.AddDays(-30) && x.NgayVaoCty.Value <= homNay);
                Them("NHANSU", "info", $"{ns.Count} người đang làm" + (moi > 0 ? $", {moi} người vào trong 30 ngày" : ""), null, "/ThongTinNhanSu/Index");
                var het = ns.Count(x => x.NgayKetThucHopDong.HasValue && x.NgayKetThucHopDong.Value.Date < homNay);
                var sap = ns.Count(x => x.NgayKetThucHopDong.HasValue && x.NgayKetThucHopDong.Value.Date >= homNay && x.NgayKetThucHopDong.Value.Date <= homNay.AddDays(45));
                if (het > 0) Them("NHANSU", "bad", $"{het} hợp đồng lao động đã hết hạn", "Cần gia hạn hoặc chấm dứt để đúng luật lao động.", "/ThongTinNhanSu/Index");
                if (sap > 0) Them("NHANSU", "warn", $"{sap} hợp đồng lao động hết hạn trong 45 ngày", null, "/ThongTinNhanSu/Index");
                var thieu = new[] { (ns.Count(x => string.IsNullOrWhiteSpace(x.SoTaiKhoan)), "số tài khoản"), (ns.Count(x => string.IsNullOrWhiteSpace(x.CCCD)), "CCCD"), (ns.Count(x => string.IsNullOrWhiteSpace(x.MaSoBHXH)), "mã BHXH") }.Where(x => x.Item1 > 0).ToList();
                if (thieu.Count > 0) Them("NHANSU", "warn", "Hồ sơ nhân sự còn thiếu", string.Join(", ", thieu.Select(x => $"{x.Item1} người thiếu {x.Item2}")), "/ThongTinNhanSu/Index");
            });

            Khoi("LUONG", duocXem("payrollcontroller"), () =>
            {
                var bang = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.NhanSuId, x.Nam, x.Thang, x.TongThuNhap, x.ThucLinh, x.OvertimeAmount }).ToList();
                if (bang.Count == 0) return;
                var kyMoi = bang.Max(x => x.Nam * 12 + x.Thang - 1);
                var moi = bang.Where(x => x.Nam * 12 + x.Thang - 1 == kyMoi).GroupBy(x => x.NhanSuId).Select(g => g.First()).ToList();
                var cu = bang.Where(x => x.Nam * 12 + x.Thang - 1 == kyMoi - 1).GroupBy(x => x.NhanSuId).ToDictionary(g => g.Key, g => g.First());
                kq.KyLuong = $"{kyMoi % 12 + 1}/{kyMoi / 12}";
                var ids = moi.Select(x => x.NhanSuId).ToList();
                var ns = _unitOfWork.GetRepository<THONGTINNHANSU>().GetAll(x => ids.Contains(x.Id)).Select(x => new { x.Id, x.HoTen, x.PhongBanId }).ToList().ToDictionary(x => x.Id);
                var pb = _unitOfWork.GetRepository<DM_PHONGBAN>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                string Phong(Guid id) => ns.TryGetValue(id, out var n) && n.PhongBanId.HasValue ? pb.GetValueOrDefault(n.PhongBanId.Value) ?? "Chưa có phòng ban" : "Chưa có phòng ban";
                kq.LuongPhongBan = moi.GroupBy(x => Phong(x.NhanSuId)).Select(g => new MODELDiem
                {
                    Ten = g.Key, So = g.Count(), GiaTri = g.Sum(x => x.TongThuNhap), GiaTri2 = g.Sum(x => cu.TryGetValue(x.NhanSuId, out var v) ? v.TongThuNhap : 0)
                }).OrderByDescending(x => x.GiaTri).ToList();
                kq.LuongBatThuong = moi.Where(x => cu.TryGetValue(x.NhanSuId, out var v) && v.TongThuNhap > 0 && Math.Abs(x.TongThuNhap / v.TongThuNhap - 1) >= 0.25m)
                    .Select(x => new MODELDiem { Ten = ns.TryGetValue(x.NhanSuId, out var n) ? n.HoTen ?? "" : "", Phu = Phong(x.NhanSuId), GiaTri = x.TongThuNhap, GiaTri2 = cu[x.NhanSuId].TongThuNhap, TyLe = Math.Round((double)(x.TongThuNhap / cu[x.NhanSuId].TongThuNhap - 1) * 100, 1) })
                    .OrderByDescending(x => Math.Abs(x.TyLe)).ToList();
                var tong = moi.Sum(x => x.TongThuNhap); var tongCu = cu.Values.Sum(x => x.TongThuNhap);
                if (tongCu > 0 && Math.Abs(tong / tongCu - 1) >= 0.05m)
                    Them("NHANSU", tong > tongCu * 1.15m ? "warn" : "info", $"Quỹ lương {kq.KyLuong} {(tong > tongCu ? "tăng" : "giảm")} {Math.Abs(tong / tongCu - 1) * 100:0}%", $"{Tien(tongCu)} thành {Tien(tong)}", "/Payroll/Index");
                if (kq.LuongBatThuong.Count > 0) Them("NHANSU", "warn", $"{kq.LuongBatThuong.Count} người có lương lệch từ 25% so với tháng trước", "Nên soát trước khi chốt lương.", "/Payroll/Index");
                var am = moi.Count(x => x.ThucLinh <= 0);
                if (am > 0) Them("NHANSU", "bad", $"{am} người có thực lĩnh bằng 0 hoặc âm", "Kiểm tra tạm ứng, khấu trừ.", "/Payroll/Index");
                var tangCa = moi.Sum(x => x.OvertimeAmount);
                if (tong > 0 && tangCa / tong >= 0.1m) Them("NHANSU", "warn", $"Tăng ca chiếm {tangCa / tong * 100:0}% quỹ lương", "Cân nhắc phân lại việc hoặc tuyển thêm.", "/Payroll/Index");
            });

            Khoi("CONGVIEC", duocXem("quanlycongvieccontroller"), () =>
            {
                var xong = (int)MODELS.COMMON.TrangThaiCongViec.HOANTHANH;
                var moc = homNay.AddDays(-90);
                var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.NguoiThucHienId != null && (x.TrangThaiId != xong || x.NgayHoanThanh >= moc))
                    .Select(x => new { x.NguoiThucHienId, x.TrangThaiId, x.DuKienDenNgay, x.NgayHoanThanh }).ToList();
                var ids = viec.Select(x => x.NguoiThucHienId!.Value).Distinct().ToList();
                var ten = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => ids.Contains(x.Id) && x.IsActived && !x.IsDeleted).Select(x => new { x.Id, x.HoLot, x.Ten }).ToList().ToDictionary(x => x.Id, x => $"{x.HoLot} {x.Ten}".Trim());
                kq.TaiViec = viec.Where(x => ten.ContainsKey(x.NguoiThucHienId!.Value)).GroupBy(x => x.NguoiThucHienId!.Value).Select(g =>
                {
                    var coHan = g.Where(x => x.TrangThaiId == xong && x.DuKienDenNgay.HasValue && x.NgayHoanThanh.HasValue).ToList();
                    return new MODELDiem
                    {
                        Ten = ten[g.Key], So = g.Count(x => x.TrangThaiId != xong),
                        So2 = g.Count(x => x.TrangThaiId != xong && x.DuKienDenNgay.HasValue && x.DuKienDenNgay.Value.Date < homNay),
                        GiaTri = coHan.Count, TyLe = coHan.Count == 0 ? -1 : Math.Round(coHan.Count(x => x.NgayHoanThanh!.Value.Date <= x.DuKienDenNgay!.Value.Date) * 100.0 / coHan.Count, 0)
                    };
                }).Where(x => x.So > 0 || x.GiaTri > 0).OrderByDescending(x => x.So2).ThenByDescending(x => x.So).ToList();
                var quaHan = kq.TaiViec.Sum(x => x.So2); var dangLam = kq.TaiViec.Sum(x => x.So);
                if (quaHan > 0) Them("CONGVIEC", quaHan * 4 >= dangLam ? "bad" : "warn", $"{quaHan} việc quá hạn trên {dangLam} việc đang làm", kq.TaiViec[0].So2 > 0 ? $"Nhiều nhất: {kq.TaiViec[0].Ten} ({kq.TaiViec[0].So2} việc)" : null, "/QuanLyCongViec/Index");
                var daXong = kq.TaiViec.Where(x => x.GiaTri > 0).ToList();
                var mauSo = daXong.Sum(x => x.GiaTri);
                if (mauSo >= 10)
                {
                    var tyLe = daXong.Sum(x => (decimal)x.TyLe / 100 * x.GiaTri) / mauSo * 100;
                    Them("CONGVIEC", tyLe >= 85 ? "ok" : tyLe >= 65 ? "info" : "warn", $"{tyLe:0}% việc xong đúng hạn trong 90 ngày", null, "/QuanLyCongViec/Index");
                }
                var coViec = kq.TaiViec.Where(x => x.So > 0).OrderByDescending(x => x.So).ToList();
                if (coViec.Count >= 4 && coViec[0].So >= 3 * Math.Max(1, coViec[coViec.Count / 2].So))
                    Them("CONGVIEC", "warn", $"Việc dồn vào {coViec[0].Ten}: {coViec[0].So} việc", $"Mức giữa là {coViec[coViec.Count / 2].So} việc một người, nên san bớt.", "/QuanLyCongViec/Index");
            });

            Khoi("PHEDUYET", duocXem("quanlychicontroller") || duocXem("quanlytamungcontroller"), () =>
            {
                var cho = _unitOfWork.GetRepository<DM_QUANLYTAMUNG>().GetAll(x => !x.isDeleted && !x.IsDuyet && x.Level > 0 && x.NguoiXacNhanId != null)
                    .Select(x => new { Nguoi = x.NguoiXacNhanId, Ngay = x.NgaySua ?? x.NgayTao, Tien = x.SoTienTamUng ?? 0 }).ToList()
                    .Concat(_unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => !x.isDeleted && !x.IsDuyet && x.Level > 0 && x.NguoiXacNhanId != null)
                        .Select(x => new { Nguoi = x.NguoiXacNhanId, Ngay = x.NgaySua ?? x.NgayTao, Tien = x.SoTienThanhToanTamUng ?? 0 }).ToList())
                    .Concat(_unitOfWork.GetRepository<DM_QUANLYDENGHITHANHTOAN>().GetAll(x => !x.isDeleted && !x.IsDuyet && x.Level > 0 && x.NguoiXacNhanId != null)
                        .Select(x => new { Nguoi = x.NguoiXacNhanId, Ngay = x.NgaySua ?? x.NgayTao, Tien = x.SoTienThanhToan ?? 0 }).ToList()).ToList();
                var ids = cho.Select(x => x.Nguoi!.Value).Distinct().ToList();
                var ten = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => ids.Contains(x.Id)).Select(x => new { x.Id, x.HoLot, x.Ten }).ToList().ToDictionary(x => x.Id, x => $"{x.HoLot} {x.Ten}".Trim());
                kq.PheDuyet = cho.GroupBy(x => x.Nguoi!.Value).Select(g => new MODELDiem
                {
                    Ten = ten.GetValueOrDefault(g.Key) ?? "Không rõ", So = g.Count(), So2 = g.Max(x => (homNay - x.Ngay.Date).Days), GiaTri = (decimal)g.Sum(x => x.Tien)
                }).OrderByDescending(x => x.So2).ToList();
                var lau = cho.Count(x => (homNay - x.Ngay.Date).Days >= 3);
                if (lau > 0) Them("PHEDUYET", "warn", $"{lau} phiếu tài chính chờ duyệt từ 3 ngày", $"Đang nằm ở {kq.PheDuyet[0].Ten} lâu nhất: {kq.PheDuyet[0].So2} ngày");
                else if (cho.Count > 0) Them("PHEDUYET", "info", $"{cho.Count} phiếu tài chính đang chờ duyệt, chưa có phiếu nào quá 3 ngày");
                var phep = _unitOfWork.GetRepository<NS_NGHIPHEP>().GetAll(x => !x.IsDeleted && x.TrangThaiDuyetId == 1).Select(x => x.TuNgay).ToList();
                if (phep.Count > 0) Them("PHEDUYET", phep.Any(x => x.Date <= homNay) ? "warn" : "info", $"{phep.Count} đơn nghỉ phép chờ duyệt", phep.Any(x => x.Date <= homNay) ? $"{phep.Count(x => x.Date <= homNay)} đơn đã tới ngày nghỉ mà chưa duyệt" : null, "/NghiPhep/Index");
            });

            var thuTu = new[] { "bad", "warn", "ok", "info" };
            kq.NhanDinh = kq.NhanDinh.OrderBy(x => Array.IndexOf(thuTu, x.MucDo)).ToList();
            return response;
        }

        // Phiếu thu chi vừa đổi: lần xem sau tính lại. Không quá một lần mỗi 20 giây để nhiều người mở cùng lúc không làm nặng máy chủ
        public void BoNhoLoiNhuan()
        {
            var tam = _loiNhuanTam;
            if (tam != null && tam.Item1 < DateTime.Now.AddSeconds(-20)) _loiNhuanTam = null;
        }

        private static int DiemTheo(decimal giaTri, decimal xau, decimal tot) =>
            xau == tot ? 50 : (int)Math.Round(Math.Clamp((giaTri - xau) / (tot - xau) * 100, 0, 100));

        // Chấm từng mặt từ số liệu đang có; mặt nào không có dữ liệu hoặc không có quyền thì không chấm, không kéo điểm chung
        public BaseResponse<MODELSucKhoe> SucKhoe(Func<string, bool> duocXem, bool xemLoiNhuan, IReadOnlyList<MODELS.QUANLYNHANSU.PAYROLL.Dtos.DanhGiaHieuSuatModel>? hieuSuat)
        {
            var response = new BaseResponse<MODELSucKhoe> { Data = new MODELSucKhoe() };
            var kq = response.Data;
            var homNay = DateTime.Today;
            void Mat(string ma, string ten, int diem, string giaiThich, string? lienKet) => kq.Mat.Add(new MODELMatSucKhoe { Ma = ma, Ten = ten, Diem = diem, GiaiThich = giaiThich, LienKet = lienKet });
            void Khoi(string ten, bool duoc, Action lay)
            {
                if (!duoc) return;
                try { lay(); }
                catch (Exception ex) { response.Message = string.IsNullOrEmpty(response.Message) ? ten + ": " + ex.Message : response.Message + " | " + ten + ": " + ex.Message; }
            }

            Khoi("Tài chính", xemLoiNhuan, () =>
            {
                var dauThang = new DateTime(homNay.Year, homNay.Month, 1);
                var nam = LoiNhuanMotNam();
                var thang = nam.Thang;
                var nay = thang[^1];
                var tron = thang.Take(thang.Count - 1).ToList();
                var ba = tron.TakeLast(3).ToList();
                var nhan = thang.Select(x => $"{x.Thang}/{x.Nam % 100:00}").ToList();
                kq.ChiSo.Add(new MODELChiSo { Ma = "DOANHTHU", Ten = "Doanh thu tháng này", GiaTri = nay.DoanhThu, SoSanh = ba.Count > 0 ? Math.Round(ba.Average(x => x.DoanhThu)) : null, SoSanhVoi = "bình quân 3 tháng trước", Chuoi = thang.Select(x => x.DoanhThu).ToList(), Nhan = nhan, LienKet = "#loi-nhuan" });
                kq.ChiSo.Add(new MODELChiSo { Ma = "CHIPHI", Ten = "Chi phí tháng này", GiaTri = nay.TongChiPhi, SoSanh = ba.Count > 0 ? Math.Round(ba.Average(x => x.TongChiPhi)) : null, SoSanhVoi = "bình quân 3 tháng trước", TangLaTot = false, Chuoi = thang.Select(x => x.TongChiPhi).ToList(), Nhan = nhan, LienKet = "#loi-nhuan" });
                kq.ChiSo.Add(new MODELChiSo { Ma = "LOINHUAN", Ten = "Lợi nhuận 12 tháng", GiaTri = nam.LoiNhuan, SoSanh = nam.DoanhThuKyTruoc != 0 || nam.ChiPhiKyTruoc != 0 ? nam.LoiNhuanKyTruoc : null, SoSanhVoi = "12 tháng trước đó", Chuoi = thang.Select(x => x.LoiNhuan).ToList(), Nhan = nhan, LienKet = "#loi-nhuan" });
                kq.ChiSo.Add(new MODELChiSo { Ma = "PHAITHU", Ten = "Công nợ phải thu", GiaTri = nam.PhaiThu, SoSanh = nam.PhaiThuQuaHan, SoSanhVoi = "quá hạn", TangLaTot = false, LienKet = "#cong-no" });

                if (ba.Count == 3 && ba.Sum(x => x.DoanhThu) > 0)
                {
                    var truoc3 = tron.SkipLast(3).TakeLast(3).ToList();
                    if (truoc3.Count == 3 && truoc3.Sum(x => x.DoanhThu) > 0)
                    {
                        var tl = (ba.Sum(x => x.DoanhThu) / truoc3.Sum(x => x.DoanhThu) - 1) * 100;
                        Mat("DOANHTHU", "Doanh thu", DiemTheo(tl, -40, 15), $"3 tháng gần nhất {(tl >= 0 ? "tăng" : "giảm")} {Math.Abs(tl):0}% so với 3 tháng trước đó", "#loi-nhuan");
                    }
                }
                if (nam.DoanhThu > 0) Mat("LOINHUAN", "Lợi nhuận", DiemTheo(nam.BienLoiNhuan ?? 0, -10, 20), $"Biên lợi nhuận 12 tháng {nam.BienLoiNhuan:0.#}%", "#loi-nhuan");
                if (nam.PhaiThu > 0) { var qh = nam.PhaiThuQuaHan / nam.PhaiThu * 100; Mat("CONGNO", "Thu hồi công nợ", DiemTheo(qh, 80, 10), $"{qh:0}% công nợ đã quá hạn", "#cong-no"); }
                var coHd = nam.DuAn.Where(x => x.GiaTriHD > 0 && x.TienDo < 100).ToList();
                if (coHd.Count > 0)
                {
                    var rr = coHd.Count(x => x.MucDo is "LO" or "VUOT" or "DUBAOLO") * 100m / coHd.Count;
                    Mat("DUAN", "Dự án", DiemTheo(rr, 50, 0), $"{coHd.Count(x => x.MucDo is "LO" or "VUOT" or "DUBAOLO")}/{coHd.Count} dự án đang làm bị lỗ, vượt chi hoặc có nguy cơ lỗ", "#du-an");
                }
            });

            Khoi("Tồn kho", xemLoiNhuan || duocXem("xuatnhaptonkhocontroller") || duocXem("phieunhapcontroller"), () =>
            {
                const int ngayCham = 180;
                var phieu = _unitOfWork.GetRepository<QLBH_PHIEUNHAP>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.NgayNhap, x.NgayTao }).ToList().ToDictionary(x => x.Id, x => x.NgayNhap ?? x.NgayTao);
                var lo = _unitOfWork.GetRepository<QLBH_PHIEUNHAP_CHITIET>().GetAll().Select(x => new { x.PhieuNhapId, x.HangHoaId, x.SoLuongTon, x.DonGiaTinh }).ToList().Where(x => phieu.ContainsKey(x.PhieuNhapId)).ToList();
                if (lo.Count == 0) return;
                var hang = _unitOfWork.GetRepository<DM_HANGHOA>().GetAll(x => !x.IsDeleted && x.IsActived).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                var ds = lo.Where(x => hang.ContainsKey(x.HangHoaId)).GroupBy(x => x.HangHoaId).Select(g =>
                {
                    var con = g.Where(x => (x.SoLuongTon ?? 0) > 0).ToList();
                    var cu = con.Count == 0 ? 0 : con.Max(x => (homNay - phieu[x.PhieuNhapId].Date).Days);
                    return new MODELTonKho
                    {
                        Ten = hang[g.Key], SoLuong = con.Sum(x => x.SoLuongTon ?? 0), GiaTri = Math.Round(con.Sum(x => (decimal)((x.SoLuongTon ?? 0) * x.DonGiaTinh))), NgayTon = cu,
                        TinhTrang = con.Count == 0 ? "HET" : cu > ngayCham ? "CHAM" : ""
                    };
                }).ToList();
                var tong = ds.Sum(x => x.GiaTri);
                var cham = lo.Where(x => (x.SoLuongTon ?? 0) > 0 && hang.ContainsKey(x.HangHoaId) && (homNay - phieu[x.PhieuNhapId].Date).Days > ngayCham).Sum(x => (decimal)((x.SoLuongTon ?? 0) * x.DonGiaTinh));
                var het = ds.Count(x => x.TinhTrang == "HET");
                kq.ChiSo.Add(new MODELChiSo { Ma = "TONKHO", Ten = "Giá trị tồn kho", GiaTri = tong, SoSanh = Math.Round(cham), SoSanhVoi = $"tồn trên {ngayCham} ngày", TangLaTot = false, LienKet = "/XuatNhapTonKho/Index" });
                var tyLe = tong > 0 ? cham / tong * 100 : 0;
                Mat("TONKHO", "Tồn kho", tong > 0 ? DiemTheo(tyLe, 60, 0) : 50, tong > 0 ? $"{tyLe:0}% giá trị tồn trên {ngayCham} ngày" + (het > 0 ? $", {het} mặt hàng đã hết" : "") : $"Không còn hàng tồn, {het} mặt hàng đã hết", "/XuatNhapTonKho/Index");
                kq.TonKho = ds.OrderByDescending(x => x.TinhTrang == "CHAM").ThenByDescending(x => x.GiaTri).Take(8).Concat(ds.Where(x => x.TinhTrang == "HET").Take(4)).Distinct().ToList();

                var dauThang = new DateTime(homNay.Year, homNay.Month, 1);
                var ban = _unitOfWork.GetRepository<QLBH_BANHANG>().GetAll(x => !x.IsDeleted && x.NgayBan >= dauThang.AddMonths(-11)).Select(x => new { x.NgayBan, x.TongTien }).ToList();
                if (ban.Count > 0)
                {
                    var moc = Enumerable.Range(0, 12).Select(i => dauThang.AddMonths(i - 11)).ToList();
                    var chuoi = moc.Select(m => (decimal)ban.Where(x => x.NgayBan.Year == m.Year && x.NgayBan.Month == m.Month).Sum(x => x.TongTien)).ToList();
                    kq.ChiSo.Add(new MODELChiSo { Ma = "BANHANG", Ten = "Bán hàng tháng này", GiaTri = chuoi[^1], SoSanh = Math.Round(chuoi.SkipLast(1).TakeLast(3).Average()), SoSanhVoi = "bình quân 3 tháng trước", Chuoi = chuoi, Nhan = moc.Select(m => $"{m.Month}/{m.Year % 100:00}").ToList(), LienKet = "/BanHang/Index" });
                }
            });

            Khoi("Hiệu suất", hieuSuat != null && hieuSuat.Any(x => x.Diem.HasValue), () =>
            {
                var co = hieuSuat!.Where(x => x.Diem.HasValue).ToList();
                var tb = (decimal)co.Average(x => x.Diem!.Value);
                var truoc = co.Where(x => x.DiemTruoc.HasValue).ToList();
                kq.ChiSo.Add(new MODELChiSo { Ma = "HIEUSUAT", Ten = "Hiệu suất nhân viên", Kieu = "diem", GiaTri = Math.Round(tb, 1), SoSanh = truoc.Count > 0 ? Math.Round((decimal)truoc.Average(x => x.DiemTruoc!.Value), 1) : null, SoSanhVoi = "tháng trước", LienKet = "/Payroll/Index" });
                var thap = co.Count(x => x.Hang == "D");
                Mat("HIEUSUAT", "Hiệu suất", DiemTheo(tb, 40, 85), $"Điểm bình quân {tb:0.#}, {co.Count(x => x.Hang == "A")} người hạng A" + (thap > 0 ? $", {thap} người hạng D" : ""), "/Payroll/Index");
                kq.HieuSuat = co.GroupBy(x => string.IsNullOrWhiteSpace(x.PhongBan) ? "Chưa có phòng ban" : x.PhongBan).Select(g => new MODELDiem { Ten = g.Key, TyLe = Math.Round(g.Average(x => x.Diem!.Value), 1), So = g.Count(), So2 = g.Count(x => x.Hang == "D") }).OrderByDescending(x => x.TyLe).ToList();
            });

            Khoi("Công việc", duocXem("quanlycongvieccontroller"), () =>
            {
                var xong = (int)MODELS.COMMON.TrangThaiCongViec.HOANTHANH;
                var dang = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.TrangThaiId != xong).Select(x => x.DuKienDenNgay).ToList();
                if (dang.Count == 0) return;
                var qua = dang.Count(x => x.HasValue && x.Value.Date < homNay);
                kq.ChiSo.Add(new MODELChiSo { Ma = "VIEC", Ten = "Việc quá hạn", Kieu = "so", GiaTri = qua, SoSanh = dang.Count, SoSanhVoi = "đang làm", TangLaTot = false, LienKet = "/QuanLyCongViec/Index" });
                Mat("CONGVIEC", "Công việc", DiemTheo(qua * 100m / dang.Count, 60, 5), $"{qua}/{dang.Count} việc đang làm bị quá hạn", "/QuanLyCongViec/Index");
            });

            Khoi("Cảnh báo", true, () =>
            {
                var tm = BaoCaoThongMinh(duocXem, xemLoiNhuan);
                kq.CanhBao = tm.Data.NhanDinh.Where(x => x.MucDo is "bad" or "warn").Take(10).ToList();
            });
            if (kq.Mat.Count > 0)
            {
                // Lợi nhuận và công nợ quyết định sống còn nên nặng gấp đôi
                decimal Nang(string ma) => ma is "LOINHUAN" or "CONGNO" ? 2 : 1;
                kq.Diem = (int)Math.Round(kq.Mat.Sum(x => x.Diem * Nang(x.Ma)) / kq.Mat.Sum(x => Nang(x.Ma)));
                var yeu = kq.Mat.Where(x => x.MucDo == "bad").OrderBy(x => x.Diem).Select(x => x.Ten.ToLower()).ToList();
                kq.KetLuan = (kq.Diem >= 70 ? "Doanh nghiệp đang khoẻ" : kq.Diem >= 45 ? "Doanh nghiệp cần chú ý" : "Doanh nghiệp đang yếu") + (yeu.Count > 0 ? ". Cần xử lý trước: " + string.Join(", ", yeu) + "." : ".");
            }
            return response;
        }

        /* =========================================================
           PHƯƠNG ÁN TÀI CHÍNH HỢP ĐỒNG THEO QUY CHẾ
             Giá trị hợp đồng trước VAT − hoa hồng = DTCS; mỗi khoản chi chỉ thuộc một nhóm.
           ========================================================= */
        private static MODELDauViec[] Dv(params (string Ten, decimal TyLe)[] x) => x.Select(v => new MODELDauViec { Ten = v.Ten, TyLe = v.TyLe }).ToArray();

        public static readonly IReadOnlyList<MODELQuyCheTaiChinh> QUYCHE = new List<MODELQuyCheTaiChinh>
        {
            new() { Ma = "TUVAN", Ten = "Tư vấn", NhanSu = 15, TrucTiepChuan = 5, TrucTiepTran = 8, TrucTiepGom = "Công tác, đi lại, lưu trú; in ấn, hội thảo, địa điểm; dữ liệu, công cụ chuyên môn, thiết bị thuê riêng",
                DauViec = Dv(("Quản lý, kế hoạch, điều phối", 10), ("Khảo sát, thu thập yêu cầu", 15), ("Phân tích hiện trạng, yêu cầu", 20), ("Phương án, giải pháp, khuyến nghị", 25), ("Báo cáo, tài liệu, sản phẩm tư vấn", 20), ("Giải trình, chỉnh sửa, nghiệm thu", 10)).ToList() },
            new() { Ma = "COSAN", Ten = "Phần mềm có sẵn", NhanSu = 15, TrucTiepChuan = 8, TrucTiepTran = 12, TrucTiepGom = "Server, hosting, license, môi trường, thiết bị; đi lại, lưu trú; tài liệu, tổ chức chuyển giao",
                DauViec = Dv(("Khảo sát, xác nhận yêu cầu", 10), ("Cấu hình, tham số, tùy chỉnh", 25), ("Tích hợp, chuyển đổi dữ liệu", 20), ("Kiểm thử nội bộ, sửa lỗi", 15), ("Cài đặt, triển khai môi trường", 10), ("Hướng dẫn, hỗ trợ chuyển giao", 10), ("Quản lý, tài liệu, nghiệm thu", 10)).ToList() },
            new() { Ma = "MOI", Ten = "Phần mềm mới", NhanSu = 20, TrucTiepChuan = 12, TrucTiepTran = 18, TrucTiepGom = "Hạ tầng dev, test, server, license, component; dữ liệu, thiết bị; đi lại, lưu trú, tài liệu, địa điểm triển khai, chuyển giao",
                DauViec = Dv(("Khảo sát, phân tích, đặc tả", 15), ("Thiết kế kiến trúc, dữ liệu, giao diện", 15), ("Lập trình, chức năng, tích hợp", 35), ("Kiểm thử nội bộ, sửa lỗi", 15), ("Triển khai, dữ liệu, vận hành", 10), ("Quản lý, tài liệu, chuyển giao, nghiệm thu", 10)).ToList() },
            new() { Ma = "KIEMTHU", Ten = "Kiểm thử", NhanSu = 20, TrucTiepChuan = 7, TrucTiepTran = 10, TrucTiepGom = "Thiết bị test, tool, license; môi trường, test data, lab, hạ tầng chuyên dụng; đi lại, lưu trú",
                DauViec = Dv(("Yêu cầu, kế hoạch kiểm thử", 10), ("Test case, kịch bản, dữ liệu", 20), ("Chuẩn bị môi trường, công cụ", 10), ("Kiểm thử chức năng, tích hợp", 25), ("Kiểm thử phi chức năng, chuyên sâu", 15), ("Xác nhận lỗi, kiểm thử lại, hồi quy", 10), ("Báo cáo, quản lý, nghiệm thu", 10)).ToList() }
        };

        // Xét theo thứ tự, trúng mẫu nào trước thì thuộc nhóm đó; không trúng mẫu nào là chi trực tiếp
        public static readonly IReadOnlyList<string[]> MAU_QUYCHE = new List<string[]>
        {
            new[] { "HOAHONG", "hoa hồng|chiết khấu cho khách" },
            new[] { "THUE", "thuế|lệ phí|môn bài" },
            new[] { "KINHDOANH", "kinh doanh|proposal|demo|báo giá|hồ sơ thầu|hồ sơ dự thầu|đấu thầu|hồ sơ năng lực|tiếp khách|quà|trước hợp đồng|bán hàng" },
            new[] { "TRUCTIEP", "trực tiếp|văn phòng phẩm|công tác phí|đi lại|lưu trú|khách sạn|vé máy bay|thuê máy|thiết bị|server|hosting|license|in ấn|hội thảo" },
            new[] { "CHUNG", "chi phí chung|dùng chung|bộ máy|quản lý chung|văn phòng" },
            new[] { "NHANSU", "nhân sự|nhân công|nhân lực|lương|thù lao|thuê khoán|cộng tác viên|\\bctv\\b|thưởng|lập trình|kiểm thử|khảo sát|phân tích|thiết kế|cấu hình|tích hợp|cài đặt|triển khai|hướng dẫn|chuyển giao|nghiệm thu|test case|xác nhận lỗi|giải trình|phương án, giải pháp|báo cáo, tài liệu|báo cáo, quản lý|quản lý, kế hoạch|quản lý, tài liệu|yêu cầu, kế hoạch|chuẩn bị môi trường|nhập liệu|chỉnh lý|số hóa|số hoá|\\bscan" }
        };

        private static string? TimNhomQuyChe(string? v)
        {
            var t = (v ?? "").ToLower().Normalize(System.Text.NormalizationForm.FormC);
            foreach (var m in MAU_QUYCHE) if (System.Text.RegularExpressions.Regex.IsMatch(t, m[1])) return m[0];
            return null;
        }

        /// <summary>Xét nội dung khoản chi trước, không rõ mới xét tên nhóm việc</summary>
        public static string NhomQuyChe(string? noiDung, string? tenNhom = null) => TimNhomQuyChe(noiDung) ?? TimNhomQuyChe(tenNhom) ?? "TRUCTIEP";

        /// <summary>Loại hợp đồng theo mã, tên loại dự án; không thuộc bốn loại của quy chế thì trả null</summary>
        public static MODELQuyCheTaiChinh? QuyCheTheoLoai(string? ma, string? ten)
        {
            var m = (ma ?? "").Trim().ToLower(); var t = KhongDau(ten).ToLower();
            string? k = m switch { "pm" => "MOI", "tkm" => "COSAN", "kt" => "KIEMTHU", "tv" => "TUVAN", _ => null };
            k ??= t.Contains("kiem thu") ? "KIEMTHU" : t.Contains("tu van") ? "TUVAN" : t.Contains("phan mem") || t.Contains("website") ? (t.Contains("co san") || t.Contains("cho thue") || t.Contains("trien khai") ? "COSAN" : "MOI") : null;
            return k == null ? null : QUYCHE.First(x => x.Ma == k);
        }

        /* ---------- Cấu hình theo loại hợp đồng (DM_LOAIHOPDONG) và riêng từng dự án ----------
           Thứ tự áp dụng: riêng dự án, rồi loại hợp đồng, rồi mặc định của quy chế nhận theo tên loại.
           Lưu ở DM_QUYTRINHDUAN: MaQuyTrinh = "QUYCHE|<id loại hợp đồng hoặc dự án>|<mục>", TenQuyTrinh = nội dung, GhiChu = giá trị. */
        private const string TIEN_TO_CAUHINH = "QUYCHE|";
        private static readonly System.Globalization.CultureInfo SO_CHUAN = System.Globalization.CultureInfo.InvariantCulture;
        private static readonly (string Ma, string Ten, Func<MODELQuyCheTaiChinh, decimal> Lay, Action<MODELQuyCheTaiChinh, decimal> Dat)[] MUC_DINHMUC =
        {
            ("NHANSU", "Nhân sự triển khai, tối đa % DTCS", x => x.NhanSu, (x, v) => x.NhanSu = v),
            ("TRUCTIEPCHUAN", "Chi phí trực tiếp khác, chuẩn % DTCS", x => x.TrucTiepChuan, (x, v) => x.TrucTiepChuan = v),
            ("TRUCTIEPTRAN", "Chi phí trực tiếp khác, trần % DTCS", x => x.TrucTiepTran, (x, v) => x.TrucTiepTran = v),
            ("KINHDOANHCHUAN", "Chi phí kinh doanh, chuẩn % DTCS", x => x.KinhDoanhChuan, (x, v) => x.KinhDoanhChuan = v),
            ("KINHDOANHTRAN", "Chi phí kinh doanh, trần % DTCS", x => x.KinhDoanhTran, (x, v) => x.KinhDoanhTran = v),
            ("CHUNGCHUAN", "Chi phí chung, chuẩn % DTCS", x => x.ChungChuan, (x, v) => x.ChungChuan = v),
            ("CHUNGTRAN", "Chi phí chung, trần % DTCS", x => x.ChungTran, (x, v) => x.ChungTran = v),
            ("HOAHONGTU", "Hoa hồng tham chiếu từ % giá trị hợp đồng", x => x.HoaHongTu, (x, v) => x.HoaHongTu = v),
            ("HOAHONGDEN", "Hoa hồng tham chiếu đến % giá trị hợp đồng", x => x.HoaHongDen, (x, v) => x.HoaHongDen = v),
            ("VUOTGIAITRINH", "Đầu việc vượt chuẩn bao nhiêu % thì giải trình", x => x.VuotGiaiTrinh, (x, v) => x.VuotGiaiTrinh = v)
        };

        public sealed class BoCauHinh
        {
            internal Dictionary<Guid, DM_LOAIHOPDONG> Loai = new();
            internal Dictionary<Guid, MODELQuyCheTaiChinh> DinhMuc = new();
            internal Dictionary<Guid, string> QuyTrinhLoai = new();
            internal Dictionary<Guid, List<string>> HoSoLoai = new();

            public DM_LOAIHOPDONG? LoaiHopDong(Guid? id) => id is Guid i ? Loai.GetValueOrDefault(i) : null;
            public string? TenLoai(Guid? id) => LoaiHopDong(id)?.TenGoi;
            public string? QuyTrinh(Guid? loaiId) => loaiId is Guid i ? QuyTrinhLoai.GetValueOrDefault(i) : null;
            public List<string> HoSo(Guid? loaiId) => loaiId is Guid i ? HoSoLoai.GetValueOrDefault(i) ?? new List<string>() : new List<string>();

            public MODELQuyCheTaiChinh? CuaLoai(Guid? loaiId)
            {
                var l = LoaiHopDong(loaiId);
                return l == null ? null : DinhMuc.GetValueOrDefault(l.Id) ?? QuyCheTheoLoai(l.Ma, l.TenGoi);
            }
            public MODELQuyCheTaiChinh? TheoLoai(Guid? loaiHopDongId, string? maLoaiDuAn, string? tenLoaiDuAn) => CuaLoai(loaiHopDongId) ?? QuyCheTheoLoai(maLoaiDuAn, tenLoaiDuAn);
            public MODELQuyCheTaiChinh? CuaDuAn(Guid duAnId, Guid? loaiHopDongId, string? maLoaiDuAn, string? tenLoaiDuAn) => DinhMuc.GetValueOrDefault(duAnId) ?? TheoLoai(loaiHopDongId, maLoaiDuAn, tenLoaiDuAn);
        }

        public static BoCauHinh DocCauHinh(IUnitOfWork unitOfWork)
        {
            var bo = new BoCauHinh { Loai = unitOfWork.GetRepository<DM_LOAIHOPDONG>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id) };
            var dong = unitOfWork.GetRepository<DM_QUYTRINHDUAN>().GetAll(x => !x.IsDeleted && x.MaQuyTrinh.StartsWith(TIEN_TO_CAUHINH)).Select(x => new { x.MaQuyTrinh, x.TenQuyTrinh, x.GhiChu }).ToList()
                .Select(x => new { P = x.MaQuyTrinh.Split('|'), x.TenQuyTrinh, x.GhiChu }).Where(x => x.P.Length >= 3 && Guid.TryParse(x.P[1], out _)).ToList();
            foreach (var g in dong.GroupBy(x => Guid.Parse(x.P[1])))
            {
                var so = g.Where(x => x.P[2] != "DAUVIEC").GroupBy(x => x.P[2]).ToDictionary(x => x.Key, x => x.First());
                if (so.TryGetValue("QUYTRINH", out var qt) && !string.IsNullOrEmpty(qt.GhiChu)) bo.QuyTrinhLoai[g.Key] = qt.GhiChu;
                var hs = g.Where(x => x.P[2].StartsWith("HOSO")).Select(x => x.TenQuyTrinh).ToList();
                if (hs.Count > 0) bo.HoSoLoai[g.Key] = hs;
                if (!so.ContainsKey("NHANSU")) continue;
                var q = new MODELQuyCheTaiChinh { Ma = g.Key.ToString(), Nguon = bo.Loai.ContainsKey(g.Key) ? "LOAI" : "DUAN", Ten = bo.Loai.TryGetValue(g.Key, out var l) ? l.TenGoi : so.TryGetValue("TEN", out var t) ? t.TenQuyTrinh : "Riêng dự án" };
                foreach (var m in MUC_DINHMUC) if (so.TryGetValue(m.Ma, out var v) && decimal.TryParse(v.GhiChu, System.Globalization.NumberStyles.Number, SO_CHUAN, out var x)) m.Dat(q, x);
                if (so.TryGetValue("TRUCTIEPGOM", out var gom)) q.TrucTiepGom = gom.TenQuyTrinh;
                foreach (var v in g.Where(x => x.P[2] == "DAUVIEC" && x.P.Length == 4).OrderBy(x => x.P[3], StringComparer.Ordinal))
                {
                    var p = (v.GhiChu ?? "").Split('|');
                    decimal.TryParse(p[0], System.Globalization.NumberStyles.Number, SO_CHUAN, out var tl);
                    q.DauViec.Add(new MODELDauViec { Ten = v.TenQuyTrinh, TyLe = tl, DuKien = p.Length > 1 && decimal.TryParse(p[1], System.Globalization.NumberStyles.Number, SO_CHUAN, out var dk) ? dk : null });
                }
                bo.DinhMuc[g.Key] = q;
            }
            return bo;
        }

        public BaseResponse<MODELCauHinhHopDong> CauHinhHopDong(Guid? duAnId)
        {
            var response = new BaseResponse<MODELCauHinhHopDong>();
            try
            {
                var bo = DocCauHinh(_unitOfWork);
                var dem = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && x.LoaiHopDongId != null).Select(x => x.LoaiHopDongId!.Value).ToList().GroupBy(x => x).ToDictionary(g => g.Key, g => g.Count());
                var kq = new MODELCauHinhHopDong
                {
                    Sua = true, MacDinh = QUYCHE.ToList(),
                    Loai = bo.Loai.Values.OrderBy(x => x.ThuTuUuTien ?? int.MaxValue).ThenBy(x => x.TenGoi).Select(x => new MODELCauHinhLoai { Id = x.Id, Ma = x.Ma, Ten = x.TenGoi, SoDuAn = dem.GetValueOrDefault(x.Id), QuyChe = bo.CuaLoai(x.Id), QuyTrinh = bo.QuyTrinh(x.Id), HoSo = bo.HoSo(x.Id) }).ToList(),
                    QuyTrinh = REPONSITORY.DUAN.QUANLYDUAN.QUANLYDUANService.TenQuyTrinhChung().Concat(_unitOfWork.GetRepository<DM_KEHOACHMAU>().GetAll(x => !x.IsDeleted && x.IsActived).OrderBy(x => x.Sort).Select(x => new { x.Id, x.TenGoi }).ToList().Select(x => new MODELMaTen { Ma = "M:" + x.Id, Ten = "Mẫu: " + x.TenGoi })).ToList()
                };
                var coMau = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU>().GetAll(x => !x.IsDeleted).Select(x => x.LoaiHoSoId).ToList().ToHashSet();
                kq.HoSo = _unitOfWork.GetRepository<DM_LOAIHOSO>().GetAll(x => !x.IsDeleted).ToList().Where(x => coMau.Contains(x.Id)).OrderBy(x => x.TenGoi).Select(x => new MODELMaTen { Ma = x.TenGoi, Ten = x.TenGoi }).ToList();
                if (duAnId is Guid id)
                {
                    var d = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án");
                    var l = d.LoaiDuAnId is Guid lid ? _unitOfWork.GetRepository<DM_LOAIDUAN>().Find(x => x.Id == lid) : null;
                    kq.DuAn = new MODELCauHinhDuAn { DuAnId = id, TenDuAn = d.TenDuAn, LoaiHopDongId = d.LoaiHopDongId, LoaiDuAn = l?.TenGoi, DTCS = TachThue(d.GiaTriHD, d.TongDuToan).TruocThue, QuyChe = bo.CuaDuAn(id, d.LoaiHopDongId, l?.Ma, l?.TenGoi), TheoLoai = bo.TheoLoai(d.LoaiHopDongId, l?.Ma, l?.TenGoi) };
                }
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<string> LuuCauHinh(LuuCauHinhRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (request.LoaiHopDongId.HasValue == request.DuAnId.HasValue) throw new Exception("Chọn loại hợp đồng hoặc dự án để cấu hình.");
                var id = request.LoaiHopDongId ?? request.DuAnId!.Value;
                var now = DateTime.Now; var user = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";
                string ten;
                if (request.DuAnId.HasValue)
                {
                    var d = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án.");
                    ten = d.TenDuAn;
                    if (request.LoaiCuaDuAn is Guid loaiMoi && loaiMoi != Guid.Empty && loaiMoi != d.LoaiHopDongId)
                    {
                        if (!_unitOfWork.GetRepository<DM_LOAIHOPDONG>().GetAll(x => x.Id == loaiMoi && !x.IsDeleted).Any()) throw new Exception("Không tìm thấy loại hợp đồng.");
                        d.LoaiHopDongId = loaiMoi; d.NgaySua = now; d.NguoiSua = user;
                        _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Update(d);
                    }
                }
                else ten = _unitOfWork.GetRepository<DM_LOAIHOPDONG>().Find(x => x.Id == id && !x.IsDeleted)?.TenGoi ?? throw new Exception("Không tìm thấy loại hợp đồng.");

                var repo = _unitOfWork.GetRepository<DM_QUYTRINHDUAN>(); var dau = TIEN_TO_CAUHINH + id + "|";
                var cu = repo.GetAll(x => !x.IsDeleted && x.MaQuyTrinh.StartsWith(dau)).ToList().GroupBy(x => x.MaQuyTrinh).ToDictionary(g => g.Key, g => g.ToList());
                var moi = new Dictionary<string, (string Ten, string GiaTri)>();
                var q = request.VeMacDinh ? null : request.QuyChe;
                if (q != null)
                {
                    foreach (var m in MUC_DINHMUC)
                    {
                        var v = m.Lay(q);
                        if (v < 0 || v > 100) throw new Exception($"{m.Ten}: phải từ 0 đến 100.");
                        moi[m.Ma] = (m.Ten, v.ToString("0.####", SO_CHUAN));
                    }
                    if (q.TrucTiepChuan > q.TrucTiepTran || q.KinhDoanhChuan > q.KinhDoanhTran || q.ChungChuan > q.ChungTran) throw new Exception("Mức chuẩn không được lớn hơn mức trần.");
                    if (q.HoaHongTu > q.HoaHongDen) throw new Exception("Hoa hồng tham chiếu: mức từ lớn hơn mức đến.");
                    if ((q.TrucTiepGom ?? "").Length > 1000) throw new Exception("Nội dung chi trực tiếp quá dài.");
                    moi["TEN"] = (ten.Length > 1000 ? ten[..1000] : ten, "");
                    if (!string.IsNullOrWhiteSpace(q.TrucTiepGom)) moi["TRUCTIEPGOM"] = (q.TrucTiepGom.Trim(), "");
                    var dv = q.DauViec.Where(x => !string.IsNullOrWhiteSpace(x.Ten)).ToList();
                    if (dv.Count == 0) throw new Exception("Phải có ít nhất một đầu việc.");
                    if (dv.Count > 60) throw new Exception("Tối đa 60 đầu việc.");
                    if (dv.Any(x => x.Ten.Trim().Length > 500)) throw new Exception("Tên đầu việc quá dài.");
                    if (dv.Any(x => x.TyLe < 0 || x.TyLe > 100 || x.DuKien < 0 || x.DuKien > 100)) throw new Exception("Tỷ trọng đầu việc phải từ 0 đến 100.");
                    var trung = dv.GroupBy(x => x.Ten.Trim().ToLower()).FirstOrDefault(g => g.Count() > 1);
                    if (trung != null) throw new Exception("Đầu việc bị trùng: " + trung.First().Ten.Trim());
                    var tong = dv.Sum(x => x.TyLe);
                    if (tong > 100.0001m) throw new Exception($"Tổng tỷ trọng chuẩn {tong:0.##}% vượt 100% quỹ nhân sự.");
                    for (var i = 0; i < dv.Count; i++) moi["DAUVIEC|" + i.ToString("00")] = (dv[i].Ten.Trim(), dv[i].TyLe.ToString("0.####", SO_CHUAN) + (dv[i].DuKien.HasValue ? "|" + dv[i].DuKien!.Value.ToString("0.####", SO_CHUAN) : ""));
                }
                if (request.LoaiHopDongId.HasValue)
                {
                    if (!string.IsNullOrEmpty(request.QuyTrinh))
                    {
                        if (REPONSITORY.DUAN.QUANLYDUAN.QUANLYDUANService.TenQuyTrinhChung().All(x => x.Ma != request.QuyTrinh) && !(request.QuyTrinh.StartsWith("M:") && Guid.TryParse(request.QuyTrinh[2..], out _))) throw new Exception("Quy trình không hợp lệ.");
                        moi["QUYTRINH"] = ("Quy trình mặc định", request.QuyTrinh);
                    }
                    var hs = (request.HoSo ?? new List<string>()).Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim()).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
                    for (var i = 0; i < hs.Count; i++) moi["HOSO" + i.ToString("00")] = (hs[i], "");
                }
                // Ghi khác biệt: có rồi thì sửa, thiếu thì thêm, thừa thì bỏ
                foreach (var (muc, v) in moi)
                {
                    var ma = dau + muc;
                    if (cu.TryGetValue(ma, out var ds))
                    {
                        var e = ds[0];
                        if (e.TenQuyTrinh != v.Ten || (e.GhiChu ?? "") != v.GiaTri) { e.TenQuyTrinh = v.Ten; e.GhiChu = v.GiaTri; e.NgaySua = now; e.NguoiSua = user; repo.Update(e); }
                        foreach (var thua in ds.Skip(1)) { thua.IsDeleted = true; thua.NgayXoa = now; thua.NguoiXoa = user; repo.Update(thua); }
                        cu.Remove(ma);
                    }
                    else repo.Add(new DM_QUYTRINHDUAN { Id = Guid.NewGuid(), MaQuyTrinh = ma, TenQuyTrinh = v.Ten, GhiChu = v.GiaTri, NgayTao = now, NguoiTao = user, IsDeleted = false });
                }
                foreach (var thua in cu.Values.SelectMany(x => x)) { thua.IsDeleted = true; thua.NgayXoa = now; thua.NguoiXoa = user; repo.Update(thua); }
                _unitOfWork.Commit();
                response.Data = (q == null ? "Đã dùng lại mức mặc định cho " : "Đã lưu định mức cho ") + ten;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private static (decimal TruocThue, decimal Thue) TachThue(double? giaTri, double? duToan)
        {
            decimal g = (decimal)(giaTri ?? 0), d = (decimal)(duToan ?? 0);
            return d > 0 && d < g && d >= g * 0.85m ? (d, g - d) : (g, 0);
        }

        public BaseResponse<MODELPhuongAnTongHop> PhuongAnHopDong(Guid? duAnId, bool xemThucTe)
        {
            var response = new BaseResponse<MODELPhuongAnTongHop>();
            try
            {
                var kq = new MODELPhuongAnTongHop { QuyChe = QUYCHE.ToList(), Mau = MAU_QUYCHE.ToList() };
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && (duAnId == null ? x.GiaTriHD > 0 : x.Id == duAnId))
                    .Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.ChuDauTuId, x.HopDongSo, x.SoHopDong, x.TienDo, x.LoaiDuAnId, x.LoaiHopDongId, x.GiaTriHD, x.TongDuToan, x.NgayTao }).ToList();
                var cauHinh = DocCauHinh(_unitOfWork);
                kq.QuyChe.AddRange(cauHinh.DinhMuc.Values.Where(x => x.Nguon == "LOAI").OrderBy(x => x.Ten));
                var loai = _unitOfWork.GetRepository<DM_LOAIDUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.Ma, x.TenGoi }).ToList().ToDictionary(x => x.Id);
                var cdt = _unitOfWork.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenToChuc }).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
                var ids = duAn.Select(x => x.Id).ToHashSet();
                var keHoach = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().GetAll(x => !x.IsDeleted && (duAnId == null || x.DuAnId == duAnId)).ToList()
                    .Where(x => ids.Contains(x.DuAnId)).GroupBy(x => x.DuAnId).ToDictionary(g => g.Key, g => g.OrderByDescending(x => x.TrangThai == 2).ThenByDescending(x => x.PhienBan).ThenByDescending(x => x.NgaySua).First());
                var khId = keHoach.Values.Select(x => x.Id).ToHashSet();
                var dong = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().GetAll(x => !x.IsDeleted).Select(x => new { x.KeHoachId, x.NhomViecId, x.NoiDungChi, x.ThanhTien }).ToList().Where(x => khId.Contains(x.KeHoachId)).ToLookup(x => x.KeHoachId);
                var nhomViec = _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                foreach (var x in _unitOfWork.GetRepository<DM_LOAICONGVIEC>().GetAll().Select(x => new { x.Id, x.TenGoi }).ToList()) nhomViec.TryAdd(x.Id, x.TenGoi);
                string Nhom(Guid id, string? noiDung) => NhomQuyChe(noiDung, nhomViec.GetValueOrDefault(id));

                // Thực chi: phiếu chi đã duyệt xếp theo phân loại, hạng mục, nội dung; công của nhân sự cố định lấy từ báo cáo lợi nhuận
                var thuc = new Dictionary<Guid, Dictionary<string, decimal>>();
                var loiNhuan = new Dictionary<Guid, MODELLoiNhuanDuAn>();
                if (xemThucTe)
                {
                    loiNhuan = LoiNhuanMotNam().DuAn.GroupBy(x => x.DuAnId).ToDictionary(g => g.Key, g => g.First());
                    foreach (var x in MoiKhoanChi(_unitOfWork, duAnId).Where(x => x.Tinh && ids.Contains(x.DuAnId)))
                    {
                        var n = NhomQuyChe($"{x.Nhom} {x.NoiDung}");
                        if (!thuc.TryGetValue(x.DuAnId, out var d)) thuc[x.DuAnId] = d = new Dictionary<string, decimal>();
                        d[n] = d.GetValueOrDefault(n) + x.SoTien;
                    }
                }

                foreach (var x in duAn)
                {
                    var l = x.LoaiDuAnId is Guid lid ? loai.GetValueOrDefault(lid) : null;
                    var qc = cauHinh.CuaDuAn(x.Id, x.LoaiHopDongId, l?.Ma, l?.TenGoi);
                    if (qc != null && kq.QuyChe.All(q => q.Ma != qc.Ma)) kq.QuyChe.Add(qc);
                    var kh = keHoach.GetValueOrDefault(x.Id);
                    var theoNhom = (kh == null ? Enumerable.Empty<(string N, decimal T)>() : dong[kh.Id].Select(d => (N: Nhom(d.NhomViecId, d.NoiDungChi), T: (decimal)d.ThanhTien))).GroupBy(d => d.N).ToDictionary(g => g.Key, g => g.Sum(d => d.T));
                    if (kh?.ChiPhiThuong > 0) theoNhom["NHANSU"] = theoNhom.GetValueOrDefault("NHANSU") + (decimal)kh.ChiPhiThuong.Value;
                    var tt = thuc.GetValueOrDefault(x.Id) ?? new Dictionary<string, decimal>();
                    var pa = new MODELPhuongAnHopDong
                    {
                        DuAnId = x.Id, MaDuAn = x.MaDuAn, TenDuAn = x.TenDuAn, ChuDauTu = x.ChuDauTuId is Guid cid ? cdt.GetValueOrDefault(cid, x.ChuDauTu ?? "") : x.ChuDauTu, SoHopDong = string.IsNullOrWhiteSpace(x.HopDongSo) ? x.SoHopDong : x.HopDongSo,
                        TienDo = x.TienDo ?? 0, MaLoai = qc?.Ma, Loai = cauHinh.TenLoai(x.LoaiHopDongId) ?? qc?.Ten ?? l?.TenGoi ?? "Chưa phân loại", LoaiHopDongId = x.LoaiHopDongId, NguonQuyChe = qc?.Nguon, GiaTri = TachThue(x.GiaTriHD, x.TongDuToan).TruocThue, CoKeHoach = kh != null,
                        HoaHong = Math.Max(theoNhom.GetValueOrDefault("HOAHONG"), tt.GetValueOrDefault("HOAHONG")), DaThu = xemThucTe ? loiNhuan.GetValueOrDefault(x.Id)?.DaThu ?? 0 : null
                    };
                    void Them(string ma, string ten, decimal? chuan, decimal? tran)
                    {
                        var n = new MODELNhomPhuongAn { Ma = ma, Ten = ten, KeHoach = theoNhom.GetValueOrDefault(ma), Chuan = chuan.HasValue ? Math.Round(pa.DTCS * chuan.Value / 100) : null, Tran = tran.HasValue ? Math.Round(pa.DTCS * tran.Value / 100) : null };
                        if (xemThucTe) n.ThucTe = tt.GetValueOrDefault(ma) + (ma == "NHANSU" ? loiNhuan.GetValueOrDefault(x.Id)?.NhanCong ?? 0 : 0);
                        var lon = Math.Max(n.KeHoach, n.ThucTe ?? 0);
                        if (n.Tran.HasValue && lon > n.Tran + 1) { n.MucDo = "bad"; pa.NhanXet.Add($"{ten} {(n.ThucTe > n.Tran + 1 ? "thực chi" : "kế hoạch")} vượt trần {Tien(lon - n.Tran.Value)}, phải được phê duyệt trước khi cam kết hoặc chi"); }
                        else if (n.Chuan.HasValue && lon > n.Chuan + 1) { n.MucDo = "warn"; pa.NhanXet.Add($"{ten} vượt chuẩn {Tien(lon - n.Chuan.Value)}, cần giải trình và cập nhật phương án"); }
                        pa.Nhom.Add(n);
                    }
                    // Nhân sự là mức tối đa nên chuẩn bằng trần
                    Them("NHANSU", "Nhân sự triển khai", qc?.NhanSu, qc?.NhanSu);
                    Them("TRUCTIEP", "Chi phí trực tiếp khác", qc?.TrucTiepChuan, qc?.TrucTiepTran);
                    Them("KINHDOANH", "Chi phí kinh doanh", qc?.KinhDoanhChuan, qc?.KinhDoanhTran);
                    Them("CHUNG", "Chi phí chung", qc?.ChungChuan, qc?.ChungTran);
                    Them("THUE", "Thuế và phí", null, null);
                    var hhDen = qc?.HoaHongDen ?? 30; if (pa.GiaTri > 0 && pa.HoaHong > pa.GiaTri * hhDen / 100) pa.NhanXet.Add($"Hoa hồng {pa.HoaHong / pa.GiaTri * 100:0.#}% giá trị hợp đồng, cao hơn mức tham chiếu {(qc?.HoaHongTu ?? 25):0.##}-{hhDen:0.##}%");
                    if (kh == null) pa.NhanXet.Add("Chưa lập kế hoạch chi phí");
                    if (pa.LaiKeHoach < 0) pa.NhanXet.Add($"Phương án lỗ {Tien(-pa.LaiKeHoach)}");
                    if (pa.LaiThucTe < 0) pa.NhanXet.Add($"Thực tế đang lỗ {Tien(-pa.LaiThucTe.Value)}");
                    pa.MucDo = qc == null ? "khong" : pa.Nhom.Any(n => n.MucDo == "bad") || pa.LaiKeHoach < 0 || pa.LaiThucTe < 0 ? "bad" : pa.Nhom.Any(n => n.MucDo == "warn") ? "warn" : kh == null ? "thieu" : "ok";
                    kq.HopDong.Add(pa);
                }
                var thuTu = new[] { "bad", "warn", "thieu", "ok", "khong" };
                kq.HopDong = kq.HopDong.OrderBy(x => Array.IndexOf(thuTu, x.MucDo)).ThenByDescending(x => x.GiaTri).ToList();
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /* =========================================================
           SỔ THEO DÕI CÔNG TY – mỗi trang giữ đúng cột của bảng tính công ty đang dùng,
           số liệu lấy từ các chức năng có sẵn, trang nào không có quyền thì không trả về
           ========================================================= */
        private const int TOIDA_DONG = 5000;
        private const decimal HOADON_LON = 20_000_000m;

        public BaseResponse<List<MODELTrangSo>> SoTheoDoi(DateTime? tuNgay, DateTime? denNgay, Func<string, bool> duocXem, bool xemLoiNhuan, bool xemLuong)
        {
            var response = new BaseResponse<List<MODELTrangSo>> { Data = new List<MODELTrangSo>() };
            var den = (denNgay ?? DateTime.Today).Date;
            var tu = (tuNgay ?? new DateTime(den.Year, 1, 1)).Date;
            if (tu > den) { response.Error = true; response.Message = "Từ ngày phải trước đến ngày."; return response; }
            var het = den.AddDays(1); var homNay = DateTime.Today;
            bool TrongKy(DateTime? d) => d >= tu && d < het;
            void Trang(string ma, string ten, bool duoc, string cot, Action<MODELTrangSo, Action<bool, object?[]>> lay)
            {
                if (!duoc) return;
                // Cột viết "Tên:kiểu:rộng", kiểu mặc định là chữ
                var t = new MODELTrangSo { Ma = ma, Ten = ten, Cot = cot.Split('|').Select(x => x.Split(':')).Select(x => new MODELCotSo { Ten = x[0], Kieu = x.Length > 1 && x[1] != "" ? x[1] : "chu", Rong = x.Length > 2 ? int.Parse(x[2]) : 120 }).ToList() };
                try { lay(t, (dam, o) => t.Dong.Add(new MODELDongSo { O = o.ToList(), Dam = dam })); }
                catch (Exception ex) { t.GhiChu = "Không đọc được: " + ex.Message; response.Message = string.IsNullOrEmpty(response.Message) ? ten + ": " + ex.Message : response.Message + " | " + ten + ": " + ex.Message; }
                t.TongDong = t.Dong.Count;
                if (t.Dong.Count > TOIDA_DONG) { t.Dong = t.Dong.Take(TOIDA_DONG).ToList(); t.GhiChu = $"Chỉ lấy {TOIDA_DONG:n0} trong {t.TongDong:n0} dòng, hãy thu hẹp khoảng ngày"; }
                response.Data.Add(t);
            }

            // ----- Danh mục dùng chung, chỉ đọc khi có trang cần tới
            var duAn = new Lazy<Dictionary<Guid, DUAN_QUANLYDUAN>>(() => _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id));
            var tinh = new Lazy<Dictionary<Guid, string>>(() => _unitOfWork.GetRepository<SYS_TINHTHANH>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.Ten }).ToList().ToDictionary(x => x.Id, x => x.Ten ?? ""));
            var cdt = new Lazy<Dictionary<Guid, DM_CHUDAUTU>>(() => _unitOfWork.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id));
            var loaiDa = new Lazy<Dictionary<Guid, string>>(() => _unitOfWork.GetRepository<DM_LOAIDUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.Ma, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => string.IsNullOrWhiteSpace(x.Ma) ? x.TenGoi : x.Ma!));
            var nguoi = new Lazy<Dictionary<Guid, string>>(() => _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().Select(x => new { x.Id, x.HoLot, x.Ten }).ToList().ToDictionary(x => x.Id, x => (x.HoLot + " " + x.Ten).Trim()));
            var tk = new Lazy<Dictionary<Guid, string>>(() => _unitOfWork.GetRepository<DM_TAIKHOANKETOAN>().GetAll().Select(x => new { x.Id, x.MaTaiKhoan }).ToList().ToDictionary(x => x.Id, x => x.MaTaiKhoan.Trim()));
            string Ten(Guid? id) => id.HasValue ? nguoi.Value.GetValueOrDefault(id.Value, "") : "";
            string Tk(Guid? id) => id.HasValue ? tk.Value.GetValueOrDefault(id.Value, "") : "";
            DUAN_QUANLYDUAN? Da(Guid? id) => id.HasValue ? duAn.Value.GetValueOrDefault(id.Value) : null;
            string Tinh(DUAN_QUANLYDUAN? d) => d?.TinhThanhId is Guid id ? tinh.Value.GetValueOrDefault(id, "") : "";
            string Cdt(DUAN_QUANLYDUAN? d) => d?.ChuDauTuId is Guid id && cdt.Value.TryGetValue(id, out var k) ? k.TenToChuc : d?.ChuDauTu ?? "";
            string Loai(DUAN_QUANLYDUAN? d) => d?.LoaiDuAnId is Guid id ? loaiDa.Value.GetValueOrDefault(id, "") : "";
            var thu = new Lazy<List<(Guid Id, Guid DuAnId, string? So, DateTime Ngay, string NoiDung, decimal Tien, bool Duyet, string? NguoiNop, int Ck)>>(() =>
                _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.DuAnId, x.SoPhieu, x.NgayChungTu, x.NgayTao, x.NoiDungThu, x.LyDo, x.TongThu, x.IsDuyet, x.NguoiNopTien, x.IsChuyenKhoan, x.PhuongThucThanhToan }).ToList()
                    .Select(x => (x.Id, x.DuAnId, x.SoPhieu, x.NgayChungTu ?? x.NgayTao, string.IsNullOrWhiteSpace(x.NoiDungThu) ? x.LyDo ?? "" : x.NoiDungThu, x.TongThu ?? 0, x.IsDuyet == true, x.NguoiNopTien, x.IsChuyenKhoan == true || x.PhuongThucThanhToan == 1 ? 1 : 0)).ToList());
            var chi = new Lazy<List<TAICHINH_QUANLYCHI>>(() => _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted).ToList());
            DateTime NgayChi(TAICHINH_QUANLYCHI x) => x.NgayChungTu ?? x.NgayTao;
            var daThu = new Lazy<Dictionary<Guid, decimal>>(() => thu.Value.Where(x => x.Duyet).GroupBy(x => x.DuAnId).ToDictionary(g => g.Key, g => g.Sum(x => x.Tien)));
            var daChi = new Lazy<Dictionary<Guid, decimal>>(() => chi.Value.Where(x => x.IsDuyet == true).GroupBy(x => x.DuAnId).ToDictionary(g => g.Key, g => g.Sum(x => x.TongTien ?? 0)));
            var xong = (int)MODELS.COMMON.TrangThaiCongViec.HOANTHANH;
            bool xemViec = duocXem("quanlycongvieccontroller"), xemDuAn = duocXem("quanlyduancontroller"), xemThu = duocXem("quanlythucontroller"), xemChi = duocXem("quanlychicontroller"),
                xemTaiSan = duocXem("thongtintaisancontroller"), xemNhanSu = duocXem("thongtinnhansucontroller");

            // ----- 1. Kiểm cuối tháng: các đầu việc phải chốt, máy tự đếm
            Trang("KIEMTHANG", "Kiểm cuối tháng", true, "STT:so:50|Việc phải chốt::300|Kết quả::420|Hạn::150|Tình trạng::110", (t, _) =>
            {
                var thang = new DateTime(den.Year, den.Month, 1); var toi = thang.AddMonths(1); var sau = toi;
                var stt = 0;
                void Muc(bool duoc, string viec, string han, Func<(string KetQua, string MucDo)> xem)
                {
                    if (!duoc) return;
                    var (kq, muc) = xem();
                    t.Dong.Add(new MODELDongSo { MucDo = muc, O = new List<object?> { ++stt, viec, kq, han, muc == "ok" ? "Đạt" : muc == "bad" ? "Phải xử lý" : muc == "warn" ? "Còn treo" : "Theo dõi" } });
                }
                t.GhiChu = $"Tháng {thang:MM/yyyy}";
                Muc(xemLuong, "Chốt chấm công, giờ OT", $"{sau:01/MM/yyyy}", () =>
                {
                    var ot = _unitOfWork.GetRepository<HR_TANGCA_THANG>().GetAll(x => !x.IsDeleted && x.Nam == thang.Year && x.Thang == thang.Month).Select(x => new { x.TrangThaiDuyet, x.SoGioOT, x.SoGioOTWeekend }).ToList();
                    var cho = ot.Count(x => x.TrangThaiDuyet != 2);
                    return ($"{ot.Sum(x => x.SoGioOT + x.SoGioOTWeekend):0.#} giờ OT, {cho} dòng chưa duyệt", cho == 0 ? "ok" : "warn");
                });
                Muc(xemLuong, "Bảng lương tháng", $"{sau:04/MM/yyyy}", () =>
                {
                    var l = _unitOfWork.GetRepository<HR_BANGLUONG_THANG>().GetAll(x => !x.IsDeleted && x.Nam == thang.Year && x.Thang == thang.Month).Select(x => x.TrangThaiDuyet).ToList();
                    return l.Count == 0 ? ("Chưa tính lương", homNay >= sau.AddDays(3) ? "bad" : "warn") : ($"{l.Count} người, đã chốt {l.Count(x => x >= 2)}, đã chi {l.Count(x => x == 3)}", l.All(x => x == 3) ? "ok" : "warn");
                });
                Muc(xemLuong, "Công cộng tác viên, thuê khoán", $"{sau:15/MM/yyyy}", () =>
                {
                    var ctv = _unitOfWork.GetRepository<HR_CHITAMUNG_NHANSU>().GetAll(x => !x.IsDeleted && x.Nam == thang.Year && x.Thang == thang.Month).Select(x => x.SoTien).ToList();
                    return ctv.Count == 0 ? ("Chưa có bảng chi cộng tác viên", "info") : ($"{ctv.Count} dòng, {Tien(ctv.Sum())}", "info");
                });
                Muc(duocXem("quanlytamungcontroller"), "Tạm ứng đã chi chưa thanh toán", "Cuối tháng", () =>
                {
                    var ds = TamUngChuaThanhToan(_unitOfWork);
                    return ds.Count == 0 ? ("Không còn tạm ứng treo", "ok") : ($"{ds.Count} khoản, {Tien(ds.Sum(x => x.Tien))}: " + string.Join(", ", ds.GroupBy(x => x.Nguoi).OrderByDescending(g => g.Sum(x => x.Tien)).Take(5).Select(g => g.Key + " " + Tien(g.Sum(x => x.Tien)))), "bad");
                });
                Muc(xemChi, "Khoản chi phát sinh chưa duyệt", "Cuối tháng", () =>
                {
                    var ds = chi.Value.Where(x => x.IsDuyet != true && NgayChi(x) < toi).ToList();
                    return ds.Count == 0 ? ("Không có phiếu chi treo", "ok") : ($"{ds.Count} phiếu, {Tien(ds.Sum(x => x.TongTien ?? 0))}", "warn");
                });
                Muc(xemThu, "Phiếu thu chưa duyệt", "Cuối tháng", () =>
                {
                    var ds = thu.Value.Where(x => !x.Duyet && x.Ngay < toi).ToList();
                    return ds.Count == 0 ? ("Không có phiếu thu treo", "ok") : ($"{ds.Count} phiếu, {Tien(ds.Sum(x => x.Tien))}", "warn");
                });
                Muc(xemChi, "Chi từ 20 triệu: hợp đồng và chuyển khoản", "Cuối tháng", () =>
                {
                    var ds = chi.Value.Where(x => NgayChi(x) >= thang && NgayChi(x) < toi && (x.TongTien ?? 0) >= HOADON_LON && !LaPhieuLuong(x.SoPhieu)).ToList();
                    var loi = ds.Where(x => x.PhuongThucThanhToan == 2 || string.IsNullOrWhiteSpace(x.SoHopDong)).ToList();
                    return loi.Count == 0 ? ($"{ds.Count} phiếu, đều đủ", "ok") : ($"{loi.Count}/{ds.Count} phiếu thiếu số hợp đồng hoặc chi tiền mặt: " + string.Join(", ", loi.Take(6).Select(x => x.SoPhieu)), "bad");
                });
                Muc(xemDuAn, "Hồ sơ dự án còn phải thu tiền", "Cuối tháng", () =>
                {
                    var ds = duAn.Value.Values.Where(x => (decimal)(x.GiaTriHD ?? 0) - daThu.Value.GetValueOrDefault(x.Id) > 0 && (x.HoanThanh_NgayNghiemThu ?? x.ThoiGianKetThuc) < het).ToList();
                    return ds.Count == 0 ? ("Không có dự án đến hạn thu", "ok") : ($"{ds.Count} dự án, {Tien(ds.Sum(x => (decimal)(x.GiaTriHD ?? 0) - daThu.Value.GetValueOrDefault(x.Id)))}", "bad");
                });
                Muc(xemDuAn, "Tiến độ dự án so với kế hoạch", "Cuối tháng", () =>
                {
                    var dang = duAn.Value.Values.Where(x => (x.TienDo ?? 0) < 100 && x.ThoiGianBatDau < homNay && x.ThoiGianKetThuc > x.ThoiGianBatDau).ToList();
                    var cham = dang.Where(x => (x.TienDo ?? 0) + 10 < Math.Min(100, (homNay - x.ThoiGianBatDau!.Value).TotalDays / (x.ThoiGianKetThuc!.Value - x.ThoiGianBatDau.Value).TotalDays * 100)).ToList();
                    return ($"{dang.Count} dự án đang làm, {cham.Count} chậm hơn kế hoạch" + (cham.Count > 0 ? ": " + string.Join(", ", cham.Take(5).Select(x => x.MaDuAn ?? x.TenDuAn)) : ""), cham.Count == 0 ? "ok" : "warn");
                });
                Muc(duocXem("quanlyvanbancontroller") || xemDuAn, "Văn bản đi, đến", "Cuối tháng", () =>
                {
                    var n = _unitOfWork.GetRepository<DUAN_QUANLYVANBAN>().GetAll(x => !x.isDeleted && x.NgayTao >= thang && x.NgayTao < toi).Count();
                    return ($"{n} văn bản ghi trong tháng", "info");
                });
                Muc(xemTaiSan, "Giao nhận tài sản", "Cuối tháng", () =>
                {
                    var ds = _unitOfWork.GetRepository<THONGTINTAISAN_CHUYENGIAO>().GetAll(x => !x.IsDeleted && x.NgayGiao < toi).Select(x => new { x.NgayGiao, x.IsXacNhan }).ToList();
                    var cho = ds.Count(x => !x.IsXacNhan);
                    return ($"{ds.Count(x => x.NgayGiao >= thang)} lượt trong tháng, {cho} chưa xác nhận", cho == 0 ? "ok" : "warn");
                });
                Muc(xemNhanSu, "Nhân sự tăng trong tháng", "Cuối tháng", () =>
                {
                    var n = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => !x.IsDeleted && x.NgayVaoCty >= thang && x.NgayVaoCty < toi).Count();
                    return ($"{n} người vào công ty", "info");
                });
                Muc(xemViec, "Việc quá hạn chưa xong", "Hằng ngày", () =>
                {
                    var n = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.TrangThaiId != xong && x.DuKienDenNgay < homNay).Count();
                    return n == 0 ? ("Không có việc quá hạn", "ok") : ($"{n} việc", "bad");
                });
            });

            // ----- 2. Việc và kết quả
            Trang("VIEC", "Việc và kết quả", xemViec, "STT:so:50|Tỉnh|CĐT::160|Người thực hiện::150|Tên dự án, công việc::420|Mã dự án|Start:ngay:100|Stop:ngay:100|Hoàn thành::130|Ghi chú::260", (t, ghi) =>
            {
                var ds = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && ((x.DuKienTuNgay ?? x.NgayTao) < het && ((x.DuKienDenNgay ?? x.NgayTao) >= tu || x.TrangThaiId != xong)))
                    .Select(x => new { x.TenCongViec, x.DuAnId, x.NguoiThucHienId, x.DuKienTuNgay, x.DuKienDenNgay, x.TrangThaiId, x.NgayHoanThanh, x.TienDo, x.KetQuaCongViec, x.GhiChu }).Take(TOIDA_DONG * 2).ToList();
                var stt = 0;
                foreach (var g in ds.GroupBy(x => x.DuAnId).OrderBy(g => Da(g.Key)?.TenDuAn ?? "~"))
                {
                    var d = Da(g.Key);
                    ghi(true, new object?[] { null, Tinh(d), Cdt(d), "", d?.TenDuAn ?? "Việc chung", d?.MaDuAn, null, null, $"{g.Count(x => x.TrangThaiId == xong)}/{g.Count()} việc", null });
                    foreach (var x in g.OrderBy(x => x.TrangThaiId == xong).ThenBy(x => x.DuKienDenNgay))
                        ghi(false, new object?[] { ++stt, "", "", Ten(x.NguoiThucHienId), x.TenCongViec, "", x.DuKienTuNgay, x.DuKienDenNgay,
                            x.TrangThaiId == xong ? "Xong" + (x.NgayHoanThanh.HasValue ? $" {x.NgayHoanThanh:dd/MM}" : "") : x.DuKienDenNgay < homNay ? $"Trễ {(homNay - x.DuKienDenNgay!.Value.Date).Days} ngày" : $"{x.TienDo ?? 0:0}%", KhongHtml(x.KetQuaCongViec ?? x.GhiChu) });
                }
            });

            // ----- 3. Báo cáo sản phẩm, giờ công theo người
            Trang("BCTUAN", "Báo cáo công việc", xemViec, "STT:so:50|Người thực hiện::160|Nhóm việc::180|Ngày:ngay:100|Sản phẩm đầu ra::380|Số giờ công:so:100|Chi tiết, vướng mắc::280|Trạng thái::110", (t, ghi) =>
            {
                var ct = (from x in _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.IsDeleted != true && x.NgayHoanThanh >= tu && x.NgayHoanThanh < het)
                          join v in _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted) on x.CongViecId equals v.Id
                          select new { x.TenCongViecCon, x.NgayHoanThanh, x.SoGioCong, x.IsOT, x.LyDoOT, v.NguoiThucHienId, v.DuAnId, v.TrangThaiId }).Take(TOIDA_DONG * 2).ToList();
                var stt = 0;
                foreach (var g in ct.GroupBy(x => Ten(x.NguoiThucHienId)).OrderBy(g => g.Key, StringComparer.CurrentCulture))
                {
                    ghi(true, new object?[] { null, g.Key == "" ? "Chưa giao" : g.Key, "", null, $"{g.Count()} sản phẩm", Math.Round(g.Sum(x => x.SoGioCong ?? 0), 1), $"OT {g.Where(x => x.IsOT).Sum(x => x.SoGioCong ?? 0):0.#} giờ", "" });
                    foreach (var x in g.OrderBy(x => x.NgayHoanThanh)) ghi(false, new object?[] { ++stt, "", Da(x.DuAnId)?.TenDuAn, x.NgayHoanThanh, KhongHtml(x.TenCongViecCon), x.SoGioCong, x.IsOT ? "OT" + (string.IsNullOrWhiteSpace(x.LyDoOT) ? "" : ": " + KhongHtml(x.LyDoOT)) : "", x.TrangThaiId == xong ? "Xong" : "Đang làm" });
                }
            });

            // ----- 4. Hợp đồng
            Trang("HOPDONG", "Hợp đồng", xemDuAn, "STT:so:50|Loại HĐ::110|Năm:so:60|Tỉnh|CĐT::200|Tên dự án::320|Mã dự án|Giá trị trước thuế:tien:130|Thuế GTGT:tien:110|Tổng giá trị HĐ:tien:130|Ngày nghiệm thu:ngay:110|Đã TT:tien:130|Còn phải TT:tien:130|Đơn vị ký::150|Số HĐ::150|Ngày HĐ:ngay:100|Thời gian thực hiện::140|Tình trạng::120|Người liên hệ::150|SĐT::110", (t, ghi) =>
            {
                var ds = duAn.Value.Values.Where(x => TrongKy(x.KyNgay ?? x.NgayBatDau ?? x.NgayTao)).OrderBy(x => x.KyNgay ?? x.NgayBatDau ?? x.NgayTao).ToList();
                // Tổng dự toán là giá trước thuế khi nhỏ hơn giá trị hợp đồng không quá 15%
                (decimal Truoc, decimal Thue) Tach(DUAN_QUANLYDUAN x) => TachThue(x.GiaTriHD, x.TongDuToan);
                ghi(true, new object?[] { null, $"{ds.Count} hợp đồng", null, "", "", "Cộng", "", ds.Sum(x => Tach(x).Truoc), ds.Sum(x => Tach(x).Thue), ds.Sum(x => (decimal)(x.GiaTriHD ?? 0)), null, ds.Sum(x => daThu.Value.GetValueOrDefault(x.Id)), ds.Sum(x => Math.Max(0, (decimal)(x.GiaTriHD ?? 0) - daThu.Value.GetValueOrDefault(x.Id))), "", "", null, "", "", "", "" });
                var stt = 0;
                foreach (var x in ds)
                {
                    var k = x.ChuDauTuId is Guid id ? cdt.Value.GetValueOrDefault(id) : null; var (truoc, thue) = Tach(x); var tra = daThu.Value.GetValueOrDefault(x.Id);
                    DateTime? bd = x.NgayBatDau ?? x.ThoiGianBatDau, kt = x.NgayBanGiao ?? x.ThoiGianKetThuc;
                    ghi(false, new object?[] { ++stt, Loai(x), (x.KyNgay ?? x.NgayBatDau ?? x.NgayTao).Year, Tinh(x), Cdt(x), x.TenDuAn, x.MaDuAn, truoc, thue, (decimal)(x.GiaTriHD ?? 0), x.HoanThanh_NgayNghiemThu, tra, Math.Max(0, (decimal)(x.GiaTriHD ?? 0) - tra),
                        x.DonViKyHD, string.IsNullOrWhiteSpace(x.HopDongSo) ? x.SoHopDong : x.HopDongSo, x.KyNgay, bd.HasValue && kt.HasValue ? $"{(kt.Value.Date - bd.Value.Date).Days + 1} ngày" : "", $"{x.TienDo ?? 0:0}%", k?.NguoiLienHe, k?.SoLienHe });
                }
            });

            // ----- 5. Hồ sơ thu tiền
            Trang("HSTHU", "Hồ sơ thu tiền", xemDuAn && xemThu, "STT:so:50|Tỉnh|CĐT::200|Người trực tiếp::150|Tên dự án::320|Số tiền còn thu:tien:140|Hạn thu:ngay:100|Số hồ sơ:so:80|Cần làm::280", (t, ghi) =>
            {
                var hoSo = _unitOfWork.GetRepository<DUAN_HOSODUAN>().GetAll(x => !x.IsDeleted).Select(x => x.DuAnId).ToList().GroupBy(x => x).ToDictionary(g => g.Key, g => g.Count());
                var ds = duAn.Value.Values.Select(x => (Da: x, Con: (decimal)(x.GiaTriHD ?? 0) - daThu.Value.GetValueOrDefault(x.Id))).Where(x => x.Con > 0).OrderBy(x => x.Da.HoanThanh_NgayNghiemThu ?? x.Da.ThoiGianKetThuc ?? DateTime.MaxValue).ToList();
                ghi(true, new object?[] { null, "", "", "", $"{ds.Count} dự án còn phải thu", ds.Sum(x => x.Con), null, null, "" });
                var stt = 0;
                foreach (var (d, con) in ds)
                {
                    var han = d.HoanThanh_NgayNghiemThu ?? d.ThoiGianKetThuc; var hs = hoSo.GetValueOrDefault(d.Id); var tra = daThu.Value.GetValueOrDefault(d.Id);
                    var lam = new List<string>();
                    if (hs == 0) lam.Add("lập hồ sơ thanh toán");
                    if (d.KyNgay == null && string.IsNullOrWhiteSpace(d.HopDongSo)) lam.Add("bổ sung hợp đồng");
                    if (tra == 0 && han >= homNay) lam.Add("đề nghị tạm ứng");
                    if (han < homNay) lam.Add($"đòi công nợ, quá hạn {(homNay - han!.Value.Date).Days} ngày");
                    if (thu.Value.Any(x => x.DuAnId == d.Id && !x.Duyet)) lam.Add("duyệt phiếu thu đang treo");
                    ghi(false, new object?[] { ++stt, Tinh(d), Cdt(d), Ten(d.NguoiChuTriId), d.TenDuAn, con, han, hs, lam.Count == 0 ? "theo tiến độ" : string.Join(", ", lam) });
                }
            });

            // ----- 6. Tổng thu, 7. Thu chi theo dự án
            Trang("TONGTHU", "Tổng thu", xemLoiNhuan, "STT:so:50|Ngày thu gần nhất:ngay:110|Diễn giải::340|Mã có|Tổng gói:tien:140|Đã thu:tien:140|Còn phải thu:tien:140|Chi:tien:140|Lợi nhuận:tien:140|Ghi chú::200", (t, ghi) =>
            {
                var ds = duAn.Value.Values.Where(x => (x.GiaTriHD ?? 0) > 0 || daThu.Value.ContainsKey(x.Id)).Where(x => TrongKy(x.KyNgay ?? x.NgayBatDau ?? x.NgayTao) || thu.Value.Any(p => p.DuAnId == x.Id && p.Duyet && TrongKy(p.Ngay))).ToList();
                decimal G(DUAN_QUANLYDUAN x) => (decimal)(x.GiaTriHD ?? 0);
                ghi(true, new object?[] { null, null, "Cộng", "", ds.Sum(G), ds.Sum(x => daThu.Value.GetValueOrDefault(x.Id)), ds.Sum(x => Math.Max(0, G(x) - daThu.Value.GetValueOrDefault(x.Id))), ds.Sum(x => daChi.Value.GetValueOrDefault(x.Id)), ds.Sum(x => daThu.Value.GetValueOrDefault(x.Id) - daChi.Value.GetValueOrDefault(x.Id)), "" });
                var stt = 0;
                foreach (var x in ds.OrderByDescending(G))
                {
                    var p = thu.Value.Where(v => v.DuAnId == x.Id && v.Duyet).OrderBy(v => v.Ngay).ToList(); decimal tra = p.Sum(v => v.Tien), tieu = daChi.Value.GetValueOrDefault(x.Id);
                    ghi(false, new object?[] { ++stt, p.Count > 0 ? p[^1].Ngay : null, x.TenDuAn + (p.Count > 0 && G(x) > 0 ? $": thu {p.Count} đợt, {tra / G(x) * 100:0.#}%" : ""), x.MaDuAn, G(x), tra, Math.Max(0, G(x) - tra), tieu, tra - tieu, Cdt(x) });
                }
            });
            Trang("THUCHI", "Thu chi theo dự án", xemLoiNhuan, "STT:so:50|Ngày:ngay:100|Diễn giải::380|Mã|Tổng gói:tien:130|Thu:tien:130|Chi:tien:130|Lợi nhuận:tien:130|Chi tiết::240", (t, ghi) =>
            {
                var p = thu.Value.Where(x => x.Duyet && TrongKy(x.Ngay)).Select(x => (x.DuAnId, x.Ngay, x.NoiDung, x.So, Thu: x.Tien, Chi: 0m, ChiTiet: x.NguoiNop))
                    .Concat(chi.Value.Where(x => x.IsDuyet == true && TrongKy(NgayChi(x))).Select(x => (x.DuAnId, Ngay: NgayChi(x), NoiDung: x.NoiDungChi ?? x.LyDo ?? "", So: x.SoPhieu, Thu: 0m, Chi: x.TongTien ?? 0, ChiTiet: KhongHtml(x.MoTaChiTiet)))).ToList();
                ghi(true, new object?[] { null, null, "Cộng trong kỳ", "", null, p.Sum(x => x.Thu), p.Sum(x => x.Chi), p.Sum(x => x.Thu - x.Chi), "" });
                var stt = 0;
                foreach (var g in p.GroupBy(x => x.DuAnId).OrderByDescending(g => g.Sum(x => x.Thu)))
                {
                    var d = Da(g.Key);
                    ghi(true, new object?[] { ++stt, null, d?.TenDuAn ?? "Chi chung công ty", d?.MaDuAn, (decimal)(d?.GiaTriHD ?? 0), g.Sum(x => x.Thu), g.Sum(x => x.Chi), g.Sum(x => x.Thu - x.Chi), "" });
                    foreach (var x in g.OrderBy(x => x.Ngay)) ghi(false, new object?[] { null, x.Ngay, x.NoiDung, x.So, null, x.Thu == 0 ? null : x.Thu, x.Chi == 0 ? null : x.Chi, null, x.ChiTiet });
                }
            });

            // ----- 8, 9. Chứng từ theo mẫu nhập phần mềm kế toán
            const string cotKt = "BANK::80|SOCT::110|NGAYCT:ngay:100|DIENGIAI::340|TKNO::70|MA-N::100|TKCO::70|MA-C::100|DONVI::180|LUONG:so:70|DGVND:tien:100|TTVND:tien:130|HDVAT::70|TKTHUE::70|TS_GTGT:so:80|THUEVND:tien:110|TTVND_TT:tien:130|MAKH::100|TENKH::200|MS_DN::120|DIACHI::220|TK_XUATKHO::100|GUID::280";
            Trang("CHIKT", "Chi (mẫu kế toán)", xemChi, cotKt, (t, ghi) =>
            {
                var ds = chi.Value.Where(x => TrongKy(NgayChi(x))).OrderBy(NgayChi).ToList(); var ids = ds.Select(x => x.Id).ToHashSet();
                var dk = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI_DINHKHOAN>().GetAll(x => !x.IsDeleted).ToList().Where(x => ids.Contains(x.PhieuChiId)).ToLookup(x => x.PhieuChiId);
                foreach (var x in ds)
                {
                    var d = Da(x.DuAnId); decimal vat = (decimal)(x.TienThueVAT ?? 0), truoc = (decimal)(x.TongTienTruocThue ?? 0);
                    var dong = dk[x.Id].OrderBy(v => v.STT).Select(v => (No: Tk(v.TaiKhoanNoId), Co: Tk(v.TaiKhoanCoId), Tien: (decimal)v.SoTien, v.DienGiai)).DefaultIfEmpty((No: "", Co: "", Tien: x.TongTien ?? 0, DienGiai: (string?)null)).ToList();
                    for (var i = 0; i < dong.Count; i++)
                        ghi(false, new object?[] { x.PhuongThucThanhToan == 2 ? "TM" : "CK", x.SoPhieu, NgayChi(x), string.IsNullOrWhiteSpace(dong[i].DienGiai) ? x.NoiDungChi ?? x.LyDo : dong[i].DienGiai, dong[i].No, d?.MaDuAn, dong[i].Co, "", Ten(x.NguoiNhanTienId), null, null, dong[i].Tien,
                            i == 0 && x.IsHoaDonVAT == true ? "R" : "", i == 0 && vat > 0 ? "1331" : "", i == 0 && vat > 0 && truoc > 0 ? Math.Round(vat / truoc * 100) : null, i == 0 && vat > 0 ? vat : null, i == 0 ? x.TongTien ?? 0 : null, "", "", "", "", "", x.Id.ToString() });
                }
            });
            Trang("THUKT", "Thu (mẫu kế toán)", xemThu, cotKt, (t, ghi) =>
            {
                var ds = thu.Value.Where(x => TrongKy(x.Ngay)).OrderBy(x => x.Ngay).ToList(); var ids = ds.Select(x => x.Id).ToHashSet();
                var dk = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU_CHITIET>().GetAll(x => x.IsDeleted != true).ToList().Where(x => ids.Contains(x.PhieuThuId)).ToLookup(x => x.PhieuThuId);
                foreach (var x in ds)
                {
                    var d = Da(x.DuAnId); var k = d?.ChuDauTuId is Guid id ? cdt.Value.GetValueOrDefault(id) : null;
                    var dong = dk[x.Id].OrderBy(v => v.STT).Select(v => (No: Tk(v.TKNoId), Co: Tk(v.TKCoId), Tien: v.SoTien, v.DienGiai)).DefaultIfEmpty((No: "", Co: "", Tien: x.Tien, DienGiai: (string?)null)).ToList();
                    var thue = dong.Where(v => v.Co.StartsWith("3331")).Sum(v => v.Tien); var goc = dong.Where(v => !v.Co.StartsWith("3331")).Sum(v => v.Tien);
                    for (var i = 0; i < dong.Count; i++)
                        ghi(false, new object?[] { x.Ck == 1 ? "CK" : "TM", x.So, x.Ngay, string.IsNullOrWhiteSpace(dong[i].DienGiai) ? x.NoiDung : dong[i].DienGiai, dong[i].No, d?.MaDuAn, dong[i].Co, d?.MaDuAn, x.NguoiNop, null, null, dong[i].Tien,
                            i == 0 && thue > 0 ? "R" : "", i == 0 && thue > 0 ? "33311" : "", i == 0 && thue > 0 && goc > 0 ? Math.Round(thue / goc * 100) : null, i == 0 && thue > 0 ? thue : null, i == 0 ? x.Tien : null, k?.MaToChuc, k?.TenToChuc ?? d?.ChuDauTu, k?.MaSoThue, k?.DiaChi, "", x.Id.ToString() });
                }
            });

            // ----- 10. Sổ quỹ
            Trang("SOQUY", "Thu chi tồn quỹ", xemLoiNhuan, "STT:so:50|Ngày:ngay:100|Diễn giải::360|Mục chi::180|Thu:tien:130|Chi:tien:130|Tồn:tien:140|Ghi chú::180", (t, ghi) =>
            {
                var p = thu.Value.Where(x => x.Duyet).Select(x => (x.Ngay, x.NoiDung, Muc: "Thu dự án", Thu: x.Tien, Chi: 0m, So: x.So))
                    .Concat(chi.Value.Where(x => x.IsDuyet == true).Select(x => (Ngay: NgayChi(x), NoiDung: x.NoiDungChi ?? x.LyDo ?? "", Muc: Da(x.DuAnId)?.TenDuAn ?? "Chi chung", Thu: 0m, Chi: x.TongTien ?? 0, So: x.SoPhieu))).Where(x => x.Ngay < het).OrderBy(x => x.Ngay).ToList();
                var ton = p.Where(x => x.Ngay < tu).Sum(x => x.Thu - x.Chi); var ky = p.Where(x => x.Ngay >= tu).ToList(); var stt = 0;
                ghi(true, new object?[] { null, tu, "Tồn đầu kỳ", "", null, null, ton, "Theo phiếu đã duyệt" });
                foreach (var x in ky) { ton += x.Thu - x.Chi; ghi(false, new object?[] { ++stt, x.Ngay, x.NoiDung, x.Muc, x.Thu == 0 ? null : x.Thu, x.Chi == 0 ? null : x.Chi, ton, x.So }); }
                ghi(true, new object?[] { null, den, "Cộng phát sinh", "", ky.Sum(x => x.Thu), ky.Sum(x => x.Chi), ton, "" });
            });

            // ----- 11. Cơ cấu chi phí theo loại dự án
            Trang("TYLE", "Tỷ lệ chi phí", xemLoiNhuan, "Loại dự án::220|Số dự án:so:80|Doanh thu:tien:140|Nhân công:tien:140|% nhân công:pt:100|Chi trực tiếp:tien:140|% chi trực tiếp:pt:110|Lợi nhuận:tien:140|% lợi nhuận:pt:100", (t, ghi) =>
            {
                t.GhiChu = "Lũy kế từng dự án, tính trên số đã thu";
                object? Pt(decimal a, decimal b) => b == 0 ? null : Math.Round(a / b * 100, 1);
                foreach (var g in LoiNhuanMotNam().DuAn.GroupBy(x => Loai(Da(x.DuAnId)) is { Length: > 0 } l ? l : "Chưa phân loại").OrderByDescending(g => g.Sum(x => x.DaThu)))
                {
                    decimal dt = g.Sum(x => x.DaThu), nc = g.Sum(x => x.NhanCong), tt = g.Sum(x => x.ChiTrucTiep);
                    ghi(false, new object?[] { g.Key, g.Count(), dt, nc, Pt(nc, dt), tt, Pt(tt, dt), dt - nc - tt, Pt(dt - nc - tt, dt) });
                }
            });
            Trang("DINHMUC", "Định mức", xemChi, "STT:so:50|Mã::100|Khoản chi::260|Đơn vị tính::110|Định mức:tien:130|Mô tả::320", (t, ghi) =>
            {
                var stt = 0;
                foreach (var x in _unitOfWork.GetRepository<DM_LOAICHIPHI>().GetAll(x => !x.IsDeleted && x.IsActived).ToList().OrderBy(x => x.MaChiPhi)) ghi(false, new object?[] { ++stt, x.MaChiPhi, x.TenGoi, x.DonViTinh, (decimal)x.DonGia, x.GhiChu });
            });

            // ----- 12. Tài sản, xe, nhân sự
            Trang("TAISAN", "Mua tài sản", xemTaiSan, "STT:so:50|Ngày mua:ngay:100|Mã tài sản::120|Tên thiết bị::240|Số serial::150|Đặc điểm::240|Số lượng mua:so:100|Thành tiền:tien:140|Số lượng giao:so:100|Người nhận::160|Ngày giao:ngay:100|Dự án, điểm thi công::220|Ghi chú::200", (t, ghi) =>
            {
                var ds = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINTAISAN>().GetAll(x => !x.IsDeleted && (x.NgayMua ?? x.NgayTao) >= tu && (x.NgayMua ?? x.NgayTao) < het).ToList();
                var ids = ds.Select(x => x.Id).ToHashSet();
                var giao = _unitOfWork.GetRepository<THONGTINTAISAN_CHUYENGIAO>().GetAll(x => !x.IsDeleted).Select(x => new { x.TaiSanId, x.NguoiQuanLyId, x.NgayGiao }).ToList().Where(x => ids.Contains(x.TaiSanId)).ToLookup(x => x.TaiSanId);
                var dung = _unitOfWork.GetRepository<THONGTINTAISAN_LICHSUSUDUNG>().GetAll().Select(x => new { x.TaiSanId, x.DuAnId, x.NgayApDung }).ToList().Where(x => ids.Contains(x.TaiSanId)).ToLookup(x => x.TaiSanId);
                var stt = 0;
                ghi(true, new object?[] { null, null, "", $"{ds.Count} tài sản", "", "", ds.Sum(x => x.SoLuong ?? 1), ds.Sum(x => (decimal)(x.NguyenGia ?? 0)), null, "", null, "", "" });
                foreach (var x in ds.OrderBy(x => x.NgayMua ?? x.NgayTao))
                {
                    var g = giao[x.Id].OrderByDescending(v => v.NgayGiao).FirstOrDefault(); var nhan = g?.NguoiQuanLyId ?? x.NguoiQuanLyId;
                    ghi(false, new object?[] { ++stt, x.NgayMua, x.MaTaiSan, x.TenTaiSan, x.BarCode, KhongHtml(x.ThongSoKyThuat), x.SoLuong ?? 1, (decimal)(x.NguyenGia ?? 0), nhan.HasValue ? x.SoLuong ?? 1 : null, Ten(nhan), g?.NgayGiao ?? x.NgayDuocGiao, Da(dung[x.Id].OrderByDescending(v => v.NgayApDung).FirstOrDefault()?.DuAnId)?.TenDuAn, KhongHtml(x.GhiChu) });
                }
            });
            Trang("XE", "Giao xe", duocXem("quanlyxecontroller") || duocXem("dangkylichcongtaccontroller"), "STT:so:50|Ngày giao xe:ngay:110|Giờ::70|Biển số xe::130|Người nhận xe::160|Mục đích công tác::300|Ngày về:ngay:100|Thành phần đi::280|Dự án::220|Ghi chú::180", (t, ghi) =>
            {
                var xe = _unitOfWork.GetRepository<DM_QUANLYXE>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.BienSoXe, x.TenXe, x.HanDangKiem, x.HanBaoDuong }).ToList().ToDictionary(x => x.Id);
                var ds = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().GetAll(x => !x.IsDeleted && x.PhuongTienId != null && x.ThoiGianDi >= tu && x.ThoiGianDi < het).Select(x => new { x.Id, x.DuAnId, x.ThoiGianDi, x.ThoiGianVe, x.NoiDung, x.PhuongTienId, x.DiaDiem }).ToList();
                var tp = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC_THANHPHAN>().GetAll().Select(x => new { x.LienKetID, x.ThanhPhanId }).ToList().ToLookup(x => x.LienKetID, x => x.ThanhPhanId);
                var stt = 0;
                foreach (var x in ds.Where(x => xe.ContainsKey(x.PhuongTienId!.Value)).OrderBy(x => x.ThoiGianDi))
                {
                    var v = xe[x.PhuongTienId!.Value]; var di = tp[x.Id].Select(i => Ten(i)).Where(n => n != "").ToList();
                    var nhac = new[] { v.HanDangKiem < homNay.AddDays(30) ? $"đăng kiểm {v.HanDangKiem:dd/MM/yyyy}" : null, v.HanBaoDuong < homNay.AddDays(15) ? $"bảo dưỡng {v.HanBaoDuong:dd/MM/yyyy}" : null }.Where(n => n != null);
                    ghi(false, new object?[] { ++stt, x.ThoiGianDi, $"{x.ThoiGianDi:HH:mm}", v.BienSoXe ?? v.TenXe, di.FirstOrDefault(), KhongHtml(x.NoiDung) + (string.IsNullOrWhiteSpace(x.DiaDiem) ? "" : ", " + x.DiaDiem), x.ThoiGianVe, string.Join(", ", di), Da(x.DuAnId)?.TenDuAn, string.Join(", ", nhac) });
                }
            });
            Trang("NHANSU", "Nhân sự", xemNhanSu, "STT:so:50|Mã NV::90|Họ và tên::180|Vị trí việc làm::200|Ngày vào:ngay:100|Ngày cấp BHXH:ngay:110|Số sổ BHXH::120|Chi trả:tien:120|Số CCCD::130|Ngày cấp:ngay:100|Nơi cấp::180|Điện thoại::110|Hạn hợp đồng:ngay:110", (t, ghi) =>
            {
                var chucVu = _unitOfWork.GetRepository<DM_CHUCVU>().GetAll().Select(x => new { x.Id, x.TenChucVu }).ToList().ToDictionary(x => x.Id, x => x.TenChucVu);
                var stt = 0;
                foreach (var x in _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => !x.IsDeleted && x.IsActived).ToList().OrderBy(x => x.ThuTu ?? int.MaxValue).ThenBy(x => x.MaNhanSu))
                    ghi(false, new object?[] { ++stt, x.MaNhanSu, x.HoTen, x.ChucVuId is Guid cv ? chucVu.GetValueOrDefault(cv) : "", x.NgayVaoCty, x.NgayCapSoBHXH, x.MaSoBHXH, xemLuong && x.MucLuong.HasValue ? (decimal)x.MucLuong.Value : null, x.CCCD, x.NgayCap, x.NoiCap, x.SoDienThoai, x.NgayKetThucHopDong });
            });
            return response;
        }

        private static string KhongHtml(string? v) => string.IsNullOrWhiteSpace(v) ? "" : System.Text.RegularExpressions.Regex.Replace(System.Net.WebUtility.HtmlDecode(System.Text.RegularExpressions.Regex.Replace(v, "<[^>]+>", " ")), @"\s+", " ").Trim();

        /// <summary>Tạm ứng công việc đã chi mà chưa lập thanh toán</summary>
        public static List<(Guid Id, string Nguoi, string? So, decimal Tien)> TamUngChuaThanhToan(IUnitOfWork unitOfWork, string? nguoi = null)
        {
            var ds = unitOfWork.GetRepository<DM_QUANLYTAMUNG>().GetAll(x => !x.isDeleted && x.TrangThaiChiId == 1 && x.IsTamUngLuong != true && (nguoi == null || x.NguoiYeuCau == nguoi))
                .Select(x => new { x.Id, x.NguoiYeuCau, x.SoTamUng, x.SoTienTamUng }).ToList();
            var da = unitOfWork.GetRepository<DM_QUANLYTHANHTOANTAMUNG>().GetAll(x => !x.isDeleted && x.TamUngId != null).Select(x => x.TamUngId!.Value).ToList().ToHashSet();
            return ds.Where(x => !da.Contains(x.Id)).Select(x => (x.Id, x.NguoiYeuCau ?? "", (string?)x.SoTamUng, (decimal)(x.SoTienTamUng ?? 0))).ToList();
        }

        public BaseResponse<MODELChiPhiTongHop> ChiPhiCacDuAn()
        {
            var response = new BaseResponse<MODELChiPhiTongHop>();
            try
            {
                var ln = LoiNhuanMotNam();
                response.Data = new MODELChiPhiTongHop { DuAn = ln.DuAn, GioChuaCoDonGia = ln.GioChuaCoDonGia, NhanCongChung = ln.NhanCongChung };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELChiPhiDuAn> ChiPhiDuAn(Guid duAnId, bool xemLuong)
        {
            var response = new BaseResponse<MODELChiPhiDuAn>();
            try
            {
                var da = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == duAnId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án");
                var ct = new MODELChiPhiDuAn { DuAnId = duAnId, MaDuAn = da.MaDuAn, TenDuAn = da.TenDuAn, XemLuong = xemLuong };
                var dauThang = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
                var ln = TinhLoiNhuan(_unitOfWork, dauThang.AddMonths(-11), DateTime.Today, null, ct);
                ct.Tong = ln.DuAn.FirstOrDefault(x => x.DuAnId == duAnId);

                var vIds = ct.NhanCongDong.SelectMany(x => x.ViecGio).Select(x => x.CongViecId).Distinct().ToList();
                var tenViec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => vIds.Contains(x.Id)).Select(x => new { x.Id, x.TenCongViec }).ToList().ToDictionary(x => x.Id, x => x.TenCongViec);
                foreach (var v in ct.NhanCongDong.SelectMany(x => x.ViecGio)) v.Ten = tenViec.GetValueOrDefault(v.CongViecId);
                ct.NhanCongDong = ct.NhanCongDong.OrderByDescending(x => x.Nam).ThenByDescending(x => x.Thang).ThenByDescending(x => x.ThanhTien).ToList();

                // ----- Từng khoản thu, chi có liên quan, nói rõ tính hay không
                ct.ChiDong = MoiKhoanChi(_unitOfWork, duAnId).Where(x => x.SoTien != 0).OrderByDescending(x => x.Tinh).ThenByDescending(x => x.Ngay).ToList();
                ct.ThuDong = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId).Select(x => new { x.SoPhieu, x.NgayChungTu, x.NgayTao, x.NoiDungThu, x.TongThu, x.IsDuyet }).ToList()
                    .Select(x => new MODELChiDong { DuAnId = duAnId, Nguon = "Phiếu thu", So = x.SoPhieu, Ngay = x.NgayChungTu ?? x.NgayTao, NoiDung = x.NoiDungThu, SoTien = x.TongThu ?? 0, Tinh = x.IsDuyet == true, LyDo = x.IsDuyet == true ? "phiếu thu đã duyệt" : "phiếu chưa duyệt" }).OrderByDescending(x => x.Tinh).ThenByDescending(x => x.Ngay).ToList();

                // ----- Ghi chú chung
                var nc = ct.NhanCongDong; double g(string n) => Math.Round(nc.Where(x => x.Nguon == n).Sum(x => x.Gio), 1);
                ct.GhiChu.Add("Nhân công quy đổi: giờ từng người ghi ở chi tiết công việc, sửa lỗi, kiểm thử của dự án, nhân đơn giá giờ của người đó trong tháng.");
                ct.GhiChu.Add("Đơn giá giờ = lương tháng thực nhận kể cả phụ cấp, thưởng, tăng ca và bảo hiểm công ty đóng, chia cho số lớn hơn giữa giờ công tháng và tổng giờ ghi nhận mọi dự án; phần lương không gắn giờ dự án nằm ở chi phí chung.");
                if (g("BINHQUAN") > 0) ct.GhiChu.Add($"{g("BINHQUAN"):0.#} giờ thuộc tháng chưa có bảng lương, dùng mức bình quân các tháng đã có.");
                if (g("HOSO") > 0) ct.GhiChu.Add($"{g("HOSO"):0.#} giờ tạm tính theo mức lương hồ sơ.");
                if (g("KHONG") > 0) ct.GhiChu.Add($"{g("KHONG"):0.#} giờ chưa quy đổi được (cộng tác viên, chưa giao người hoặc chưa có lương).");
                ct.GhiChu.Add("Khoản chi gồm phiếu chi, đề nghị thanh toán, tạm ứng, hoàn ứng, tự chi, chi thực tế theo kế hoạch và ghi nhận chi phí của dự án. Khoản trùng số tiền trong vòng 62 ngày với khoản đã tính thì chỉ tính một lần.");
                ct.GhiChu.Add("Không tính: phiếu chưa duyệt, chưa chi, chi lương và tạm ứng lương (đã nằm trong nhân công), tạm ứng chờ quyết toán.");
                // Không được xem bảng lương thì gộp theo người, bỏ số lương, đơn giá, tiền
                if (!xemLuong)
                    ct.NhanCongDong = nc.GroupBy(x => x.NhanSuId).Select(x => new MODELNhanCongDong { NhanSuId = x.Key, Ten = x.First().Ten, Gio = Math.Round(x.Sum(v => v.Gio), 2), HuongLuong = x.Any(v => v.HuongLuong), Nguon = "GOP", GhiChu = $"{x.Count()} tháng tham gia" }).OrderByDescending(x => x.Gio).ToList();
                response.Data = ct;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Bản công khai: ai xem được Theo dõi dự án cũng xem được, chỉ có chi phí so với ngân sách.
        // Không trả giá trị hợp đồng, số thu, lợi nhuận, lương; nhân công dưới 3 người thì không trả tiền vì suy ra được lương
        private const int NGUOI_TOI_THIEU = 3;

        public BaseResponse<List<MODELChiPhiCongKhai>> ChiPhiCongKhai(Guid? duAnId)
        {
            var response = new BaseResponse<List<MODELChiPhiCongKhai>>();
            try
            {
                response.Data = LoiNhuanMotNam().DuAn.Where(x => duAnId == null || x.DuAnId == duAnId).Select(x => new MODELChiPhiCongKhai
                {
                    DuAnId = x.DuAnId, MaDuAn = x.MaDuAn, TenDuAn = x.TenDuAn, ChuDauTu = x.ChuDauTu, TienDo = x.TienDo, NganSach = x.NganSach, KhoanChi = x.ChiTrucTiep,
                    NhanCong = x.SoNguoiQuyDoi is > 0 and < NGUOI_TOI_THIEU ? null : x.NhanCong, GioCong = x.GioCong, SoNguoi = x.SoNguoi
                }).Where(x => x.NganSach > 0 || x.TongChiPhi != 0 || x.GioCong > 0)
                .OrderBy(x => Array.IndexOf(new[] { "VUOT", "SAPVUOT", "TOT", "KHONGNS" }, x.MucDo)).ThenByDescending(x => x.TongChiPhi).ToList();
                if (duAnId == null) return response;
                var d = response.Data.FirstOrDefault() ?? throw new Exception("Dự án chưa phát sinh chi phí.");
                var dong = MoiKhoanChi(_unitOfWork, duAnId).Where(x => x.Tinh && x.SoTien != 0).ToList();
                // Khoản gắn với thu nhập một người gộp chung, không nêu tên nhóm
                string Nhom(MODELChiDong x) { var n = x.Nhom ?? x.Nguon; return System.Text.RegularExpressions.Regex.IsMatch(KhongDau(n), @"\b(luong|thuong|thu lao|phu cap|hoa hong|cong tac vien|ctv|bao hiem)\b") ? "Chi khác" : n; }
                d.Nhom = dong.GroupBy(Nhom).Select(g => new MODELChiCongKhai { Ten = g.Key, SoKhoan = g.Count(), SoTien = g.Sum(x => x.SoTien) }).OrderByDescending(x => x.SoTien).ToList();
                var thang = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
                d.Thang = Enumerable.Range(0, 12).Select(i => thang.AddMonths(i - 11)).Select(t => { var l = dong.Where(x => x.Ngay >= t && x.Ngay < t.AddMonths(1)).ToList(); return new MODELChiCongKhai { Ten = $"{t.Month}/{t.Year}", SoKhoan = l.Count, SoTien = l.Sum(x => x.SoTien) }; }).ToList();
                d.CapNhat = dong.Max(x => x.Ngay);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        private MODELBaoCaoLoiNhuan LoiNhuanMotNam()
        {
            var tam = _loiNhuanNam;
            if (tam == null || tam.Item1 < DateTime.Now.AddMinutes(-5) || (_loiNhuanTam == null && tam.Item1 < DateTime.Now.AddSeconds(-20)))
            {
                var dauThang = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
                _loiNhuanNam = tam = Tuple.Create(DateTime.Now, TinhLoiNhuan(_unitOfWork, dauThang.AddMonths(-11), DateTime.Today, null));
            }
            return tam.Item2;
        }

        private static Tuple<DateTime, MODELBaoCaoLoiNhuan>? _loiNhuanNam;

        // Cân đối phát sinh từ định khoản phiếu chi và chi tiết phiếu thu, kèm phiếu chưa định khoản hoặc lệch tiền
        public BaseResponse<MODELSoKeToan> SoKeToan(BaoCaoLoiNhuanRequest request, IReadOnlyList<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel>? luong = null)
        {
            var response = new BaseResponse<MODELSoKeToan>();
            try
            {
                var den = (request.DenNgay ?? DateTime.Today).Date;
                var tu = (request.TuNgay ?? new DateTime(den.Year, 1, 1)).Date;
                if (tu > den) throw new Exception("Từ ngày phải trước đến ngày.");
                var hetNgay = den.AddDays(1);
                var chi = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.IsDuyet == true)
                    .Select(x => new { x.Id, x.SoPhieu, x.NgayChungTu, x.NgayTao, x.NoiDungChi, x.TongTien, x.TienThueVAT }).ToList()
                    .Select(x => new { x.Id, x.SoPhieu, Ngay = x.NgayChungTu ?? x.NgayTao, NoiDung = x.NoiDungChi, Tien = x.TongTien ?? 0, Thue = (decimal)(x.TienThueVAT ?? 0) })
                    .Where(x => x.Ngay >= tu && x.Ngay < hetNgay).ToList();
                var thu = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted && x.IsDuyet == true)
                    .Select(x => new { x.Id, x.SoPhieu, x.NgayChungTu, x.NgayTao, x.NoiDungThu, x.TongThu }).ToList()
                    .Select(x => new { x.Id, x.SoPhieu, Ngay = x.NgayChungTu ?? x.NgayTao, NoiDung = x.NoiDungThu, Tien = x.TongThu ?? 0 })
                    .Where(x => x.Ngay >= tu && x.Ngay < hetNgay).ToList();
                var chiId = chi.Select(x => x.Id).ToHashSet(); var thuId = thu.Select(x => x.Id).ToHashSet();
                var dong = _unitOfWork.GetRepository<TAICHINH_QUANLYCHI_DINHKHOAN>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.PhieuChiId, x.TaiKhoanNoId, x.TaiKhoanCoId, x.SoTien }).ToList()
                    .Where(x => chiId.Contains(x.PhieuChiId)).Select(x => (Phieu: x.PhieuChiId, No: (Guid?)x.TaiKhoanNoId, Co: (Guid?)x.TaiKhoanCoId, Tien: (decimal)x.SoTien))
                    .Concat(_unitOfWork.GetRepository<TAICHINH_QUANLYTHU_CHITIET>().GetAll(x => x.IsDeleted != true)
                        .Select(x => new { x.PhieuThuId, x.TKNoId, x.TKCoId, x.SoTien }).ToList()
                        .Where(x => thuId.Contains(x.PhieuThuId)).Select(x => (Phieu: x.PhieuThuId, No: x.TKNoId, Co: x.TKCoId, Tien: x.SoTien)))
                    .ToList();
                var tk = _unitOfWork.GetRepository<DM_TAIKHOANKETOAN>().GetAll().Select(x => new { x.Id, x.MaTaiKhoan, x.TenTaiKhoan }).ToList().ToDictionary(x => x.Id);
                var gop = new Dictionary<string, MODELDongTaiKhoan>();
                void GhiMa(string ma, string ten, decimal no, decimal co)
                {
                    if (!gop.TryGetValue(ma, out var d)) gop[ma] = d = new MODELDongTaiKhoan { Ma = ma, Ten = ten };
                    d.No += no; d.Co += co; d.SoDong++;
                }
                void Ghi(Guid? id, decimal no, decimal co)
                {
                    if (id == null || id == Guid.Empty) return;
                    if (tk.TryGetValue(id.Value, out var t)) GhiMa(t.MaTaiKhoan.Trim(), t.TenTaiKhoan, no, co); else GhiMa("?", "Tài khoản đã xoá", no, co);
                }
                foreach (var x in dong) { Ghi(x.No, x.Tien, 0); Ghi(x.Co, 0, x.Tien); }
                // Bút toán lương các tháng đã chốt; phần trả tiền đã nằm trong định khoản phiếu chi
                foreach (var x in (luong ?? Array.Empty<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel>()).SelectMany(x => x.ButToan).Where(x => !x.TuPhieuChi))
                {
                    GhiMa(x.No, x.TenNo, x.SoTien, 0); GhiMa(x.Co, x.TenCo, 0, x.SoTien);
                }
                var kq = new MODELSoKeToan { TaiKhoan = gop.Values.OrderBy(x => x.Ma, StringComparer.Ordinal).ToList(), SoPhieu = chi.Count + thu.Count, ThueVatDauVao = chi.Sum(x => x.Thue), KyLuong = (luong ?? Array.Empty<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel>()).Select(x => $"{x.Thang}/{x.Nam}").ToList() };
                kq.TongNo = kq.TaiKhoan.Sum(x => x.No); kq.TongCo = kq.TaiKhoan.Sum(x => x.Co);

                // Đủ khi dòng có cả Nợ lẫn Có và tổng bằng số tiền phiếu
                var daGhi = dong.Where(x => x.No.HasValue && x.No != Guid.Empty && x.Co.HasValue && x.Co != Guid.Empty).GroupBy(x => x.Phieu).ToDictionary(g => g.Key, g => g.Sum(x => x.Tien));
                kq.PhieuLech = chi.Select(x => new MODELPhieuLech { Id = x.Id, Loai = "Phiếu chi", SoPhieu = x.SoPhieu, Ngay = x.Ngay, NoiDung = x.NoiDung, SoTien = x.Tien, DinhKhoan = daGhi.GetValueOrDefault(x.Id) })
                    .Concat(thu.Select(x => new MODELPhieuLech { Id = x.Id, Loai = "Phiếu thu", SoPhieu = x.SoPhieu, Ngay = x.Ngay, NoiDung = x.NoiDung, SoTien = x.Tien, DinhKhoan = daGhi.GetValueOrDefault(x.Id) }))
                    .Where(x => Math.Abs(x.SoTien - x.DinhKhoan) >= 1).OrderByDescending(x => x.Ngay).Take(500).ToList();

                decimal luyKe = 0;
                for (var m = new DateTime(tu.Year, tu.Month, 1); m <= den; m = m.AddMonths(1))
                {
                    var d = new MODELLoiNhuanThang { Nam = m.Year, Thang = m.Month, DoanhThu = thu.Where(x => x.Ngay.Year == m.Year && x.Ngay.Month == m.Month).Sum(x => x.Tien), ChiDuAn = chi.Where(x => x.Ngay.Year == m.Year && x.Ngay.Month == m.Month).Sum(x => x.Tien) };
                    luyKe += d.LoiNhuan; d.LuyKe = luyKe; kq.Quy.Add(d);
                }
                response.Data = kq;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Khách hàng (chủ đầu tư) nhìn theo dự án: giá trị, công nợ, yêu cầu hỗ trợ, lần tiếp xúc cuối, bảo hành
        public BaseResponse<List<MODELKhachHang>> KhachHang(bool xemLoiNhuan)
        {
            var response = new BaseResponse<List<MODELKhachHang>>();
            try
            {
                const int hanXuLy = 7, imLang = 90, baoHanh = 60;
                var homNay = DateTime.Today;
                var danhMuc = _unitOfWork.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.Id, x.MaToChuc, x.TenToChuc, x.NguoiLienHe, x.SoLienHe, x.Email }).ToList();
                // Dự án cũ chỉ ghi tên chủ đầu tư dạng chữ, có khi kèm mã ở đầu
                static string Chuan(string? v) => System.Text.RegularExpressions.Regex.Replace(KhongDau(v), @"\s+", " ").Trim();
                var theoTen = danhMuc.SelectMany(x => new[] { (Chuan(x.TenToChuc), x.Id), (Chuan(x.MaToChuc + "-" + x.TenToChuc), x.Id), (Chuan(x.MaToChuc + " - " + x.TenToChuc), x.Id) })
                    .Where(x => x.Item1.Length > 0).GroupBy(x => x.Item1).ToDictionary(g => g.Key, g => g.First().Id);
                var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.Id, x.TenDuAn, x.ChuDauTu, x.ChuDauTuId, x.TienDo, x.GiaTriHD, x.BaoHanh_DenNgay, x.HoanThanh_NgayNghiemThu, x.ThoiGianKetThuc, x.NgayTao }).ToList();
                var thu = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted && x.IsDuyet == true)
                    .Select(x => new { x.DuAnId, x.TongThu, x.NgayChungTu, x.NgayTao, x.NoiDungThu }).ToList().ToLookup(x => x.DuAnId);
                var yeuCau = _unitOfWork.GetRepository<DUAN_NOIDUNGYEUCAU>().GetAll(x => !x.IsDeleted)
                    .Select(x => new { x.DuAnId, x.NoiDung, x.NgayYeuCau, x.NgayXuLy }).ToList().ToLookup(x => x.DuAnId);
                var congTac = _unitOfWork.GetRepository<ENTITIES.DBContent.DANGKYLICHCONGTAC>().GetAll(x => !x.IsDeleted && x.ThoiGianDi != null && x.ThoiGianDi <= DateTime.Now)
                    .Select(x => new { x.DuAnId, x.ThoiGianDi, x.NoiDung }).ToList().ToLookup(x => x.DuAnId);
                var vanBan = _unitOfWork.GetRepository<DUAN_QUANLYVANBAN>().GetAll(x => !x.isDeleted && x.DuAnId != null)
                    .Select(x => new { x.DuAnId, x.SoVanBan, x.NoiDung, Ngay = x.NgayNhan ?? x.NgayPhatHanh ?? x.NgayTao }).ToList().ToLookup(x => x.DuAnId!.Value);
                var loiNhuan = xemLoiNhuan ? LoiNhuanDeCanhBao().DuAn.ToDictionary(x => x.DuAnId, x => x.LoiNhuan) : new Dictionary<Guid, decimal>();

                var ds = duAn.Select(x => (DuAn: x, Khach: x.ChuDauTuId ?? (theoTen.TryGetValue(Chuan(x.ChuDauTu), out var id) ? id : (Guid?)null), Ten: string.IsNullOrWhiteSpace(x.ChuDauTu) ? "Chưa ghi chủ đầu tư" : x.ChuDauTu!.Trim()))
                    .GroupBy(x => x.Khach.HasValue && danhMuc.Any(k => k.Id == x.Khach) ? x.Khach.Value.ToString() : "~" + Chuan(x.Ten))
                    .Select(g =>
                    {
                        var dm = danhMuc.FirstOrDefault(x => x.Id.ToString() == g.Key);
                        var k = new MODELKhachHang { Id = dm?.Id, Ten = dm?.TenToChuc ?? g.First().Ten, LienHe = dm?.NguoiLienHe, DienThoai = dm?.SoLienHe, Email = dm?.Email, SoDuAn = g.Count() };
                        var xuLy = new List<double>();
                        foreach (var (d, _, _) in g)
                        {
                            var daThu = thu[d.Id].Sum(x => x.TongThu ?? 0); var gt = (decimal)(d.GiaTriHD ?? 0); var no = Math.Max(0, gt - daThu);
                            var han = d.HoanThanh_NgayNghiemThu ?? d.ThoiGianKetThuc;
                            k.GiaTriHD += gt; k.DaThu += daThu; k.PhaiThu += no; k.LoiNhuan += loiNhuan.GetValueOrDefault(d.Id);
                            if (no > 0 && han.HasValue && han.Value.Date < homNay) k.QuaHan += no;
                            if ((d.TienDo ?? 0) < 100 && d.HoanThanh_NgayNghiemThu == null) k.DangLam++;
                            if (d.BaoHanh_DenNgay.HasValue && d.BaoHanh_DenNgay.Value.Date >= homNay && (k.HetBaoHanh == null || d.BaoHanh_DenNgay < k.HetBaoHanh)) k.HetBaoHanh = d.BaoHanh_DenNgay;
                            k.YeuCauMo += yeuCau[d.Id].Count(x => x.NgayXuLy == null);
                            k.YeuCauTre += yeuCau[d.Id].Count(x => x.NgayXuLy == null && (homNay - x.NgayYeuCau.Date).Days > hanXuLy);
                            xuLy.AddRange(yeuCau[d.Id].Where(x => x.NgayXuLy.HasValue).Select(x => Math.Max(0, (x.NgayXuLy!.Value - x.NgayYeuCau).TotalDays)));
                            k.DuAn.Add(new MODELKhachHangDuAn { Id = d.Id, Ten = d.TenDuAn, TienDo = Math.Round(d.TienDo ?? 0, 0), GiaTriHD = gt, DaThu = daThu, BaoHanhDen = d.BaoHanh_DenNgay });
                            k.HoatDong.AddRange(thu[d.Id].Select(x => new MODELKhachHangHoatDong { Ngay = x.NgayChungTu ?? x.NgayTao, Loai = "THU", NoiDung = $"Thu {Tien(x.TongThu ?? 0)}" + (string.IsNullOrWhiteSpace(x.NoiDungThu) ? "" : ": " + x.NoiDungThu) }));
                            k.HoatDong.AddRange(yeuCau[d.Id].Select(x => new MODELKhachHangHoatDong { Ngay = x.NgayYeuCau, Loai = "YEUCAU", NoiDung = (x.NgayXuLy == null ? "Yêu cầu chưa xử lý: " : "Yêu cầu đã xử lý: ") + x.NoiDung }));
                            k.HoatDong.AddRange(congTac[d.Id].Select(x => new MODELKhachHangHoatDong { Ngay = x.ThoiGianDi!.Value, Loai = "CONGTAC", NoiDung = "Đến làm việc" + (string.IsNullOrWhiteSpace(x.NoiDung) ? "" : ": " + x.NoiDung) }));
                            k.HoatDong.AddRange(vanBan[d.Id].Select(x => new MODELKhachHangHoatDong { Ngay = x.Ngay, Loai = "VANBAN", NoiDung = $"Văn bản {x.SoVanBan}: {x.NoiDung}".Replace("  ", " ") }));
                        }
                        k.HoatDong = k.HoatDong.Where(x => x.Ngay.Date <= homNay).OrderByDescending(x => x.Ngay).Take(30).ToList();
                        k.NgayXuLyTB = xuLy.Count > 0 ? Math.Round(xuLy.Average(), 1) : null;
                        k.TiepXucCuoi = k.HoatDong.Count > 0 ? k.HoatDong[0].Ngay : null;
                        k.SoNgayImLang = k.TiepXucCuoi.HasValue ? (homNay - k.TiepXucCuoi.Value.Date).Days : null;
                        if (k.QuaHan > 0) k.ChuY.Add("CONGNO");
                        if (k.YeuCauTre > 0) k.ChuY.Add("YEUCAU");
                        if (k.DangLam > 0 && k.SoNgayImLang > imLang) k.ChuY.Add("IMLANG");
                        if (k.HetBaoHanh.HasValue && (k.HetBaoHanh.Value.Date - homNay).Days <= baoHanh) k.ChuY.Add("BAOHANH");
                        return k;
                    }).OrderByDescending(x => x.GiaTriHD).ThenBy(x => x.Ten).ToList();

                // Xếp hạng theo tỷ trọng cộng dồn: 80% đầu là A, tới 95% là B
                var tong = ds.Sum(x => x.GiaTriHD); decimal don = 0;
                foreach (var k in ds)
                {
                    k.Hang = tong <= 0 || k.GiaTriHD <= 0 ? "C" : don < tong * 0.8m ? "A" : don < tong * 0.95m ? "B" : "C";
                    don += k.GiaTriHD;
                }
                // Khách chưa có dự án nào
                ds.AddRange(danhMuc.Where(x => ds.All(k => k.Id != x.Id)).OrderBy(x => x.TenToChuc).Select(x => new MODELKhachHang { Id = x.Id, Ten = x.TenToChuc, LienHe = x.NguoiLienHe, DienThoai = x.SoLienHe, Email = x.Email }).ToList());
                if (!xemLoiNhuan) foreach (var k in ds)
                {
                    k.GiaTriHD = k.DaThu = k.PhaiThu = k.QuaHan = 0;
                    k.ChuY.Remove("CONGNO"); k.HoatDong.RemoveAll(x => x.Loai == "THU");
                    foreach (var d in k.DuAn) d.GiaTriHD = d.DaThu = 0;
                }
                response.Data = ds;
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
}
