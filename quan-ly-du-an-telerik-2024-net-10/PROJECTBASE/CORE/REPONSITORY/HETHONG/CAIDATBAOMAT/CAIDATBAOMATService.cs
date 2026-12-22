using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.HETHONG;
using MODELS.HETHONG.CAIDATBAOMAT.Dtos;
using MODELS.HETHONG.CAIDATBAOMAT.Requests;
using Newtonsoft.Json;
using System.Net;

namespace REPONSITORY.HETHONG.CAIDATBAOMAT;

[RegisterClassAsTransient]
public class CAIDATBAOMATService : ICAIDATBAOMATService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IMapper _mapper;
    private readonly ICacheService _cache;
    private INotificationHub _notificationHub;

    public CAIDATBAOMATService(IUnitOfWork unitOfWork, 
        IMapper mapper, ICacheService cache,
        INotificationHub notificationHub)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _cache = cache;
        _notificationHub = notificationHub;
    }

    public BaseResponse<MODELCaiDatBaoMat> GetCaiDatBaoMat()
    {
        var response = new BaseResponse<MODELCaiDatBaoMat>();
        try
        {
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>().GetAll().FirstOrDefault();
            if (data != null)
            {
                var result = _mapper.Map<MODELCaiDatBaoMat>(data);
                response.Data = result;
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
        }
        catch(Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<MODELCaiDatBaoMat> Update(PostCaiDatBaoMatRequest caiDatBaoMat)
    {
        var response = new BaseResponse<MODELCaiDatBaoMat>();
        try
        {
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>().GetAll().FirstOrDefault();
            if (data != null)
            {
                _mapper.Map(caiDatBaoMat, data);
                _unitOfWork.GetRepository<SYS_SERCURITYCONFIG>().Update(data);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELCaiDatBaoMat>(data);
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
        }
        catch(Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        // UPDATE SESSION TIME
        _notificationHub.SendMessage(new MODELNotification
        {
            Action = "RELOAD",
        });

        return response;
    }

    public BaseResponse<bool> BackupDatabase()
    {
        var response = new BaseResponse<bool>();
        try
        {
            SqlParameter oResult = new SqlParameter()
            {
                ParameterName = "@oResult",
                SqlDbType = System.Data.SqlDbType.Int,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                oResult
            };

            _unitOfWork.GetRepository<MODELTaiKhoan>().ExcuteStoredProcedure("sp_SYSTEM_BACKUPDATABASE", parameters);
            if (Convert.ToInt32(oResult.Value) == 0) throw new Exception("Lỗi hệ thống");
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<bool> ClearLog()
    {
        var response = new BaseResponse<bool>();
        try
        {
            SqlParameter oResult = new SqlParameter()
            {
                ParameterName = "@oResult",
                SqlDbType = System.Data.SqlDbType.Int,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                oResult
            };

            _unitOfWork.GetRepository<MODELTaiKhoan>().ExcuteStoredProcedure("sp_SYSTEM_CLEARLOG", parameters);
            if (Convert.ToInt32(oResult.Value) == 0) throw new Exception("Lỗi hệ thống");
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    #region BLOCK IP
    //GET LIST
    public BaseResponse<List<string>> GetListBlockIP(GetAllRequest request)
    {
        BaseResponse<List<string>> response = new BaseResponse<List<string>>();

        try
        {
            var result = _unitOfWork.GetRepository<SYS_BLOCKIP>().GetAll()
                .Select(x => x.Ip).ToList();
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
    public BaseResponse<string> PostBlockIP(List<string> request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var result = "";
            //XÓA IP CŨ
            var deleteAll = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_BLOCKIP>().GetAll();
            _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_BLOCKIP>().DeleteRange(deleteAll);

            foreach (var ip in request.Distinct()) 
            {
                //CHECK VALIDATE
                try
                {
                    var allHost = Dns.GetHostAddresses(ip);
                    if (allHost.Length == 0) throw new Exception();
                } catch { throw new Exception("Địa chỉ " + ip + " không đúng định dạng"); }
                
                _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_BLOCKIP>().Add(new SYS_BLOCKIP { Ip = ip });
                result = result + ip + ";";
            }
           
            _unitOfWork.Commit();

            _cache.Set("BLOCKIP", JsonConvert.SerializeObject(request.Distinct()), 60);
            response.Data = result;
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            return response;
        }
    }
    #endregion
}
