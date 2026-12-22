using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUANLYTHU.Dtos;
using MODELS.TAICHINH.QUANLYTHU.Requests;


namespace REPONSITORY.TAICHINH.QUANLYTHU;

[RegisterClassAsTransient]
public class QUANLYTHUService : IQUANLYTHUService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IMapper _mapper;
    private readonly IHttpContextAccessor _contextAccessor;
    private readonly IWebHostEnvironment _webHostEnvironment;

    public QUANLYTHUService(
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
            .GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM>()
            .GetAll(x => x.QuanLyThuId == Id)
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

    //GET LIST
    public BaseResponse<MODELQuanLyThuGetListPagingResponse> GetList(PostQuanLyThuGetListPaging request)
    {
        var response = new BaseResponse<MODELQuanLyThuGetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            SqlParameter iTongTienThu = new SqlParameter()
            {
                ParameterName = "@oTongTienThu",
                SqlDbType = System.Data.SqlDbType.VarChar,
                Size = 256,
                Direction = System.Data.ParameterDirection.Output
            };

            int pageIndex = request.PageIndex > 0 ? request.PageIndex : 0;
            int rowPerPage = request.RowPerPage > 0 ? request.RowPerPage : 50;

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId", request.DuAnId),
                new SqlParameter("@iPhuongThucThanhToan", request.PhuongThucThanhToan),
                new SqlParameter("@iTuNgay", request.TuNgay),
                new SqlParameter("@iDenNgay", request.DenNgay),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", pageIndex),
                new SqlParameter("@iRowsPerPage", rowPerPage),
                iTotalRow, iTongTienThu
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyThu>().ExcuteStoredProcedure("sp_TAICHINH_QUANLYTHU_GetListPaging", parameters).ToList();
            var trangThai = TrangThaiPhieu(result.Select(x => x.Id).ToList());
            foreach (var x in result)
            {
                x.TrangThai = trangThai.GetValueOrDefault(x.Id, "NHAP");
                x.IsDuyet = x.TrangThai == "DUYET";
            }
            MODELQuanLyThuGetListPagingResponse responseData = new()
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = Convert.ToInt32(iTotalRow.Value),
                TongTienThu = iTongTienThu.Value.ToString()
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
    public BaseResponse<MODELQuanLyThu> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELQuanLyThu>();
        try
        {
            var result = new MODELQuanLyThu();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data == null)
                throw new Exception("Không tìm thấy thông tin");
            else
            {
                result = _mapper.Map<MODELQuanLyThu>(data);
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

    private List<PostQuanLyThuChiTietRequest> GetListChiTiet(Guid phieuThuId)
    {
        var list = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>()
            .GetAll(x => x.PhieuThuId == phieuThuId && (x.IsDeleted == false || x.IsDeleted == null))
            .OrderBy(x => x.STT)
            .ToList();

        var idTK = list.SelectMany(x => new[] { x.TKNoId, x.TKCoId }).Where(x => x.HasValue).Select(x => x!.Value).Distinct().ToList();
        var taiKhoanKT = idTK.Count == 0 ? new() : _unitOfWork.GetRepository<ENTITIES.DBContent.DM_TAIKHOANKETOAN>().GetAll(x => idTK.Contains(x.Id)).ToList().ToDictionary(x => x.Id);
        var result = new List<PostQuanLyThuChiTietRequest>();
        foreach (var item in list)
        {
            var req = _mapper.Map<PostQuanLyThuChiTietRequest>(item);
            if (item.TKNoId.HasValue)
            {
                var tkNo = taiKhoanKT.GetValueOrDefault(item.TKNoId.Value);
                if (tkNo != null)
                {
                    req.TKNo = tkNo.MaTaiKhoan;
                    req.ClientTKNo = new MODELCombobox
                    {
                        Value = tkNo.Id.ToString(),
                        Text = $"{tkNo.MaTaiKhoan} - {tkNo.TenTaiKhoan}"
                    };
                }
            }
            if (item.TKCoId.HasValue)
            {
                var tkCo = taiKhoanKT.GetValueOrDefault(item.TKCoId.Value);
                if (tkCo != null)
                {
                    req.TKCo = tkCo.MaTaiKhoan;
                    req.ClientTKCo = new MODELCombobox
                    {
                        Value = tkCo.Id.ToString(),
                        Text = $"{tkCo.MaTaiKhoan} - {tkCo.TenTaiKhoan}"
                    };
                }
            }
            result.Add(req);
        }
        return result;
    }

    //GET BY POST (INSERT/UPDATE)
    public BaseResponse<PostQuanLyThuRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostQuanLyThuRequest>();
        try
        {
            var result = new PostQuanLyThuRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Find(x => x.Id == request.Id);
            if (data == null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
                result.NgayChungTu = DateTime.Now;
            }
            else
            {
                result = _mapper.Map<PostQuanLyThuRequest>(data);
                result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                result.ChiTiets = GetListChiTiet(result.Id);
                result.IsEdit = true;
                result.TrangThai = TrangThaiPhieu(new List<Guid> { data.Id })[data.Id];
                var gd = result.ChiTiets.FirstOrDefault(x => x.NganHangId.HasValue || !string.IsNullOrWhiteSpace(x.TaiKhoanNganHang) || (x.GhiChu ?? "").StartsWith(DAU_GIAODICH));
                if (gd != null)
                {
                    result.NganHangId = gd.NganHangId;
                    result.TaiKhoanNganHang = gd.TaiKhoanNganHang;
                    (result.SoGiaoDich, result.NgayGiaoDich, result.HoaDonKyHieu, result.HoaDonSo, result.HoaDonNgay) = DocGiaoDich(gd.GhiChu);
                }

                if (data.DuAnId != Guid.Empty)
                {
                    var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == data.DuAnId && !x.IsDeleted);
                    if (duAn != null)
                    {
                        result.GiaTriHopDong = duAn.GiaTriHD ?? 0;
                    }

                    var daThuLuyKe = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>()
                        .GetAll(x => x.DuAnId == data.DuAnId && x.Id != data.Id && !x.IsDeleted)
                        .Sum(x => (double)(x.TongThu ?? 0));
                    result.DaThuLuyKe = daThuLuyKe;
                }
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
    // Phase 21 (30/11/2026): phiếu thu theo dự án mà để trống người nộp → lấy khách hàng (DM_CHUDAUTU dùng chung) của dự án
    private void NguoiNopTheoKhach(ENTITIES.DBContent.TAICHINH_QUANLYTHU p)
    {
        if (!string.IsNullOrWhiteSpace(p.NguoiNopTien) || p.DuAnId == null) return;
        var cdt = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == p.DuAnId)?.ChuDauTuId;
        if (cdt == null) return;
        var ten = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUDAUTU>().Find(x => x.Id == cdt && !x.IsDeleted)?.TenToChuc;
        if (!string.IsNullOrWhiteSpace(ten)) p.NguoiNopTien = ten;
    }

    public BaseResponse<MODELQuanLyThu> Insert(PostQuanLyThuRequest request)
    {
        var response = new BaseResponse<MODELQuanLyThu>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().GetAll(x => x.SoPhieu == request.SoPhieu && !x.IsDeleted);
            if (isExist.Any())
            {
                throw new Exception("Số phiếu đã tồn tại trong hệ thống");
            }
            KiemTraSoTien(request);
            var add = _mapper.Map<ENTITIES.DBContent.TAICHINH_QUANLYTHU>(request);
            add.IsDuyet = false; // duyệt là một bước riêng
            NguoiNopTheoKhach(add);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Add(add);

            #region Thêm tài liệu đính kèm

            //if (request.TepDinhKemIDs != null)
            //{
            //    var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);

            //    List<MODELTepDinhKem> lstAttachment = [];
            //    lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYTHU", request.FolderUpload);
            //    foreach (var attachment in lstAttachment)
            //    {
            //        var tepDinhKem = new ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM
            //        {
            //            Id = attachment.Id,
            //            QuanLyThuId = add.Id,
            //            TenTapTin = attachment.TenFile,
            //            MoRong = attachment.TenMoRong,
            //            KichThuoc = attachment.DoLon.Value,
            //            URL = attachment.Url
            //        };
            //        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM>().Add(tepDinhKem);
            //    }
            //}

            #endregion

            #region Lưu Định khoản kế toán
            request.ChiTiets = CoDongDinhKhoan(request);
            if (request.ChiTiets.Any())
            {
                int stt = 1;
                foreach (var item in request.ChiTiets)
                {
                    var ct = new ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET
                    {
                        Id = item.Id != Guid.Empty ? item.Id : Guid.NewGuid(),
                        PhieuThuId = add.Id,
                        STT = item.STT ?? stt++,
                        DienGiai = item.DienGiai,
                        NganHangId = request.NganHangId,
                        TaiKhoanNganHang = request.TaiKhoanNganHang,
                        GhiChu = GhiGiaoDich(request),
                        TKNoId = item.TKNoId,
                        TKCoId = item.TKCoId,
                        SoTien = item.SoTien,
                        NgayTao = DateTime.Now,
                        NguoiTao = add.NguoiTao,
                        NgaySua = DateTime.Now,
                        NguoiSua = add.NguoiTao,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Add(ct);
                }
            }
            #endregion

            if (request.GuiDuyet) GhiLichSu(add.Id, GUI_DUYET);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELQuanLyThu>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    public BaseResponse<MODELQuanLyThu> Update(PostQuanLyThuRequest request)
    {
        var response = new BaseResponse<MODELQuanLyThu>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().GetAll(x => x.Id != request.Id && x.SoPhieu == request.SoPhieu && !x.IsDeleted);
            if (isExist.Any())
            {
                throw new Exception("Số phiếu đã tồn tại trong hệ thống");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Find(x => x.Id == request.Id);
            if (update != null)
            {
                if (update.IsDuyet == true) throw new Exception("Phiếu đã duyệt, hãy bỏ duyệt trước khi sửa.");
                KiemTraSoTien(request);
                _mapper.Map(request, update);
                update.IsDuyet = false;
                NguoiNopTheoKhach(update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Update(update);

                #region Thêm tài liệu đính kèm
                //var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                //var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM>().GetAll(x => x.QuanLyThuId == update.Id
                //    && !dinhKemIds.Any(y => y == x.Id)).ToList();
                //foreach (var attachment in ListDinhKemCanXoa)
                //{
                //    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.URL);
                //    if (System.IO.File.Exists(fileDelete))
                //        System.IO.File.Delete(fileDelete);
                //}
                //_unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM>().DeleteRange(ListDinhKemCanXoa);

                //List<MODELTepDinhKem> lstAttachment = new();
                //lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYTHU", request.FolderUpload);
                //foreach (var attachment in lstAttachment)
                //{
                //    ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM tepDinhKem = new()
                //    {
                //        Id = attachment.Id,
                //        QuanLyThuId = update.Id,
                //        TenTapTin = attachment.TenFile,
                //        MoRong = attachment.TenMoRong,
                //        KichThuoc = attachment.DoLon.Value,
                //        URL = attachment.Url
                //    };
                //    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_DINHKEM>().Add(tepDinhKem);
                //}
                #endregion

                #region Lưu Định khoản kế toán
                var oldChiTiets = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>()
                    .GetAll(x => x.PhieuThuId == update.Id && (x.IsDeleted == false || x.IsDeleted == null)).ToList();

                var requestChiTiets = CoDongDinhKhoan(request);
                var requestIds = requestChiTiets
                    .Where(x => x.Id != Guid.Empty)
                    .Select(x => x.Id)
                    .ToHashSet();

                // 1. Xóa mềm những dòng cũ không còn trong danh sách gửi lên
                foreach (var old in oldChiTiets)
                {
                    if (!requestIds.Contains(old.Id))
                    {
                        old.IsDeleted = true;
                        old.NgayXoa = DateTime.Now;
                        old.NguoiXoa = update.NguoiSua;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Update(old);
                    }
                }

                // 2. Cập nhật dòng cũ hoặc thêm mới dòng chưa có
                int stt = 1;
                foreach (var item in requestChiTiets)
                {
                    var existing = oldChiTiets.FirstOrDefault(x => x.Id == item.Id && item.Id != Guid.Empty);
                    if (existing != null)
                    {
                        existing.STT = item.STT ?? stt++;
                        existing.DienGiai = item.DienGiai;
                        existing.NganHangId = request.NganHangId;
                        existing.TaiKhoanNganHang = request.TaiKhoanNganHang;
                        existing.GhiChu = GhiGiaoDich(request);
                        existing.TKNoId = item.TKNoId;
                        existing.TKCoId = item.TKCoId;
                        existing.SoTien = item.SoTien;
                        existing.NgaySua = DateTime.Now;
                        existing.NguoiSua = update.NguoiSua;
                        existing.IsDeleted = false;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Update(existing);
                    }
                    else
                    {
                        var ct = new ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET
                        {
                            Id = Guid.NewGuid(),
                            PhieuThuId = update.Id,
                            STT = item.STT ?? stt++,
                            DienGiai = item.DienGiai,
                            NganHangId = request.NganHangId,
                            TaiKhoanNganHang = request.TaiKhoanNganHang,
                            GhiChu = GhiGiaoDich(request),
                            TKNoId = item.TKNoId,
                            TKCoId = item.TKCoId,
                            SoTien = item.SoTien,
                            NgayTao = DateTime.Now,
                            NguoiTao = update.NguoiSua,
                            NgaySua = DateTime.Now,
                            NguoiSua = update.NguoiSua,
                            IsDeleted = false
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Add(ct);
                    }
                }
                #endregion

                if (request.GuiDuyet) GhiLichSu(update.Id, GUI_DUYET);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanLyThu>(update);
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
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Find(x => x.Id == request.Id);
            if (delete != null)
            {
                if (delete.IsDuyet == true) throw new Exception($"Phiếu {delete.SoPhieu} đã duyệt, hãy bỏ duyệt trước khi xoá.");
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Update(delete);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Find(x => x.Id == id);
                if (delete != null)
                {
                    if (delete.IsDuyet == true) throw new Exception($"Phiếu {delete.SoPhieu} đã duyệt, hãy bỏ duyệt trước khi xoá.");
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Update(delete);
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

    public BaseResponse<MODELThongKeThuDuAn> GetThongKeThuDuAn(GetThongKeThuDuAnRequest request)
    {
        var response = new BaseResponse<MODELThongKeThuDuAn>();
        try
        {
            var result = new MODELThongKeThuDuAn
            {
                DuAnId = request.DuAnId,
                PhieuThuId = request.PhieuThuId,
                GiaTriHopDong = 0,
                DaThuLuyKe = 0
            };

            if (request.DuAnId != Guid.Empty)
            {
                var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .Find(x => x.Id == request.DuAnId && !x.IsDeleted);
                if (duAn != null)
                {
                    result.GiaTriHopDong = duAn.GiaTriHD ?? 0;
                }

                var daThuLuyKe = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>()
                    .GetAll(x => x.DuAnId == request.DuAnId && (!request.PhieuThuId.HasValue || x.Id != request.PhieuThuId.Value) && !x.IsDeleted)
                    .Sum(x => (double)(x.TongThu ?? 0));
                result.DaThuLuyKe = daThuLuyKe;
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

    //CHECK DU LIEU DA DUOC GOI CHUA
    public bool KiemTraGui(Guid? id, Guid? nguoinhanid)
    {

        var result = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_LICHSU>().GetAll(x => x.QuanLyThuId == id && x.NguoiThaoTacId == nguoinhanid).OrderByDescending(x => x.NgayTao).FirstOrDefault();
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
                var duyet = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Find(x => x.Id == id);
                if (duyet is not null)
                {
                    if (duyet.IsDeleted) throw new Exception($"Phiếu {duyet.SoPhieu} đã bị xoá.");
                    if (duyet.IsDuyet == true) continue;
                    if ((duyet.TongThu ?? 0) <= 0) throw new Exception($"Phiếu {duyet.SoPhieu} chưa có số tiền thu.");
                    duyet.NguoiSua = username;
                    duyet.NgaySua = DateTime.Now;
                    duyet.NguoiDuyetId = user.Id;
                    duyet.IsDuyet = true;
                    GhiLichSu(duyet.Id, DUYET, user.Id);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Update(duyet);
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

    // ===== Lưu nháp, gửi duyệt, duyệt, bỏ duyệt: trạng thái đọc từ IsDuyet và dòng lịch sử mới nhất
    private const string GUI_DUYET = "Gửi duyệt", DUYET = "Duyệt", BO_DUYET = "Bỏ duyệt", DAU_GIAODICH = "GD:";

    private void GhiLichSu(Guid phieuId, string hanhDong, Guid? nguoi = null)
    {
        var userName = _contextAccessor.HttpContext.User.Identity.Name;
        nguoi ??= _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted)?.Id;
        _unitOfWork.GetRepository<TAICHINH_QUANLYTHU_LICHSU>().Add(new TAICHINH_QUANLYTHU_LICHSU
        {
            Id = Guid.NewGuid(), QuanLyThuId = phieuId, NgayTao = DateTime.Now, Action = hanhDong, NguoiThaoTacId = nguoi, IsTrangThai = hanhDong == DUYET
        });
    }

    private Dictionary<Guid, string> TrangThaiPhieu(List<Guid> ids)
    {
        if (ids.Count == 0) return new Dictionary<Guid, string>();
        var duyet = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => ids.Contains(x.Id) && x.IsDuyet == true).Select(x => x.Id).ToList().ToHashSet();
        var cho = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU_LICHSU>().GetAll(x => x.QuanLyThuId != null && ids.Contains(x.QuanLyThuId.Value)
                && (x.Action == GUI_DUYET || x.Action == DUYET || x.Action == BO_DUYET))
            .Select(x => new { x.QuanLyThuId, x.NgayTao, x.Action }).ToList()
            .GroupBy(x => x.QuanLyThuId!.Value).Where(g => g.OrderByDescending(x => x.NgayTao).First().Action == GUI_DUYET).Select(g => g.Key).ToHashSet();
        return ids.Distinct().ToDictionary(x => x, x => duyet.Contains(x) ? "DUYET" : cho.Contains(x) ? "CHO" : "NHAP");
    }

    public BaseResponse<string> GuiDuyet(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var trangThai = TrangThaiPhieu(request.Ids.ToList());
            foreach (var id in request.Ids)
            {
                var phieu = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dữ liệu");
                if (trangThai[id] != "NHAP") continue;
                if ((phieu.TongThu ?? 0) <= 0) throw new Exception($"Phiếu {phieu.SoPhieu} chưa có số tiền thu.");
                GhiLichSu(id, GUI_DUYET);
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

    public BaseResponse<string> BoDuyet(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            foreach (var id in request.Ids)
            {
                var phieu = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dữ liệu");
                if (phieu.IsDuyet != true) continue;
                phieu.IsDuyet = false;
                phieu.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                phieu.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().Update(phieu);
                GhiLichSu(id, BO_DUYET);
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

    // Tổng thu là tiền mặt cộng chuyển khoản; gửi duyệt thì không được thu quá giá trị hợp đồng và định khoản phải khớp
    private void KiemTraSoTien(PostQuanLyThuRequest request)
    {
        if (request.IsTienMat != null || request.IsChuyenKhoan != null)
        {
            var tong = (request.IsTienMat == true ? (decimal)(request.SoTienMat ?? 0) : 0) + (request.IsChuyenKhoan == true ? (decimal)(request.SoTienChuyenKhoan ?? 0) : 0);
            if (tong > 0) request.TongThu = tong;
        }
        if (!request.GuiDuyet) return;
        if ((request.TongThu ?? 0) <= 0) throw new Exception("Nhập số tiền thu trước khi gửi duyệt.");
        var dinhKhoan = (request.ChiTiets ?? new List<PostQuanLyThuChiTietRequest>()).Sum(x => x.SoTien);
        if (dinhKhoan > 0 && dinhKhoan != request.TongThu) throw new Exception($"Định khoản {dinhKhoan:n0} đ chưa khớp tổng thu {request.TongThu:n0} đ.");
        var giaTri = request.DuAnId.HasValue ? _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == request.DuAnId && !x.IsDeleted)?.GiaTriHD ?? 0 : 0;
        if (giaTri <= 0) return;
        var daThu = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => x.DuAnId == request.DuAnId && x.Id != request.Id && !x.IsDeleted).Sum(x => x.TongThu ?? 0);
        if (daThu + request.TongThu > (decimal)giaTri) throw new Exception($"Hợp đồng chỉ còn phải thu {Math.Max(0, (decimal)giaTri - daThu):n0} đ.");
    }

    private static string? GhiGiaoDich(PostQuanLyThuRequest r) =>
        string.IsNullOrWhiteSpace(r.SoGiaoDich) && r.NgayGiaoDich == null && !CoHoaDon(r) ? null : $"{DAU_GIAODICH}{Got(r.SoGiaoDich)}|{r.NgayGiaoDich:yyyy-MM-dd}" + (CoHoaDon(r) ? $"|{Got(r.HoaDonKyHieu)}|{Got(r.HoaDonSo)}|{r.HoaDonNgay:yyyy-MM-dd}" : "");

    private static bool CoHoaDon(PostQuanLyThuRequest r) => !string.IsNullOrWhiteSpace(r.HoaDonKyHieu) || !string.IsNullOrWhiteSpace(r.HoaDonSo) || r.HoaDonNgay != null;
    private static string Got(string? t) { t = (t ?? "").Trim().Replace("|", " "); return t.Length > 50 ? t[..50] : t; }

    private static (string? So, DateTime? Ngay, string? KyHieu, string? SoHoaDon, DateTime? NgayHoaDon) DocGiaoDich(string? ghiChu)
    {
        if (ghiChu == null || !ghiChu.StartsWith(DAU_GIAODICH)) return (null, null, null, null, null);
        var p = ghiChu[DAU_GIAODICH.Length..].Split('|');
        string? Chu(int i) => p.Length > i && p[i].Length > 0 ? p[i] : null;
        DateTime? Ngay(int i) => p.Length > i && DateTime.TryParseExact(p[i], "yyyy-MM-dd", null, System.Globalization.DateTimeStyles.None, out var d) ? d : null;
        return (Chu(0), Ngay(1), Chu(2), Chu(3), Ngay(4));
    }

    // Thông tin chuyển khoản nằm trên dòng định khoản: chưa có dòng nào thì tạo một dòng để giữ
    private static List<PostQuanLyThuChiTietRequest> CoDongDinhKhoan(PostQuanLyThuRequest r)
    {
        var ds = r.ChiTiets ?? new List<PostQuanLyThuChiTietRequest>();
        if (ds.Count == 0 && (r.NganHangId.HasValue || !string.IsNullOrWhiteSpace(r.TaiKhoanNganHang) || GhiGiaoDich(r) != null))
            ds.Add(new PostQuanLyThuChiTietRequest { Id = Guid.NewGuid(), STT = 1, DienGiai = r.LyDo, SoTien = r.TongThu ?? 0 });
        return ds;
    }

    public BaseResponse<List<MODELHopDongThu>> TimHopDong(string? tuKhoa)
    {
        var response = new BaseResponse<List<MODELHopDongThu>>();
        try
        {
            var q = (tuKhoa ?? "").Trim().ToLower();
            var ds = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && x.HopDongSo != null && x.HopDongSo != "" && (q == "" || x.HopDongSo.ToLower().Contains(q) || x.TenDuAn.ToLower().Contains(q)))
                .OrderByDescending(x => x.KyNgay).Take(20).Select(x => new { x.Id, x.HopDongSo, x.TenDuAn, x.GiaTriHD }).ToList();
            var ids = ds.Select(x => x.Id).ToList();
            var daThu = _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted && ids.Contains(x.DuAnId)).Select(x => new { x.DuAnId, x.TongThu }).ToList()
                .GroupBy(x => x.DuAnId).ToDictionary(g => g.Key, g => (double)g.Sum(x => x.TongThu ?? 0));
            response.Data = ds.Select(x => new MODELHopDongThu { DuAnId = x.Id, SoHopDong = x.HopDongSo!, TenDuAn = x.TenDuAn, ConPhaiThu = Math.Max(0, (x.GiaTriHD ?? 0) - daThu.GetValueOrDefault(x.Id)) }).ToList();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELSoDuTaiKhoan> SoDuTaiKhoan(SoDuTaiKhoanRequest request)
    {
        var response = new BaseResponse<MODELSoDuTaiKhoan>();
        try
        {
            var tk = _unitOfWork.GetRepository<DM_TAIKHOANKETOAN>().Find(x => x.Id == request.TaiKhoanId) ?? throw new Exception("Không tìm thấy tài khoản");
            var ngay = (request.Ngay ?? DateTime.Today).Date;
            DateTime hetNgay = ngay.AddDays(1), hetThang = new DateTime(ngay.Year, ngay.Month, 1).AddMonths(1);
            var dong = (from d in _unitOfWork.GetRepository<TAICHINH_QUANLYTHU_CHITIET>().GetAll(x => x.IsDeleted != true && (x.TKNoId == tk.Id || x.TKCoId == tk.Id))
                        join p in _unitOfWork.GetRepository<TAICHINH_QUANLYTHU>().GetAll(x => !x.IsDeleted && x.IsDuyet == true) on d.PhieuThuId equals p.Id
                        select new { Ngay = p.NgayChungTu ?? p.NgayTao, No = d.TKNoId == tk.Id, d.SoTien }).ToList()
                .Select(x => (x.Ngay, Tien: x.No ? x.SoTien : -x.SoTien))
                .Concat((from d in _unitOfWork.GetRepository<TAICHINH_QUANLYCHI_DINHKHOAN>().GetAll(x => !x.IsDeleted && (x.TaiKhoanNoId == tk.Id || x.TaiKhoanCoId == tk.Id))
                         join p in _unitOfWork.GetRepository<TAICHINH_QUANLYCHI>().GetAll(x => !x.IsDeleted && x.IsDuyet == true) on d.PhieuChiId equals p.Id
                         select new { Ngay = p.NgayChungTu ?? p.NgayTao, No = d.TaiKhoanNoId == tk.Id, d.SoTien }).ToList()
                    .Select(x => (x.Ngay, Tien: x.No ? (decimal)x.SoTien : -(decimal)x.SoTien))).ToList();
            response.Data = new MODELSoDuTaiKhoan
            {
                Ma = tk.MaTaiKhoan, Ten = tk.TenTaiKhoan,
                CuoiNgay = dong.Where(x => x.Ngay < hetNgay).Sum(x => x.Tien), CuoiThang = dong.Where(x => x.Ngay < hetThang).Sum(x => x.Tien)
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> GuiThongTin(QuanLyThuDuyetRequest request)
    {
        var username = _contextAccessor.HttpContext.User.Identity.Name;
        var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().First(x => x.UserName == username);
        var response = new BaseResponse<string>();
        try
        {
            if (request.Id is not null)
            {
                var duyet = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Find(x => x.Id == request.Id);
                if (duyet is not null)
                {
                    if (KiemTraGui(request.Id, request.NguoiNhanId) == true && request.LyDoTraVe == null || request.LyDoTraVe == "")
                    {
                        throw new Exception("Lý do trả về bắt buộc nhập");

                    }
                    #region XỬ LÝ LƯU VÀO BẢNG LỊCH SỬ
                    var thongtin = new TAICHINH_QUANLYTHU_LICHSU();
                    thongtin.Id = Guid.NewGuid();
                    thongtin.QuanLyThuId = duyet.Id;
                    thongtin.NgayTao = DateTime.Now;
                    thongtin.NguoiNhanId = request.NguoiNhanId;
                    thongtin.IsTrangThai = request.IsTrangThai;
                    thongtin.Action = KiemTraGui(request.Id, request.NguoiNhanId) == false ? "Gửi" : "Trả về";
                    thongtin.NguoiThaoTacId = user.Id;
                    thongtin.LyDoTraVe = request.LyDoTraVe;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_LICHSU>().Add(thongtin);
                    #endregion
                    #region XỬ LÝ LOGIC VÀO BẢN CHÍNH
                    duyet.NguoiSua = username;
                    duyet.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU>().Update(duyet);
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

    public BaseResponse<GetListPagingResponse> GetListChiTiet(PostQuanLyThuChiTietGetListRequest request)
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
                new SqlParameter("@iPhieuThuId", request.PhieuThuId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyThuChiTiet>().ExcuteStoredProcedure("sp_TAICHINH_QUANLYTHU_CHITIET_GetListPaging", parameters).ToList();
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

    public BaseResponse<MODELQuanLyThuChiTiet> InsertChiTiet(PostQuanLyThuChiTietRequest request)
    {
        var response = new BaseResponse<MODELQuanLyThuChiTiet>();
        try
        {
            var add = _mapper.Map<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>(request);
            add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
            _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Add(add);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELQuanLyThuChiTiet>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELQuanLyThuChiTiet> UpdateChiTiet(PostQuanLyThuChiTietRequest request)
    {
        var response = new BaseResponse<MODELQuanLyThuChiTiet>();
        try
        {
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Find(x => x.Id == request.Id);
            if (update is not null)
            {
                _mapper.Map(request, update);
                _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELQuanLyThuChiTiet>(update);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAICHINH_QUANLYTHU_CHITIET>().Delete(delete);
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
}