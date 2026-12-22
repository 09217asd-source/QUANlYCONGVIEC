using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Requests;
using REPONSITORY.DUAN.QUANLYDUAN_THANHPHANTHAMGIA;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class QuanLyDuAn_ThanhPhanThamGiaController : BaseController<QuanLyDuAn_ThanhPhanThamGiaController>
    {
        private readonly IQUANLYDUAN_THANHPHANTHAMGIAService _service;

        public QuanLyDuAn_ThanhPhanThamGiaController(IQUANLYDUAN_THANHPHANTHAMGIAService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetList(POSTQuanLyDuAn_ThanhPhanThamGiaGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPaging(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Insert(POSTQuanLyDuan_ThanhPhanThamGiaRequest request)
        {
            try
            {
                DuocGhi(new[] { request?.DuAnId ?? Guid.Empty });   // 10/12/2026 quyền ghi (trước NONE)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Insert(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Update(POSTQuanLyDuan_ThanhPhanThamGiaRequest request)
        {
            try
            {
                DuocGhi(DuAnCuaDong(new[] { request?.Id ?? Guid.Empty }).Append(request?.DuAnId ?? Guid.Empty));   // 10/12/2026 quyền ghi (trước NONE)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Update(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteList(DeleteListRequest request)
        {
            try
            {
                DuocGhi(DuAnCuaDong(request?.Ids ?? new List<Guid>()));   // 10/12/2026 quyền ghi (trước NONE)
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-dai-dien-don-vi-for-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllDaiDienDonViForCombobox()
        {
            try
            {
                var result = _service.GetAllDaiDienDonViForCombobox();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / GetAllDaiDienDonViForCombobox", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllDaiDienDonViForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        // 10/12/2026 — insert / update / delete-list trước là quyền NONE: mọi tài khoản đăng nhập sửa được đại diện đơn vị tham gia mọi dự án.
        // Không có khoá quyền riêng → dùng chung quyền màn gọi tới (Quản lý dự án / Phân công dự án: Thêm hoặc Cập nhật), hoặc CHỦ TRÌ đúng dự án.
        private void DuocGhi(IEnumerable<Guid> duAnIds)
        {
            if (AttributePermission.CoQuyen(HttpContext, "quanlyduan", ActionType.THEMMOI, ActionType.CAPNHAT)
                || AttributePermission.CoQuyen(HttpContext, "phancongduan", ActionType.THEMMOI, ActionType.CAPNHAT)) return;
            var ds = duAnIds.Where(x => x != Guid.Empty).Distinct().ToList();
            if (ds.Count > 0 && ds.All(d => ChuTriQuyen.LaChuTri(HttpContext, d))) return;
            throw new Exception("Bạn chưa có quyền cập nhật thành phần tham gia dự án này.");
        }

        private List<Guid> DuAnCuaDong(IEnumerable<Guid> ids)
        {
            var ds = ids.Where(x => x != Guid.Empty).Distinct().ToList();
            if (ds.Count == 0) return new List<Guid>();
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new Microsoft.Data.SqlClient.SqlCommand("SELECT DISTINCT DuAnId FROM dbo.DUAN_QUANLYDUAN_THANHPHANTHAMGIA WHERE Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@ids)) AND DuAnId IS NOT NULL", cn);
            cmd.Parameters.AddWithValue("@ids", System.Text.Json.JsonSerializer.Serialize(ds));
            var kq = new List<Guid>(); using var rd = cmd.ExecuteReader(); while (rd.Read()) kq.Add(rd.GetGuid(0));
            return kq;
        }
    }
}
