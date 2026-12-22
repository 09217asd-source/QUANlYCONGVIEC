using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.HOSODUAN.Dtos;
using MODELS.DUAN.HOSODUAN.Requests;

namespace REPONSITORY.DUAN.HOSODUAN;

[RegisterClassAsTransient]
public class HOSODUANService : IHOSODUANService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IMapper _mapper;
    private readonly IHttpContextAccessor _contextAccessor;
    private readonly IWebHostEnvironment _webHostEnvironment;

    public HOSODUANService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
        _webHostEnvironment = webHostEnvironment;
    }

    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(PostHoSoDuAnGetListRequest request)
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
                new SqlParameter("@iDuAnId", request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iLoaiHoSoId", request.LoaiHoSoId.HasValue ? request.LoaiHoSoId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELHoSoDuAn>().ExcuteStoredProcedure("sp_DUAN_HOSODUAN_GetListPaging", parameters).ToList();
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

    //GET BY ID
    public BaseResponse<MODELHoSoDuAn> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELHoSoDuAn>();
        try
        {
            var result = new MODELHoSoDuAn();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data is null)
            {
                throw new Exception("Không tìm thấy thông tin");
            }
            else
            {
                result = _mapper.Map<MODELHoSoDuAn>(data);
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
    public BaseResponse<PostHoSoDuAnRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostHoSoDuAnRequest>();
        try
        {
            var result = new PostHoSoDuAnRequest();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Find(x => x.Id == request.Id);
            if (data is null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
            }
            else
            {
                result = _mapper.Map<PostHoSoDuAnRequest>(data);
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
    public BaseResponse<MODELHoSoDuAn> Insert(PostHoSoDuAnRequest request)
    {
        var response = new BaseResponse<MODELHoSoDuAn>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>()
                .Find(x => x.LoaiHoSoId == request.LoaiHoSoId && x.DuAnId == request.DuAnId && !x.IsDeleted);
            if (isExist is not null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var add = _mapper.Map<ENTITIES.DBContent.DUAN_HOSODUAN>(request);
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Add(add);
            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELHoSoDuAn>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //UPDATE
    public BaseResponse<MODELHoSoDuAn> Update(PostHoSoDuAnRequest request)
    {
        var response = new BaseResponse<MODELHoSoDuAn>();
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>()
                .Find(x => x.Id != request.Id && x.LoaiHoSoId == request.LoaiHoSoId && x.DuAnId == request.DuAnId && !x.IsDeleted);
            if (isExist is not null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Find(x => x.Id == request.Id);
            if (update is not null)
            {
                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHoSoDuAn>(update);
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
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Find(x => x.Id == request.Id);
            if (delete is not null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Update(delete);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>().Update(delete);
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

    public BaseResponse<GetListPagingResponse> GetListTepDinhKem(PostHoSoDuAn_TepDinhKemGetListRequest request)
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
                new SqlParameter("@iHoSoDuAnId", request.HoSoDuAnId),
                new SqlParameter("@iLoaiHoSoId", request.LoaiHoSoId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELHoSoDuAn_TepDinhKem_SP>()
                .ExcuteStoredProcedure("sp_DUAN_HOSODUAN_TEPDINHKEM_GetListPaging", parameters)
                .ToList();
            var items = result.Select(x => new MODELHoSoDuAn_TepDinhKem
            {
                Id = x.Id,
                BieuMauId = x.BieuMauId,
                TenBieuMau = x.TenBieuMau,
                GhiChu = x.GhiChu,
                TepDinhKem = _mapper.Map<MODELTepDinhKem>(x),
                TepDinhKemBieuMau = new MODELTepDinhKem
                {
                    TenTapTinFull = x.TenTapTinFullBieuMau,
                    Url = x.UrlBieuMau
                }
            }).ToList();
            items.ForEach(x =>
            {
                x.TepDinhKem.TenTapTinFull = x.TepDinhKem.TenFile + x.TepDinhKem.TenMoRong;
            });
            var responseData = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = items,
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

    public BaseResponse<MODELHoSoDuAn_TepDinhKem> InsertTepDinhKem(PostHoSoDuAn_TepDinhKemRequest request)
    {
        var response = new BaseResponse<MODELHoSoDuAn_TepDinhKem>();
        try
        {
            var add = _mapper.Map<ENTITIES.DBContent.DUAN_HOSODUAN_TEPDINHKEM>(request);
            add.Id = (request.TepDinhKem.Id != Guid.Empty ? request.TepDinhKem.Id : Guid.NewGuid());
            List<MODELTepDinhKem> lstAttachment = [];
            lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "HOSODUAN_TEPDINHKEM", request.FolderUpload);
            if (lstAttachment.Any())
            {
                _mapper.Map(lstAttachment[0], add);
            }
            add.LienKetId = request.TepDinhKem.LienKetId;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN_TEPDINHKEM>().Add(add);

            _unitOfWork.Commit();

            response.Data = _mapper.Map<MODELHoSoDuAn_TepDinhKem>(add);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELHoSoDuAn_TepDinhKem> UpdateTepDinhKem(PostHoSoDuAn_TepDinhKemRequest request)
    {
        var response = new BaseResponse<MODELHoSoDuAn_TepDinhKem>();
        try
        {
            //var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN>()
            //    .Find(x => x.Id != request.Id);
            //if(isExist is not null)
            //{
            //    throw new Exception("Dữ liệu đã tồn tại");
            //}
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN_TEPDINHKEM>().Find(x => x.Id == request.TepDinhKem.Id);
            if (update is not null)
            {
                // 06/12/2026: bản cũ trước khi thay tệp (ghi nhật ký HT_TEP_DAXOA thành một dòng phiên bản mới → phục hồi được, không đè tệp hiện tại)
                var banCu = new Dictionary<string, object?> { ["Id"] = Guid.NewGuid(), ["LienKetId"] = update.LienKetId, ["BieuMauId"] = update.BieuMauId, ["GhiChu"] = update.GhiChu,
                    ["TenFile"] = update.TenFile, ["TenMoRong"] = update.TenMoRong, ["DoLon"] = update.DoLon, ["Url"] = update.Url };
                _mapper.Map(request, update);
                var newFile = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "HOSODUAN_TEPDINHKEM", request.FolderUpload);
                if (newFile.Any())
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, update.Url);
                    bool cungDuong = string.Equals((update.Url ?? "").Replace('\\', '/'), (newFile[0].Url ?? "").Replace('\\', '/'), StringComparison.OrdinalIgnoreCase);   // tệp mới đè đúng chỗ cũ → không đụng
                    if (!cungDuong && System.IO.File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: giữ tệp cũ trong thùng rác thay vì xoá hẳn
                    if (!cungDuong && !string.IsNullOrEmpty(banCu["Url"]?.ToString()))
                        MODELS.COMMON.TepThungRac.GhiThayThe(_contextAccessor.HttpContext, "DUAN_HOSODUAN_TEPDINHKEM", request.TepDinhKem.Id, banCu);
                    _mapper.Map(newFile[0], update);
                    update.Id = request.TepDinhKem.Id;
                    update.LienKetId = request.TepDinhKem.LienKetId;
                }
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN_TEPDINHKEM>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELHoSoDuAn_TepDinhKem>(update);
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

    public BaseResponse<string> DeleteListTepDinhKem(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            foreach (var id in request.Ids)
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN_TEPDINHKEM>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, delete.Url);
                    if (System.IO.File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_HOSODUAN_TEPDINHKEM>().Delete(delete);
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

    public BaseResponse<MODELHoSoDuAn_Export> GetListExportTepDinhKem(
        PostHoSoDuAn_TepDinhKemGetListRequest request)
    {
        var response = new BaseResponse<MODELHoSoDuAn_Export>();
        try
        {
            SqlParameter oMaDuAn = new()
            {
                ParameterName = "@oMaDuAn",
                SqlDbType = System.Data.SqlDbType.NVarChar,
                Size = 500,
                Direction = System.Data.ParameterDirection.Output
            };
            SqlParameter oDuAn = new()
            {
                ParameterName = "@oDuAn",
                SqlDbType = System.Data.SqlDbType.NVarChar,
                Size = 500,
                Direction = System.Data.ParameterDirection.Output
            };
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iHoSoDuAnId", request.HoSoDuAnId),
                new SqlParameter("@iLoaiHoSoId", request.LoaiHoSoId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                oMaDuAn,
                oDuAn,
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELHoSoDuAn_TepDinhKem_Export>()
                .ExcuteStoredProcedure("sp_DUAN_HOSODUAN_TEPDINHKEM_EXPORT_GetList", parameters);
            var data = new MODELHoSoDuAn_Export
            {
                MaDuAn = oMaDuAn.Value?.ToString(),
                DuAn = oDuAn.Value?.ToString(),
                TepDinhKem = result
            };
            response.Data = data;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    #region Hồ sơ của dự án theo hồ sơ mẫu
    private string NguoiDung => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";

    // Loại hồ sơ có mẫu đang dùng: loại → (tên, giấy tờ)
    private Dictionary<Guid, (string Ten, List<NGHIEPVU_HOSOMAU_BIEUMAU> GiayTo)> MauTheoLoai()
    {
        var mau = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU>().GetAll(x => !x.IsDeleted).ToList().Where(x => x.LoaiHoSoId.HasValue).GroupBy(x => x.LoaiHoSoId!.Value).ToDictionary(g => g.Key, g => g.First().Id);
        var bm = _unitOfWork.GetRepository<NGHIEPVU_HOSOMAU_BIEUMAU>().GetAll().ToList().ToLookup(x => x.LienKetId);
        return _unitOfWork.GetRepository<DM_LOAIHOSO>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id, x =>
        {
            var ds = mau.TryGetValue(x.Id, out var m) ? bm[m].ToList() : new List<NGHIEPVU_HOSOMAU_BIEUMAU>();
            ds.Sort((a, b) => REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.SoSanhTen(a.TenBieuMau, b.TenBieuMau));
            return (x.TenGoi, ds);
        });
    }

    private string MaLoai(Guid? loaiHopDongId, Guid? loaiDuAnId, REPONSITORY.DANHMUC.QUANLYCHIService.BoCauHinh ch)
    {
        var hd = ch.LoaiHopDong(loaiHopDongId);
        var ma = hd == null ? "CHUNG" : REPONSITORY.DUAN.QUANLYDUAN.QUANLYDUANService.LoaiQuyTrinh(hd.Ma, hd.TenGoi);
        if (ma != "CHUNG" || loaiDuAnId is not Guid id) return ma;
        var l = _unitOfWork.GetRepository<DM_LOAIDUAN>().Find(x => x.Id == id);
        return REPONSITORY.DUAN.QUANLYDUAN.QUANLYDUANService.LoaiQuyTrinh(l?.Ma, l?.TenGoi);
    }

    // Bộ hồ sơ của loại hợp đồng: đã cấu hình thì theo cấu hình, chưa thì theo gợi ý
    private static List<string> BoHoSoCua(Guid? loaiHopDongId, string maLoai, REPONSITORY.DANHMUC.QUANLYCHIService.BoCauHinh ch)
    {
        var dat = ch.HoSo(loaiHopDongId);
        return dat.Count > 0 ? dat : REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.TenGoiY(maLoai);
    }

    public BaseResponse<MODELHoSoCuaDuAn> HoSo(Guid duAnId)
    {
        var response = new BaseResponse<MODELHoSoCuaDuAn>();
        try
        {
            var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == duAnId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án");
            var ch = REPONSITORY.DANHMUC.QUANLYCHIService.DocCauHinh(_unitOfWork);
            var mau = MauTheoLoai();
            var hoSo = _unitOfWork.GetRepository<DUAN_HOSODUAN>().GetAll(x => !x.IsDeleted && x.DuAnId == duAnId).OrderBy(x => x.NgayTao).ToList();
            var ids = hoSo.Select(x => x.Id).ToList();
            var tep = _unitOfWork.GetRepository<DUAN_HOSODUAN_TEPDINHKEM>().GetAll(x => ids.Contains(x.LienKetId)).ToList().Where(x => !string.IsNullOrEmpty(x.Url)).ToLookup(x => x.LienKetId);
            var kq = new MODELHoSoCuaDuAn { DuAnId = duAnId, MaDuAn = duAn.MaDuAn, TenDuAn = duAn.TenDuAn, MaLoai = MaLoai(duAn.LoaiHopDongId, duAn.LoaiDuAnId, ch) };
            foreach (var h in hoSo)
            {
                var (ten, giayTo) = mau.TryGetValue(h.LoaiHoSoId, out var m) ? m : ("Loại hồ sơ đã bỏ", new List<NGHIEPVU_HOSOMAU_BIEUMAU>());
                var theo = tep[h.Id].ToLookup(x => x.BieuMauId);
                static MODELHoSoTep Tep(DUAN_HOSODUAN_TEPDINHKEM x) => new() { Id = x.Id, TenFile = x.TenFile, TenMoRong = x.TenMoRong, DoLon = x.DoLon, Url = x.Url, GhiChu = x.GhiChu };
                var n = new MODELHoSoNhom { Id = h.Id, LoaiHoSoId = h.LoaiHoSoId, Ten = ten };
                n.Muc.AddRange(giayTo.Select(g => new MODELHoSoMuc { BieuMauId = g.Id, Ten = REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.TenGiayTo(g.TenBieuMau), TenTepMau = string.IsNullOrEmpty(g.Url) ? null : g.TenFile + g.TenMoRong, UrlMau = string.IsNullOrEmpty(g.Url) ? null : g.Url, Tep = theo[g.Id].Select(Tep).ToList() }));
                // Tệp không còn ứng với giấy tờ nào của mẫu vẫn phải thấy
                var co = giayTo.Select(g => g.Id).ToHashSet();
                var khac = tep[h.Id].Where(x => !co.Contains(x.BieuMauId)).Select(Tep).ToList();
                if (khac.Count > 0) n.Muc.Add(new MODELHoSoMuc { Ten = "Giấy tờ khác", Tep = khac });
                kq.Nhom.Add(n);
            }
            var dung = hoSo.Select(x => x.LoaiHoSoId).ToHashSet();
            kq.Mau = mau.Where(x => !dung.Contains(x.Key)).Select(x => new MODELHoSoMauGon { LoaiHoSoId = x.Key, Ten = x.Value.Ten, SoGiayTo = x.Value.GiayTo.Count }).OrderByDescending(x => x.SoGiayTo > 0).ThenBy(x => x.Ten).ToList();
            kq.GoiY = BoHoSoCua(duAn.LoaiHopDongId, kq.MaLoai, ch);
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELHoSoTongHop> TongHop()
    {
        var response = new BaseResponse<MODELHoSoTongHop>();
        try
        {
            var mau = MauTheoLoai();
            var loai = _unitOfWork.GetRepository<DM_LOAIDUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenGoi }).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var cdt = _unitOfWork.GetRepository<DM_CHUDAUTU>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.TenToChuc }).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
            var hoSo = _unitOfWork.GetRepository<DUAN_HOSODUAN>().GetAll(x => !x.IsDeleted).Select(x => new { x.Id, x.DuAnId, x.LoaiHoSoId }).ToList().ToLookup(x => x.DuAnId);
            var tep = _unitOfWork.GetRepository<DUAN_HOSODUAN_TEPDINHKEM>().GetAll(x => x.Url != null && x.Url != "").Select(x => new { x.LienKetId, x.BieuMauId }).ToList().ToLookup(x => x.LienKetId);
            var kq = new MODELHoSoTongHop { Mau = mau.Select(x => new MODELHoSoMauGon { LoaiHoSoId = x.Key, Ten = x.Value.Ten, SoGiayTo = x.Value.GiayTo.Count }).Where(x => x.SoGiayTo > 0).OrderBy(x => x.Ten).ToList() };
            foreach (var x in _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted).OrderByDescending(x => x.NgayTao).Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.ChuDauTu, x.ChuDauTuId, x.LoaiDuAnId }).ToList())
            {
                var d = new MODELHoSoDong { DuAnId = x.Id, MaDuAn = x.MaDuAn, TenDuAn = x.TenDuAn, ChuDauTu = x.ChuDauTuId is Guid c ? cdt.GetValueOrDefault(c, x.ChuDauTu ?? "") : x.ChuDauTu, Loai = x.LoaiDuAnId is Guid l ? loai.GetValueOrDefault(l, "") : "" };
                foreach (var h in hoSo[x.Id])
                {
                    d.SoLoai++; d.SoTep += tep[h.Id].Count();
                    if (!mau.TryGetValue(h.LoaiHoSoId, out var m)) continue;
                    var co = tep[h.Id].Select(t => t.BieuMauId).ToHashSet();
                    d.SoGiayTo += m.GiayTo.Count; d.DaCo += m.GiayTo.Count(g => co.Contains(g.Id));
                    d.Thieu.AddRange(m.GiayTo.Where(g => !co.Contains(g.Id)).Select(g => m.Ten + ": " + REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.TenGiayTo(g.TenBieuMau)));
                }
                d.TrangThai = d.SoLoai == 0 ? "CHUA" : d.DaCo < d.SoGiayTo ? "THIEU" : "DU";
                kq.DuAn.Add(d);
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

    public BaseResponse<string> ApDung(ApDungHoSoRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var ids = request.DuAnIds.Distinct().ToList();
            if (ids.Count == 0) throw new Exception("Chưa chọn dự án.");
            if (ids.Count > 200) throw new Exception("Mỗi lần áp dụng tối đa 200 dự án.");
            if (!request.TheoLoai && request.LoaiHoSoIds.Count == 0) throw new Exception("Chưa chọn hồ sơ mẫu.");
            var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => !x.IsDeleted && ids.Contains(x.Id)).Select(x => new { x.Id, x.LoaiDuAnId, x.LoaiHopDongId }).ToList();
            var ch = REPONSITORY.DANHMUC.QUANLYCHIService.DocCauHinh(_unitOfWork);
            var tenTheoDuAn = new Dictionary<Guid, List<string>>();
            if (request.TheoLoai)
            {
                foreach (var x in duAn) tenTheoDuAn[x.Id] = BoHoSoCua(x.LoaiHopDongId, MaLoai(x.LoaiHopDongId, x.LoaiDuAnId, ch), ch);
                var tao = new REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService(_unitOfWork, _mapper, _contextAccessor, _webHostEnvironment).TaoMauGoiY(new MODELS.NGHIEPVU.HOSOMAU.Dtos.TaoMauGoiYRequest { Ten = tenTheoDuAn.Values.SelectMany(x => x).Distinct().ToList() });
                if (tao.Error) throw new Exception(tao.Message);
            }
            var loai = _unitOfWork.GetRepository<DM_LOAIHOSO>().GetAll(x => !x.IsDeleted).ToList();
            var daCo = _unitOfWork.GetRepository<DUAN_HOSODUAN>().GetAll(x => !x.IsDeleted && ids.Contains(x.DuAnId)).Select(x => new { x.DuAnId, x.LoaiHoSoId }).ToList().Select(x => (x.DuAnId, x.LoaiHoSoId)).ToHashSet();
            int them = 0; var now = DateTime.Now;
            foreach (var x in duAn)
            {
                var chon = request.TheoLoai ? tenTheoDuAn[x.Id].Select(t => loai.FirstOrDefault(l => string.Equals(l.TenGoi.Trim(), t, StringComparison.OrdinalIgnoreCase))?.Id).Where(i => i.HasValue).Select(i => i!.Value) : request.LoaiHoSoIds.Where(i => loai.Any(l => l.Id == i));
                foreach (var l in chon.Distinct().ToList())
                {
                    if (!daCo.Add((x.Id, l))) continue;
                    var tao = now.AddMilliseconds(10 * ++them);
                    _unitOfWork.GetRepository<DUAN_HOSODUAN>().Add(new DUAN_HOSODUAN { Id = Guid.NewGuid(), DuAnId = x.Id, LoaiHoSoId = l, NgayTao = tao, NguoiTao = NguoiDung, NgaySua = tao, NguoiSua = NguoiDung, IsActived = true, IsDeleted = false });
                }
            }
            if (them > 0) _unitOfWork.Commit();
            response.Data = them > 0 ? $"Đã thêm {them} bộ hồ sơ cho {duAn.Count} dự án" : "Dự án đã có đủ các hồ sơ này";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<string> BoHoSo(Guid id)
    {
        var response = new BaseResponse<string>();
        try
        {
            var h = _unitOfWork.GetRepository<DUAN_HOSODUAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy hồ sơ.");
            if (_unitOfWork.GetRepository<DUAN_HOSODUAN_TEPDINHKEM>().GetAll(x => x.LienKetId == id && x.Url != null && x.Url != "").Any()) throw new Exception("Hồ sơ đã có tệp, hãy xóa tệp trước.");
            h.IsDeleted = true; h.NguoiXoa = NguoiDung; h.NgayXoa = DateTime.Now;
            _unitOfWork.GetRepository<DUAN_HOSODUAN>().Update(h);
            _unitOfWork.Commit();
            response.Data = "Đã bỏ hồ sơ khỏi dự án";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    // Nhận các tệp vừa tải lên thư mục tạm, mỗi tệp một dòng
    public BaseResponse<string> LuuTep(LuuTepHoSoRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            if (!Guid.TryParse(request.FolderUpload, out var thuMuc)) throw new Exception("Thư mục tải lên không hợp lệ.");
            var h = _unitOfWork.GetRepository<DUAN_HOSODUAN>().Find(x => x.Id == request.HoSoId && !x.IsDeleted) ?? throw new Exception("Không tìm thấy hồ sơ.");
            if (request.BieuMauId != Guid.Empty && !(MauTheoLoai().TryGetValue(h.LoaiHoSoId, out var m) && m.GiayTo.Any(x => x.Id == request.BieuMauId))) throw new Exception("Giấy tờ không thuộc hồ sơ này.");
            if ((request.GhiChu ?? "").Length > 500) throw new Exception("Ghi chú quá dài.");
            var tep = MODELS.COMMON.CommonFunc.UploadData(Guid.NewGuid(), _webHostEnvironment.WebRootPath, "HOSODUAN_TEPDINHKEM", thuMuc.ToString());
            if (tep.Count == 0) throw new Exception("Chưa nhận được tệp.");
            foreach (var t in tep)
                _unitOfWork.GetRepository<DUAN_HOSODUAN_TEPDINHKEM>().Add(new DUAN_HOSODUAN_TEPDINHKEM { Id = Guid.NewGuid(), LienKetId = h.Id, BieuMauId = request.BieuMauId, GhiChu = request.GhiChu, TenFile = t.TenFile, TenMoRong = t.TenMoRong, DoLon = t.DoLon ?? 0, Url = t.Url });
            _unitOfWork.Commit();
            response.Data = $"Đã lưu {tep.Count} tệp";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    #endregion

    #region Mọi tệp của công việc, dự án
    private static readonly string[] QUYEN_VIEC = { "quanlycongvieccontroller", "trangthaicongvieccontroller" }, QUYEN_DUAN = { "quanlyduancontroller", "theodoiduancontroller", "phancongduancontroller" };
    private static readonly System.Text.RegularExpressions.Regex TEP_HTML = new(@"(?:src|href)\s*=\s*[""'](?<u>[^""']*?Files/[^""']+?)[""']", System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.Compiled);

    /// <summary>Số tệp của từng dòng trên lưới, chỉ đếm nguồn người xem có quyền; dòng không có tệp thì không trả</summary>
    public BaseResponse<Dictionary<string, int>> DemTep(string loai, List<Guid> ids, Func<string, bool>? xem = null)
    {
        var response = new BaseResponse<Dictionary<string, int>> { Data = new() };
        try
        {
            ids = (ids ?? new()).Where(x => x != Guid.Empty).Distinct().Take(500).ToList();
            if (ids.Count == 0) return response;
            bool Co(params string[] c) => xem == null || c.Any(xem);
            IQueryable<T> R<T>(System.Linq.Expressions.Expression<Func<T, bool>> f) where T : class => _unitOfWork.GetRepository<T>().GetAll(f);
            void Dem(IQueryable<Guid> khoa) { foreach (var x in khoa.GroupBy(x => x).Select(g => new { g.Key, So = g.Count() }).ToList()) response.Data[x.Key.ToString()] = response.Data.GetValueOrDefault(x.Key.ToString()) + x.So; }
            switch (loai)
            {
                case "VANBAN" when Co("quanlyvanbandencontroller", "quanlyvanbandicontroller", "quanlyvanbancontroller"): Dem(R<DUAN_QUANLYVANBAN_TEPDINHKEM>(x => ids.Contains(x.LienKetQLVBId)).Select(x => x.LienKetQLVBId)); return response;
                case "PHIEUCHI" when Co("quanlychicontroller"): Dem(R<TAICHINH_QUANLYCHI_DINHKEM>(x => ids.Contains(x.QuanLyChiId)).Select(x => x.QuanLyChiId)); return response;
                case "PHIEUTHU" when Co("quanlythucontroller"): Dem(R<TAICHINH_QUANLYTHU_DINHKEM>(x => ids.Contains(x.QuanLyThuId)).Select(x => x.QuanLyThuId)); return response;
                case "TAMUNG" when Co("quanlytamungcontroller"): Dem(R<QUANLYTAMUNG_DINHKEM>(x => ids.Contains(x.QuanLyTamUngId)).Select(x => x.QuanLyTamUngId)); return response;
                case "THANHTOANTU" when Co("quanlythanhtoantamungcontroller"):
                    Dem(R<QUANLYTHANHTOANTAMUNG_DINHKEM>(x => ids.Contains(x.QuanLyThanhToanTamUngId)).Select(x => x.QuanLyThanhToanTamUngId));
                    Dem(from t in R<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>(x => true) join c in R<DM_QUANLYTHANHTOANTAMUNG_CHITIET>(x => x.QuanLyThanhToanTamUngId != null && ids.Contains(x.QuanLyThanhToanTamUngId.Value)) on t.LienKetId equals c.Id select c.QuanLyThanhToanTamUngId!.Value); return response;
                case "DENGHI" when Co("quanlydenghithanhtoancontroller"):
                    Dem(R<QUANLYDENGHITHANHTOAN_DINHKEM>(x => ids.Contains(x.QuanLyDeNghiThanhToanId)).Select(x => x.QuanLyDeNghiThanhToanId));
                    Dem(from t in R<DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>(x => true) join c in R<DM_QUANLYDENGHITHANHTOAN_CHITIET>(x => !x.IsDeleted && x.QuanLyDeNghiThanhToanId != null && ids.Contains(x.QuanLyDeNghiThanhToanId.Value)) on t.LienKetId equals c.Id select c.QuanLyDeNghiThanhToanId!.Value); return response;
                case "YEUCAU" when Co("noidungyeucaucontroller", "quanlycongvieccontroller"): Dem(R<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); return response;
                case "HOSO" when Co("hosoduancontroller", "theodoiduancontroller"): Dem(R<DUAN_HOSODUAN_TEPDINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); return response;
                case "TAISAN" when Co("thongtintaisancontroller"): Dem(R<THONGTINTAISAN_TEPDINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); return response;
                case "TAISANXL" when Co("taisancanxulycontroller"): Dem(R<TAISAN_TAISANCANXULY_TEPDINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); return response;
                case "CHUNGTU" when Co("quanlychungtucontroller"): Dem(R<DM_QUANLYCHUNGTU_TEPDINHKEM>(x => ids.Contains(x.LienKetChungTuId)).Select(x => x.LienKetChungTuId)); return response;
                case "THONGBAO" when Co("thongbaocontroller"): Dem(R<HETHONG_THONGBAO_TEPDINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); return response;
                case "CHAMCONG" when Co("quanlychamcongcontroller", "dulieuchamcongcontroller"): Dem(R<CHAMCONG_DINHKEM>(x => ids.Contains(x.ChamCongId)).Select(x => x.ChamCongId)); return response;
                // 06/12/2026 — số 📎 trên lưới Chi phí dự án (cây + tự chi) và Đề xuất mua hàng; cùng quyền với Tất cả tệp
                case "CHIPHI" when Co("cayduancontroller", "chiphiduancontroller"): Dem(R<DUAN_CAYDUAN_CHIPHI_DINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); Dem(R<DUAN_CHIPHI_TUCHI_DINHKEM>(x => ids.Contains(x.LienKetId)).Select(x => x.LienKetId)); return response;
                case "DEXUAT" when Co("dexuatmuahangcontroller", "quanlychicontroller"): Dem(R<DM_DEXUATMUAHANG_DINHKEM>(x => ids.Contains(x.DeXuatId)).Select(x => x.DeXuatId)); return response;
                case "DUAN" or "VIEC": break;
                default: return response;
            }
            // Dự án, công việc: cùng các nguồn với màn xem mọi tệp, một tệp trên đĩa chỉ đếm một lần
            var gom = new Dictionary<Guid, HashSet<string>>();
            void Them(Guid k, string? url)
            {
                if (string.IsNullOrWhiteSpace(url)) return;
                if (!gom.TryGetValue(k, out var h)) gom[k] = h = new(StringComparer.OrdinalIgnoreCase);
                h.Add(Uri.UnescapeDataString(url.Trim().Replace('\\', '/').TrimStart('~').TrimStart('/').Split('?', '#')[0]));
            }
            void Html(Guid k, string? html) { if (!string.IsNullOrEmpty(html) && html.IndexOf("Files/", StringComparison.OrdinalIgnoreCase) >= 0) foreach (System.Text.RegularExpressions.Match m in TEP_HTML.Matches(html)) { var u = System.Net.WebUtility.HtmlDecode(m.Groups["u"].Value); Them(k, u[u.IndexOf("Files/", StringComparison.OrdinalIgnoreCase)..]); } }
            void Thu(Action doc) { try { doc(); } catch (Exception) { } }
            var coViec = Co(QUYEN_VIEC); var laViec = loai == "VIEC";
            if (laViec ? !coViec : !Co(QUYEN_DUAN) && !coViec && !Co("hosoduancontroller")) return response;
            if (coViec)
            {
                // Việc con nhiều cấp tính vào việc gốc
                var goc = new Dictionary<Guid, HashSet<Guid>>();
                if (laViec)
                {
                    foreach (var x in ids) goc[x] = new() { x };
                    for (var lop = ids; lop.Count > 0 && goc.Count < 5000;)
                    {
                        var l = lop; lop = new();
                        foreach (var x in R<DUAN_QUANLYCONGVIEC>(x => !x.IsDeleted && x.ParentId != null && l.Contains(x.ParentId.Value)).Select(x => new { x.Id, Cha = x.ParentId!.Value }).ToList())
                        {
                            if (!goc.TryGetValue(x.Id, out var h)) goc[x.Id] = h = new();
                            var truoc = h.Count; h.UnionWith(goc[x.Cha]); if (h.Count > truoc) lop.Add(x.Id);
                        }
                    }
                }
                var idViec = goc.Keys.ToList();
                var viec = laViec ? R<DUAN_QUANLYCONGVIEC>(x => idViec.Contains(x.Id)) : R<DUAN_QUANLYCONGVIEC>(x => !x.IsDeleted && ids.Contains(x.DuAnId));
                IEnumerable<Guid> Ve(Guid v, Guid da) => laViec ? goc.GetValueOrDefault(v) ?? Enumerable.Empty<Guid>() : new[] { da };
                Thu(() => { foreach (var x in (from t in R<DUAN_QUANLYCONGVIEC_TEPDINHKEM>(x => true) join v in viec on t.LienKetId equals v.Id select new { t.Url, v.Id, v.DuAnId }).ToList()) foreach (var k in Ve(x.Id, x.DuAnId)) Them(k, x.Url); });
                Thu(() => { foreach (var x in (from t in R<DUAN_QUANLYCONGVIEC_TEPDINHKEM>(x => true) join c in R<DUAN_QUANLYCONGVIEC_CHITIET>(x => x.IsDeleted != true) on t.LienKetId equals c.Id join v in viec on c.CongViecId equals v.Id select new { t.Url, v.Id, v.DuAnId }).ToList()) foreach (var k in Ve(x.Id, x.DuAnId)) Them(k, x.Url); });
                Thu(() => { foreach (var x in (from t in R<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>(x => true) join l in R<DUAN_QUANLYCONGVIEC_LOI>(x => !x.IsDeleted) on t.LienKetId equals l.Id join v in viec on l.CongViecId equals v.Id select new { t.Url, v.Id, v.DuAnId }).ToList()) foreach (var k in Ve(x.Id, x.DuAnId)) Them(k, x.Url); });
                Thu(() =>
                {
                    foreach (var x in (from l in R<DUAN_QUANLYCONGVIEC_LOI>(x => !x.IsDeleted && (x.TapTinDinhKemJson != null || x.AnhChupManHinhJson != null || x.MoTa != null && x.MoTa.Contains("Files/"))) join v in viec on l.CongViecId equals v.Id select new { l.MoTa, l.TapTinDinhKemJson, l.AnhChupManHinhJson, v.Id, v.DuAnId }).ToList())
                        foreach (var k in Ve(x.Id, x.DuAnId)) { foreach (var j in new[] { x.TapTinDinhKemJson, x.AnhChupManHinhJson }) foreach (var f in DocJsonTep(j)) Them(k, f.Url); Html(k, x.MoTa); }
                });
                Thu(() => { foreach (var x in viec.Where(x => x.GhiChu != null && x.GhiChu.Contains("Files/") || x.KetQuaCongViec != null && x.KetQuaCongViec.Contains("Files/") || x.HuongDanSuDungNhanh != null && x.HuongDanSuDungNhanh.Contains("Files/")).Select(x => new { x.Id, x.DuAnId, x.GhiChu, x.KetQuaCongViec, x.HuongDanSuDungNhanh }).ToList()) foreach (var k in Ve(x.Id, x.DuAnId)) foreach (var h in new[] { x.GhiChu, x.KetQuaCongViec, x.HuongDanSuDungNhanh }) Html(k, h); });
                Thu(() => { foreach (var x in (from p in R<DUAN_QUANLYCONGVIEC_PHANHOI>(x => !x.IsDeleted && x.NoiDungHtml.Contains("Files/")) join v in viec on p.LienKetId equals v.Id select new { p.NoiDungHtml, v.Id, v.DuAnId }).ToList()) foreach (var k in Ve(x.Id, x.DuAnId)) Html(k, x.NoiDungHtml); });
                if (laViec) Thu(() => { foreach (var x in (from t in R<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>(x => true) join v in viec on t.LienKetId equals v.YeuCauId select new { t.Url, v.Id, v.DuAnId }).ToList()) foreach (var k in Ve(x.Id, x.DuAnId)) Them(k, x.Url); });
            }
            if (!laViec)
            {
                if (coViec || Co("noidungyeucaucontroller")) Thu(() => { foreach (var x in (from t in R<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>(x => true) join y in R<DUAN_NOIDUNGYEUCAU>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on t.LienKetId equals y.Id select new { t.Url, y.DuAnId }).ToList()) Them(x.DuAnId, x.Url); });
                if (Co("hosoduancontroller", "theodoiduancontroller")) Thu(() => { foreach (var x in (from t in R<DUAN_HOSODUAN_TEPDINHKEM>(x => true) join h in R<DUAN_HOSODUAN>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on t.LienKetId equals h.Id select new { t.Url, h.DuAnId }).ToList()) Them(x.DuAnId, x.Url); });
                if (Co("quanlyvanbandencontroller", "quanlyvanbandicontroller", "quanlyvanbancontroller")) Thu(() => { foreach (var x in (from t in R<DUAN_QUANLYVANBAN_TEPDINHKEM>(x => true) join v in R<DUAN_QUANLYVANBAN>(x => !x.isDeleted && x.DuAnId != null && ids.Contains(x.DuAnId.Value)) on t.LienKetQLVBId equals v.Id select new { t.Url, DuAnId = v.DuAnId!.Value }).ToList()) Them(x.DuAnId, x.Url); });
                if (Co("cayduancontroller", "chiphiduancontroller"))
                {
                    Thu(() => { foreach (var x in (from t in R<DUAN_CAYDUAN_CHIPHI_DINHKEM>(x => true) join c in R<DUAN_CAYDUAN_CHIPHI>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on t.LienKetId equals c.Id select new { t.Url, c.DuAnId }).ToList()) Them(x.DuAnId, x.Url); });
                    Thu(() => { foreach (var x in (from t in R<DUAN_CHIPHI_TUCHI_DINHKEM>(x => true) join c in R<DUAN_CHIPHI_TUCHI>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on t.LienKetId equals c.Id select new { t.Url, c.DuAnId }).ToList()) Them(x.DuAnId, x.Url); });
                }
                if (Co("ghinhanchiphithucteduancontroller")) Thu(() => { foreach (var x in (from t in R<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>(x => true) join c in R<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>(x => x.KeHoachId != null) on t.LienKetId equals c.Id join k in R<DUAN_KEHOACH_CHIPHI>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on c.KeHoachId equals (Guid?)k.Id select new { t.Url, k.DuAnId }).ToList()) Them(x.DuAnId, x.Url); });
                if (Co("quanlychicontroller")) Thu(() => { foreach (var x in (from t in R<TAICHINH_QUANLYCHI_DINHKEM>(x => true) join p in R<TAICHINH_QUANLYCHI>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on t.QuanLyChiId equals p.Id select new { t.URL, p.DuAnId }).ToList()) Them(x.DuAnId, x.URL); });
                if (Co("quanlythucontroller")) Thu(() => { foreach (var x in (from t in R<TAICHINH_QUANLYTHU_DINHKEM>(x => true) join p in R<TAICHINH_QUANLYTHU>(x => !x.IsDeleted && ids.Contains(x.DuAnId)) on t.QuanLyThuId equals p.Id select new { t.URL, p.DuAnId }).ToList()) Them(x.DuAnId, x.URL); });
                if (Co("quanlytamungcontroller")) Thu(() => { foreach (var x in (from t in R<QUANLYTAMUNG_DINHKEM>(x => true) join p in R<DM_QUANLYTAMUNG>(x => !x.isDeleted && ids.Contains(x.DuAnId)) on t.QuanLyTamUngId equals p.Id select new { t.URL, p.DuAnId }).ToList()) Them(x.DuAnId, x.URL); });
                if (Co("quanlythanhtoantamungcontroller")) Thu(() => { foreach (var x in (from t in R<QUANLYTHANHTOANTAMUNG_DINHKEM>(x => true) join p in R<DM_QUANLYTHANHTOANTAMUNG>(x => !x.isDeleted && x.DuAnId != null && ids.Contains(x.DuAnId.Value)) on t.QuanLyThanhToanTamUngId equals p.Id select new { t.URL, DuAnId = p.DuAnId!.Value }).ToList()) Them(x.DuAnId, x.URL); });
                if (Co("quanlydenghithanhtoancontroller"))
                {
                    Thu(() => { foreach (var x in (from t in R<QUANLYDENGHITHANHTOAN_DINHKEM>(x => true) join p in R<DM_QUANLYDENGHITHANHTOAN>(x => !x.isDeleted && x.DuAnId != null && ids.Contains(x.DuAnId.Value)) on t.QuanLyDeNghiThanhToanId equals p.Id select new { t.URL, DuAnId = p.DuAnId!.Value }).ToList()) Them(x.DuAnId, x.URL); });
                    Thu(() => { foreach (var x in (from t in R<DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>(x => true) join c in R<DM_QUANLYDENGHITHANHTOAN_CHITIET>(x => !x.IsDeleted && x.QuanLyDeNghiThanhToanId != null) on t.LienKetId equals c.Id join p in R<DM_QUANLYDENGHITHANHTOAN>(x => !x.isDeleted && x.DuAnId != null && ids.Contains(x.DuAnId.Value)) on c.QuanLyDeNghiThanhToanId equals (Guid?)p.Id select new { t.Url, DuAnId = p.DuAnId!.Value }).ToList()) Them(x.DuAnId, x.Url); });
                }
            }
            foreach (var x in gom.Where(x => x.Value.Count > 0)) response.Data[x.Key.ToString()] = x.Value.Count;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    /// <summary>Gom mọi tệp gắn với một công việc (kể cả việc con, lỗi, trao đổi) hoặc một dự án (thêm hồ sơ, văn bản, thu chi, tạm ứng); chỉ lấy nguồn người xem có quyền</summary>
    public BaseResponse<MODELTepTatCa> TepTatCa(Guid? duAnId, Guid? congViecId, Func<string, bool>? xem = null, bool toanBo = false)
    {
        var response = new BaseResponse<MODELTepTatCa>();
        try
        {
            bool Co(params string[] c) => xem == null || c.Any(xem);
            IQueryable<T> R<T>(System.Linq.Expressions.Expression<Func<T, bool>> f) where T : class => _unitOfWork.GetRepository<T>().GetAll(f);
            var kq = new MODELTepTatCa { DuAnId = duAnId, CongViecId = congViecId }; var ds = new List<MODELTepMuc>(); var coViec = Co(QUYEN_VIEC);
            // Cùng một tệp trên đĩa chỉ hiện một lần
            var daCo = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            void Them(string nguon, Guid id, string? ten, string? moRong, double? doLon, string? url, string? thuoc, Guid? viecId, DateTime? ngay, string? nguoi, Guid? doiTuong = null, Guid? duAn = null, string? goc = null)
            {
                if (string.IsNullOrWhiteSpace(url)) return;
                var u = url.Trim().Replace('\\', '/').TrimStart('~').TrimStart('/'); var f = u.Split('?', '#')[0]; if (!daCo.Add(Uri.UnescapeDataString(f))) return;
                var mr = (string.IsNullOrWhiteSpace(moRong) ? Path.GetExtension(f) : moRong.Trim()).ToLowerInvariant(); if (mr.Length > 0 && mr[0] != '.') mr = "." + mr;
                var t = string.IsNullOrWhiteSpace(ten) ? Path.GetFileNameWithoutExtension(Uri.UnescapeDataString(f)) : ten.Trim(); if (mr.Length > 0 && t.EndsWith(mr, StringComparison.OrdinalIgnoreCase)) t = t[..^mr.Length];
                ds.Add(new MODELTepMuc { Id = id, Ten = t, MoRong = mr, DoLon = doLon ?? 0, Url = u, Nguon = nguon, Thuoc = thuoc, ViecId = viecId, Ngay = ngay, Nguoi = nguoi, DoiTuongId = doiTuong ?? viecId, DuAnId = duAn, Goc = goc });
            }
            void Html(string nguon, string? html, string? thuoc, Guid? viecId, DateTime? ngay, string? nguoi)
            {
                if (string.IsNullOrEmpty(html) || html.IndexOf("Files/", StringComparison.OrdinalIgnoreCase) < 0) return;
                foreach (System.Text.RegularExpressions.Match m in TEP_HTML.Matches(html)) { var u = System.Net.WebUtility.HtmlDecode(m.Groups["u"].Value); var i = u.IndexOf("Files/", StringComparison.OrdinalIgnoreCase); Them(nguon, Guid.NewGuid(), null, null, null, u[i..], thuoc, viecId, ngay, nguoi); }
            }

            // Một nguồn lỗi không làm mất các nguồn còn lại
            void Thu(string ten, Action doc) { try { doc(); } catch (Exception) { if (!kq.ChuaDoc.Contains(ten)) kq.ChuaDoc.Add(ten); } }

            if (congViecId is Guid cv)
            {
                if (!coViec) throw new Exception("Bạn không có quyền xem công việc.");
                var goc = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == cv && !x.IsDeleted) ?? throw new Exception("Không tìm thấy công việc.");
                kq.Ten = goc.TenCongViec; duAnId = null; kq.DuAnId = goc.DuAnId;
            }
            else if (duAnId is Guid da)
            {
                if (!Co(QUYEN_DUAN) && !coViec && !Co("hosoduancontroller")) throw new Exception("Bạn không có quyền xem dự án.");
                kq.Ten = (_unitOfWork.GetRepository<DUAN_QUANLYDUAN>().Find(x => x.Id == da && !x.IsDeleted) ?? throw new Exception("Không tìm thấy dự án.")).TenDuAn;
            }
            // 05/12/2026 — Hồ sơ chung › «Tất cả tệp»: toàn hệ thống, dùng chung quyền «Hồ sơ dự án» (mỗi nguồn vẫn theo quyền xem màn gốc bên dưới)
            else if (toanBo) { if (!Co("hosoduancontroller") && !Co(QUYEN_DUAN) && !coViec) throw new Exception("Bạn không có quyền xem hồ sơ."); kq.Ten = "Toàn hệ thống"; }
            else throw new Exception("Chưa chọn công việc hoặc dự án.");

            if (coViec)
            {
                // Việc con nhiều cấp của công việc đang xem
                var ids = new List<Guid>(); if (congViecId is Guid g0) { ids.Add(g0); for (var lop = new List<Guid> { g0 }; lop.Count > 0 && ids.Count < 2000;) { var l = lop; lop = R<DUAN_QUANLYCONGVIEC>(x => !x.IsDeleted && x.ParentId != null && l.Contains(x.ParentId.Value)).Select(x => x.Id).ToList().Where(x => !ids.Contains(x)).ToList(); ids.AddRange(lop); } }
                var viec = toanBo ? R<DUAN_QUANLYCONGVIEC>(x => !x.IsDeleted) : duAnId is Guid d0 ? R<DUAN_QUANLYCONGVIEC>(x => !x.IsDeleted && x.DuAnId == d0) : R<DUAN_QUANLYCONGVIEC>(x => ids.Contains(x.Id));
                Thu("Công việc", () => { foreach (var x in (from t in R<DUAN_QUANLYCONGVIEC_TEPDINHKEM>(x => true) join v in viec on t.LienKetId equals v.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, v.TenCongViec, ViecId = v.Id, v.NgayTao, v.NguoiTao }).ToList()) Them("VIEC", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.TenCongViec, x.ViecId, x.NgayTao, x.NguoiTao); });
                Thu("Công việc", () => { foreach (var x in (from t in R<DUAN_QUANLYCONGVIEC_TEPDINHKEM>(x => true) join c in R<DUAN_QUANLYCONGVIEC_CHITIET>(x => x.IsDeleted != true) on t.LienKetId equals c.Id join v in viec on c.CongViecId equals v.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.TenCongViecCon, ViecId = v.Id, c.NgayTao, c.NguoiTao }).ToList()) Them("VIEC", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.TenCongViecCon, x.ViecId, x.NgayTao, x.NguoiTao); });
                Thu("Kiểm thử, lỗi", () => { foreach (var x in (from t in R<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>(x => true) join l in R<DUAN_QUANLYCONGVIEC_LOI>(x => !x.IsDeleted) on t.LienKetId equals l.Id join v in viec on l.CongViecId equals v.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, l.TenGoi, ViecId = v.Id, l.NgayTao, l.NguoiTao }).ToList()) Them("LOI", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.TenGoi, x.ViecId, x.NgayTao, x.NguoiTao); });
                Thu("Kiểm thử, lỗi", () =>
                {
                    var loi = (from l in R<DUAN_QUANLYCONGVIEC_LOI>(x => !x.IsDeleted) join v in viec on l.CongViecId equals v.Id select new { l.Id, l.TenGoi, l.MoTa, l.TapTinDinhKemJson, l.AnhChupManHinhJson, l.NgayTao, l.NguoiTao, ViecId = v.Id, v.TenCongViec }).ToList();
                    foreach (var x in loi)
                    {
                        foreach (var j in new[] { x.TapTinDinhKemJson, x.AnhChupManHinhJson }) foreach (var f in DocJsonTep(j)) Them("LOI", f.Id, f.TenFile, f.TenMoRong, f.DoLon, f.Url, x.TenGoi, x.ViecId, x.NgayTao, x.NguoiTao);
                        Html("LOI", x.MoTa, x.TenGoi, x.ViecId, x.NgayTao, x.NguoiTao);
                    }
                });
                Thu("Nội dung công việc", () => { foreach (var x in viec.Where(x => x.GhiChu != null && x.GhiChu.Contains("Files/") || x.KetQuaCongViec != null && x.KetQuaCongViec.Contains("Files/") || x.HuongDanSuDungNhanh != null && x.HuongDanSuDungNhanh.Contains("Files/")).Select(x => new { x.Id, x.TenCongViec, x.GhiChu, x.KetQuaCongViec, x.HuongDanSuDungNhanh, x.NgayTao, x.NguoiTao }).ToList()) foreach (var h in new[] { x.GhiChu, x.KetQuaCongViec, x.HuongDanSuDungNhanh }) Html("NOIDUNG", h, x.TenCongViec, x.Id, x.NgayTao, x.NguoiTao); });
                Thu("Trao đổi", () => { foreach (var x in (from p in R<DUAN_QUANLYCONGVIEC_PHANHOI>(x => !x.IsDeleted && x.NoiDungHtml.Contains("Files/")) join v in viec on p.LienKetId equals v.Id select new { p.NoiDungHtml, p.NgayGui, ViecId = v.Id, v.TenCongViec }).ToList()) Html("TRAODOI", x.NoiDungHtml, x.TenCongViec, x.ViecId, x.NgayGui, null); });
                if (congViecId != null) Thu("Yêu cầu", () => { foreach (var x in (from t in R<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>(x => true) join v in viec on t.LienKetId equals v.YeuCauId select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, v.TenCongViec, ViecId = v.Id, v.NgayTao }).ToList()) Them("YEUCAU", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.TenCongViec, x.ViecId, x.NgayTao, null); });
            }

            if (duAnId is Guid || toanBo)
            {
                var id = duAnId ?? Guid.Empty; var tat = toanBo;   // toàn hệ thống: bỏ điều kiện dự án
                if (coViec || Co("noidungyeucaucontroller")) Thu("Yêu cầu", () => { foreach (var x in (from t in R<DUAN_NOIDUNGYEUCAU_TEPDINHKEM>(x => true) join y in R<DUAN_NOIDUNGYEUCAU>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on t.LienKetId equals y.Id select new { t.Id, Cha = (Guid?)y.Id, DA = (Guid?)y.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, y.PhanHe, y.NgayTao, y.NguoiTao }).ToList()) Them("YEUCAU", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.PhanHe, null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); });
                if (Co("hosoduancontroller", "theodoiduancontroller"))
                {
                    var loai = MauTheoLoai();
                    Thu("Hồ sơ dự án", () => { foreach (var x in (from t in R<DUAN_HOSODUAN_TEPDINHKEM>(x => true) join h in R<DUAN_HOSODUAN>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on t.LienKetId equals h.Id select new { t.Id, Cha = (Guid?)h.Id, DA = (Guid?)h.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, t.BieuMauId, h.LoaiHoSoId, h.NgayTao, h.NguoiTao }).ToList()) { var (tenHs, gt) = loai.TryGetValue(x.LoaiHoSoId, out var m) ? m : ("Hồ sơ", new List<NGHIEPVU_HOSOMAU_BIEUMAU>()); var g = gt.FirstOrDefault(y => y.Id == x.BieuMauId); Them("HOSO", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, g == null ? tenHs : tenHs + ", " + REPONSITORY.NGHIEPVU.HOSOMAU.HOSOMAUService.TenGiayTo(g.TenBieuMau), null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); } });
                }
                if (Co("quanlyvanbandencontroller", "quanlyvanbandicontroller", "quanlyvanbancontroller")) Thu("Văn bản", () => { foreach (var x in (from t in R<DUAN_QUANLYVANBAN_TEPDINHKEM>(x => true) join v in R<DUAN_QUANLYVANBAN>(x => !x.isDeleted && (tat || x.DuAnId == id)) on t.LienKetQLVBId equals v.Id select new { t.Id, Cha = (Guid?)v.Id, DA = (Guid?)v.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, v.SoVanBan, v.NoiDung, v.NgayTao, v.NguoiTao }).ToList()) Them("VANBAN", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, string.Join(", ", new[] { x.SoVanBan, x.NoiDung }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); });
                if (Co("cayduancontroller", "chiphiduancontroller"))
                {
                    Thu("Chi phí dự án", () => { foreach (var x in (from t in R<DUAN_CAYDUAN_CHIPHI_DINHKEM>(x => true) join c in R<DUAN_CAYDUAN_CHIPHI>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on t.LienKetId equals c.Id select new { t.Id, Cha = (Guid?)c.Id, DA = (Guid?)c.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.GhiChu, c.NgayTao, c.NguoiTao }).ToList()) Them("CHIPHI", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.GhiChu, null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); });
                    Thu("Chi phí dự án", () => { foreach (var x in (from t in R<DUAN_CHIPHI_TUCHI_DINHKEM>(x => true) join c in R<DUAN_CHIPHI_TUCHI>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on t.LienKetId equals c.Id select new { t.Id, Cha = (Guid?)c.Id, DA = (Guid?)c.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.NoiDungChi, c.NgayChi, c.NguoiTao }).ToList()) Them("CHIPHI", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.NoiDungChi, null, x.NgayChi, x.NguoiTao, x.Cha, x.DA); });
                }
                if (Co("ghinhanchiphithucteduancontroller")) Thu("Chi phí dự án", () => { foreach (var x in (from t in R<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI_DINHKEM>(x => true) join c in R<DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI>(x => x.KeHoachId != null) on t.LienKetId equals c.Id join k in R<DUAN_KEHOACH_CHIPHI>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on c.KeHoachId equals (Guid?)k.Id select new { t.Id, Cha = (Guid?)c.Id, DA = (Guid?)k.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.NoiDungChi, c.NgayChi }).ToList()) Them("CHIPHI", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.NoiDungChi, null, x.NgayChi, null, x.Cha, x.DA); });
                if (Co("quanlychicontroller")) Thu("Phiếu chi", () => { foreach (var x in (from t in R<TAICHINH_QUANLYCHI_DINHKEM>(x => true) join p in R<TAICHINH_QUANLYCHI>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on t.QuanLyChiId equals p.Id select new { t.Id, Cha = (Guid?)p.Id, DA = (Guid?)p.DuAnId, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, p.SoPhieu, p.NoiDungChi, p.NgayChungTu, p.NguoiTao }).ToList()) Them("PHIEUCHI", x.Id, x.TenTapTin, x.MoRong, x.KichThuoc, x.URL, string.Join(": ", new[] { x.SoPhieu, x.NoiDungChi }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayChungTu, x.NguoiTao, x.Cha, x.DA); });
                if (Co("quanlythucontroller")) Thu("Phiếu thu", () => { foreach (var x in (from t in R<TAICHINH_QUANLYTHU_DINHKEM>(x => true) join p in R<TAICHINH_QUANLYTHU>(x => !x.IsDeleted && (tat || x.DuAnId == id)) on t.QuanLyThuId equals p.Id select new { t.Id, Cha = (Guid?)p.Id, DA = (Guid?)p.DuAnId, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, p.SoPhieu, p.NoiDungThu, p.NgayChungTu, p.NguoiTao }).ToList()) Them("PHIEUTHU", x.Id, x.TenTapTin, x.MoRong, x.KichThuoc, x.URL, string.Join(": ", new[] { x.SoPhieu, x.NoiDungThu }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayChungTu, x.NguoiTao, x.Cha, x.DA); });
                if (Co("quanlytamungcontroller")) Thu("Tạm ứng", () => { foreach (var x in (from t in R<QUANLYTAMUNG_DINHKEM>(x => true) join p in R<DM_QUANLYTAMUNG>(x => !x.isDeleted && (tat || x.DuAnId == id)) on t.QuanLyTamUngId equals p.Id select new { t.Id, Cha = (Guid?)p.Id, DA = (Guid?)p.DuAnId, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, p.LyDo, p.NgayTao, p.NguoiYeuCau }).ToList()) Them("TAMUNG", x.Id, x.TenTapTin, x.MoRong, x.KichThuoc, x.URL, x.LyDo, null, x.NgayTao, x.NguoiYeuCau, x.Cha, x.DA); });
                if (Co("quanlythanhtoantamungcontroller")) Thu("Tạm ứng", () => { foreach (var x in (from t in R<QUANLYTHANHTOANTAMUNG_DINHKEM>(x => true) join p in R<DM_QUANLYTHANHTOANTAMUNG>(x => !x.isDeleted && (tat || x.DuAnId == id)) on t.QuanLyThanhToanTamUngId equals p.Id select new { t.Id, Cha = (Guid?)p.Id, DA = (Guid?)p.DuAnId, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, p.LyDo, p.NgayTao, p.NguoiDeNghi }).ToList()) Them("TTTAMUNG", x.Id, x.TenTapTin, x.MoRong, x.KichThuoc, x.URL, x.LyDo, null, x.NgayTao, x.NguoiDeNghi, x.Cha, x.DA); });
                if (Co("quanlydenghithanhtoancontroller"))
                {
                    Thu("Đề nghị thanh toán", () => { foreach (var x in (from t in R<QUANLYDENGHITHANHTOAN_DINHKEM>(x => true) join p in R<DM_QUANLYDENGHITHANHTOAN>(x => !x.isDeleted && (tat || x.DuAnId == id)) on t.QuanLyDeNghiThanhToanId equals p.Id select new { t.Id, Cha = (Guid?)p.Id, DA = (Guid?)p.DuAnId, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, p.LyDo, p.NgayTao, p.NguoiDeNghi }).ToList()) Them("DENGHI", x.Id, x.TenTapTin, x.MoRong, x.KichThuoc, x.URL, x.LyDo, null, x.NgayTao, x.NguoiDeNghi, x.Cha, x.DA); });
                    Thu("Đề nghị thanh toán", () => { foreach (var x in (from t in R<DM_QUANLYDENGHITHANHTOAN_CHITIET_DINHKEM>(x => true) join c in R<DM_QUANLYDENGHITHANHTOAN_CHITIET>(x => !x.IsDeleted && x.QuanLyDeNghiThanhToanId != null) on t.LienKetId equals c.Id join p in R<DM_QUANLYDENGHITHANHTOAN>(x => !x.isDeleted && (tat || x.DuAnId == id)) on c.QuanLyDeNghiThanhToanId equals (Guid?)p.Id select new { t.Id, Cha = (Guid?)p.Id, DA = (Guid?)p.DuAnId, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.NoiDung, c.NgayTao, c.NguoiTao }).ToList()) Them("DENGHI", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.NoiDung, null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); });
                }
            }

            // 05/12/2026 — Hồ sơ chung: các nguồn tệp còn lại của hệ thống (mỗi nguồn theo quyền xem màn gốc; nguồn có dự án lọc theo dự án đang xem)
            if (duAnId != null || toanBo)
            {
                var id2 = duAnId ?? Guid.Empty; var tat2 = toanBo;
                if (Co("dexuatmuahangcontroller", "quanlychicontroller")) Thu("Đề xuất mua hàng", () => { foreach (var x in (from t in R<DM_DEXUATMUAHANG_DINHKEM>(x => true) join p in R<DM_DEXUATMUAHANG>(x => !x.IsDeleted && (tat2 || x.DuAnId == id2)) on t.DeXuatId equals p.Id select new { t.Id, t.TenTapTin, t.MoRong, t.DoLon, t.URL, p.SoDeXuat, p.TieuDe, Cha = (Guid?)p.Id, DA = p.DuAnId, p.NgayTao, p.NguoiTao }).ToList()) Them("DEXUAT", x.Id, x.TenTapTin, x.MoRong, x.DoLon, x.URL, string.Join(": ", new[] { x.SoDeXuat, x.TieuDe }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); });
                if (Co("quanlythanhtoantamungcontroller")) Thu("Tạm ứng", () => { foreach (var x in (from t in R<DM_QUANLYTHANHTOANTAMUNG_CHITIET_DINHKEM>(x => true) join c in R<DM_QUANLYTHANHTOANTAMUNG_CHITIET>(x => !x.IsDeleted && x.QuanLyThanhToanTamUngId != null) on t.LienKetId equals c.Id join p in R<DM_QUANLYTHANHTOANTAMUNG>(x => !x.isDeleted && (tat2 || x.DuAnId == id2)) on c.QuanLyThanhToanTamUngId equals (Guid?)p.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.NoiDung, Cha = (Guid?)p.Id, DA = p.DuAnId, c.NgayTao, c.NguoiTao }).ToList()) Them("TTTAMUNG", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.NoiDung, null, x.NgayTao, x.NguoiTao, x.Cha, x.DA); });
                if (Co("thongtinnhansucontroller")) Thu("Hồ sơ CCCD", () => { foreach (var x in R<HR_HOSO_CCCD>(x => !x.IsDeleted && (tat2 || x.DuAnId == id2)).Select(x => new { x.Id, x.TenFile, x.DuongDan, x.HoTen, x.Mat, x.DuAnId, x.NgayTao, x.NguoiTao }).ToList()) Them("CCCD", x.Id, x.TenFile, null, null, x.DuongDan, string.Join(", ", new[] { x.HoTen, x.Mat == "sau" ? "mặt sau" : x.Mat == "truoc" ? "mặt trước" : x.Mat }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayTao, x.NguoiTao, null, x.DuAnId, "FE"); });
            }
            if (toanBo)
            {
                if (Co("quanlychamcongcontroller", "chamcongtaihientruongcontroller")) Thu("Chấm công", () => { foreach (var x in (from t in R<CHAMCONG_DINHKEM>(x => true) join c in R<CHAMCONG>(x => !x.IsDeleted) on t.ChamCongId equals c.Id join n in R<ENTITIES.DBContent.TAIKHOAN>(x => true) on c.NhanVienId equals n.Id into nn from n in nn.DefaultIfEmpty() select new { t.Id, t.TenTapTin, t.MoRong, t.KichThuoc, t.URL, Cha = (Guid?)c.Id, c.NgayThang, Ten = n == null ? null : n.HoLot + " " + n.Ten, c.NguoiTao }).ToList()) Them("CHAMCONG", x.Id, x.TenTapTin, x.MoRong, x.KichThuoc, x.URL, string.Join(", ", new[] { x.Ten?.Trim(), x.NgayThang.ToString("dd/MM/yyyy") }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayThang, x.NguoiTao, x.Cha); });
                if (Co("baocaocongtaccontroller", "dangkylichcongtaccontroller")) Thu("Báo cáo công tác", () => { foreach (var x in (from t in R<DM_BAOCAOCONGTAC_TEPDINHKEM>(x => true) join b in R<DM_BAOCAOCONGTAC>(x => !x.IsDeleted) on t.LienKetId equals b.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, b.NoiDung, Cha = (Guid?)b.LienKetId, b.ThoiGian, b.NguoiTao }).ToList()) Them("BAOCAO", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.NoiDung, null, x.ThoiGian, x.NguoiTao, x.Cha); });
                if (Co("quanlychungtucontroller")) Thu("Chứng từ", () => { foreach (var x in (from t in R<DM_QUANLYCHUNGTU_TEPDINHKEM>(x => true) join c in R<DM_QUANLYCHUNGTU>(x => !x.isDeleted) on t.LienKetChungTuId equals c.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, c.SoChungTu, c.LyDo, Cha = (Guid?)c.Id, c.NgayChungTu, c.NguoiTao }).ToList()) Them("CHUNGTU", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, string.Join(": ", new[] { x.SoChungTu, x.LyDo }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayChungTu, x.NguoiTao, x.Cha); });
                if (Co("thongtintaisancontroller", "taisandangquanlycontroller", "taisancanxulycontroller"))
                {
                    Thu("Tài sản", () => { foreach (var x in (from t in R<THONGTINTAISAN_TEPDINHKEM>(x => true) join s in R<THONGTINTAISAN>(x => !x.IsDeleted) on t.LienKetId equals s.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, s.MaTaiSan, s.TenTaiSan, Cha = (Guid?)s.Id, s.NgayTao, s.NguoiTao }).ToList()) Them("TAISAN", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, string.Join(": ", new[] { x.MaTaiSan, x.TenTaiSan }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayTao, x.NguoiTao, x.Cha); });
                    Thu("Tài sản", () => { foreach (var x in (from t in R<THONGTINTAISAN_CHUYENGIAO_TEPDINHKEM>(x => true) join g in R<THONGTINTAISAN_CHUYENGIAO>(x => !x.IsDeleted) on t.LienKetId equals g.Id join s in R<THONGTINTAISAN>(x => true) on g.TaiSanId equals s.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, s.TenTaiSan, Cha = (Guid?)s.Id, g.NgayTao, g.NguoiTao }).ToList()) Them("TAISAN", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, "Chuyển giao: " + x.TenTaiSan, null, x.NgayTao, x.NguoiTao, x.Cha); });
                    Thu("Tài sản", () => { foreach (var x in (from t in R<TAISAN_TAISANCANXULY_TEPDINHKEM>(x => true) join g in R<TAISAN_TAISANCANXULY>(x => !x.IsDeleted) on t.LienKetId equals g.Id join s in R<THONGTINTAISAN>(x => true) on g.TaiSanId equals s.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, s.TenTaiSan, Cha = (Guid?)s.Id, g.NgayTao, g.NguoiTao }).ToList()) Them("TAISAN", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, "Cần xử lý: " + x.TenTaiSan, null, x.NgayTao, x.NguoiTao, x.Cha); });
                }
                if (Co("hosomaucontroller", "hosoduancontroller")) Thu("Biểu mẫu", () => { foreach (var x in (from t in R<NGHIEPVU_HOSOMAU_BIEUMAU>(x => true) join h in R<NGHIEPVU_HOSOMAU>(x => !x.IsDeleted) on t.LienKetId equals h.Id join l in R<DM_LOAIHOSO>(x => true) on h.LoaiHoSoId equals (Guid?)l.Id into ll from l in ll.DefaultIfEmpty() select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, t.TenBieuMau, Loai = l == null ? null : l.TenGoi, Cha = (Guid?)h.Id, h.NgayTao, h.NguoiTao }).ToList()) Them("BIEUMAU", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, string.Join(", ", new[] { x.Loai, x.TenBieuMau }.Where(y => !string.IsNullOrWhiteSpace(y))), null, x.NgayTao, x.NguoiTao, x.Cha); });
                if (Co("thongbaocontroller")) Thu("Thông báo", () => { foreach (var x in (from t in R<HETHONG_THONGBAO_TEPDINHKEM>(x => true) join b in R<HETHONG_THONGBAO>(x => !x.IsDeleted) on t.LienKetId equals b.Id select new { t.Id, t.TenFile, t.TenMoRong, t.DoLon, t.Url, b.TieuDe, Cha = (Guid?)b.Id, b.NgayTao, b.NguoiTao }).ToList()) Them("THONGBAO", x.Id, x.TenFile, x.TenMoRong, x.DoLon, x.Url, x.TieuDe, null, x.NgayTao, x.NguoiTao, x.Cha); });
            }

            // Dự án của tệp công việc (theo việc) + tên dự án: để lọc / mở theo dự án ở Hồ sơ chung
            Thu("Dự án", () =>
            {
                var vIds = ds.Where(x => x.DuAnId == null && x.ViecId != null).Select(x => x.ViecId!.Value).Distinct().ToList();
                var vDa = new Dictionary<Guid, Guid?>();
                for (int i = 0; i < vIds.Count; i += 1500) { var lo = vIds.Skip(i).Take(1500).ToList(); foreach (var v in R<DUAN_QUANLYCONGVIEC>(x => lo.Contains(x.Id)).Select(x => new { x.Id, x.DuAnId }).ToList()) vDa[v.Id] = v.DuAnId; }
                foreach (var x in ds) if (x.DuAnId == null && x.ViecId is Guid vv && vDa.TryGetValue(vv, out var dd)) x.DuAnId = dd;
                if (congViecId == null && duAnId is Guid da0) foreach (var x in ds) x.DuAnId ??= da0;
                var dIds = ds.Where(x => x.DuAnId != null).Select(x => x.DuAnId!.Value).Distinct().ToList();
                var tenDa = R<DUAN_QUANLYDUAN>(x => dIds.Contains(x.Id)).Select(x => new { x.Id, x.MaDuAn, x.TenDuAn }).ToList().ToDictionary(x => x.Id, x => string.IsNullOrWhiteSpace(x.MaDuAn) ? x.TenDuAn : x.MaDuAn + " — " + x.TenDuAn);
                foreach (var x in ds) if (x.DuAnId is Guid g && tenDa.TryGetValue(g, out var tn)) x.TenDuAn = tn;
            });

            // Tên người, tệp còn trên máy chủ, dung lượng thật
            var ten = ds.Select(x => x.Nguoi).Where(x => !string.IsNullOrEmpty(x)).Distinct().ToList(); var nguoi = R<ENTITIES.DBContent.TAIKHOAN>(x => ten.Contains(x.UserName)).Select(x => new { x.UserName, x.HoLot, x.Ten }).ToList().GroupBy(x => x.UserName, StringComparer.OrdinalIgnoreCase).ToDictionary(g => g.Key, g => (g.First().HoLot + " " + g.First().Ten).Trim(), StringComparer.OrdinalIgnoreCase);
            var goc0 = _webHostEnvironment?.WebRootPath;
            foreach (var x in ds)
            {
                x.ChuSoHuu ??= x.Nguoi;   // giữ tài khoản sở hữu trước khi đổi sang tên hiển thị (lọc quyền hồ sơ dùng chung)
                if (x.Nguoi != null && nguoi.TryGetValue(x.Nguoi, out var n)) x.Nguoi = n;
                if (string.IsNullOrEmpty(goc0) || x.Goc == "FE") continue;   // tệp FE (ảnh CCCD) không kiểm được từ BE
                try { var f = new FileInfo(Path.Combine(goc0, Uri.UnescapeDataString(x.Url.Split('?', '#')[0]).Replace('/', Path.DirectorySeparatorChar))); if (f.FullName.StartsWith(Path.GetFullPath(goc0), StringComparison.OrdinalIgnoreCase)) { x.Con = f.Exists; if (f.Exists) { x.DoLon = f.Length; x.Ngay ??= f.LastWriteTime; } } } catch (Exception) { x.Con = false; }
            }
            kq.Tep = ds.OrderByDescending(x => x.Ngay ?? DateTime.MinValue).ThenBy(x => x.Ten).ToList();
            response.Data = kq;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private sealed class TepJson { public Guid Id { get; set; } public string? TenFile { get; set; } public string? TenMoRong { get; set; } public double? DoLon { get; set; } public string? Url { get; set; } }
    private static List<TepJson> DocJsonTep(string? j)
    {
        if (string.IsNullOrWhiteSpace(j)) return new();
        try { return Newtonsoft.Json.JsonConvert.DeserializeObject<List<TepJson>>(j) ?? new(); }
        catch (Newtonsoft.Json.JsonException) { try { return (Newtonsoft.Json.JsonConvert.DeserializeObject<List<string>>(j) ?? new()).Select(x => new TepJson { Id = Guid.NewGuid(), Url = x }).ToList(); } catch (Newtonsoft.Json.JsonException) { return new(); } }
    }
    #endregion
}
