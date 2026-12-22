using BE.Controllers.HETHONG;
using BE.Helper;
using log4net;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Controllers;
using Microsoft.AspNetCore.Mvc.Filters;
using MODELS.HETHONG.TAIKHOAN.Requests;
using REPONSITORY.HETHONG.TAIKHOAN;
using System.Data;
using System.Net;
using System.Net.Sockets;

namespace BE.Controllers
{
    [Authorize(AuthenticationSchemes = JwtBearerDefaults.AuthenticationScheme)]
    public class BaseController<T> : ControllerBase
    {
        protected ILog _logger;
        private bool _logOnOff = false;

        public BaseController()
        {
            //Get logger
            _logger = LogManager.GetLogger(typeof(T));
            //Get logger on/off app config
            #if DEBUG
            
            #else
               _logOnOff = true;
            #endif
        }

        #region Menthod
        [NonAction]
        public void LogInfo(string message, Exception ex)
        {
            try
            {
                if (_logOnOff)
                {
                    #region Property
                    log4net.ThreadContext.Properties["IpAddress"] = GetIPAddress();
                    #endregion
                    _logger.Info(message, ex);
                }
                
            }
            catch
            { }
        }

        [NonAction]
        public void LogError(string message, Exception ex)
        {
            try
            {
                if (_logOnOff)
                {
                    #region Property
                    log4net.ThreadContext.Properties["IpAddress"] = GetIPAddress();
                    #endregion
                    _logger.Error(message, ex);
                }
            }
            catch
            { }
        }

        [NonAction]
        public void LogWarn(string message)
        {
            try
            {
                if (_logOnOff)
                {
                    #region Property
                    log4net.ThreadContext.Properties["IpAddress"] = GetIPAddress();
                    #endregion
                    _logger.Warn(message);
                }
                
            }
            catch
            { }
        }

        /// <summary>
        /// Nội dung thông báo khi Insert
        /// </summary>
        /// <param name="id">ID đối tượng Insert</param>
        /// <returns></returns>
        [NonAction]
        public string GetInsertMessage(int id)
        {
            try
            {
                var user = HttpContext.User.Identity.Name;
                string result = string.Format("{0} / Thêm dòng dữ liệu ID: {1}", user, id.ToString());

                return result;
            }
            catch
            { }

            return "";
        }

        /// <summary>
        /// Nội dung thông báo khi Update
        /// </summary>
        /// <param name="id">ID đối tượng Update</param>
        /// <returns></returns>
        [NonAction]
        public string GetUpdateMessage(int id)
        {
            try
            {
                var user = HttpContext.User.Identity.Name;
                string result = string.Format("{0} / Cập nhật dòng dữ liệu ID: {1}", user, id.ToString());

                return result;
            }
            catch { }

            return "";
        }

        /// <summary>
        /// Nội dung thông báo khi Update
        /// </summary>
        /// <param name="id">ID đối tượng Update</param>
        /// <param name="message">Nội dung thông báo khác</param>
        /// <returns></returns>
        [NonAction]
        public string GetUpdateMessage(int id, string message)
        {
            try
            {
                var user = HttpContext.User.Identity.Name;
                string result = string.Format("{0} / {1}: {2}", user, message, id.ToString());

                return result;
            }
            catch { }

            return "";
        }

        /// <summary>
        /// Nội dung thông báo khi Delete
        /// </summary>
        /// <param name="id">ID đối tượng Delete</param>
        /// <returns></returns>
        [NonAction]
        public string GetDeleteMessage(int id)
        {
            try
            {
                var user = HttpContext.User.Identity.Name;
                string result = string.Format("{0} / Xóa dòng dữ liệu ID: {2}", user, id.ToString());

                return result;
            }
            catch { }

            return "";

        }

        /// <summary>
        /// Lấy địa chỉ IP của máy
        /// </summary>
        /// <returns></returns>
        [NonAction]
        public string GetIPAddress() => _ipMay.Value;

        // Tra tên máy qua DNS một lần; trước đây tra lại ở mỗi lệnh
        private static readonly Lazy<string> _ipMay = new(() => Dns.GetHostEntry(Dns.GetHostName()).AddressList.FirstOrDefault(x => x.AddressFamily == AddressFamily.InterNetwork)?.ToString() ?? "127.0.0.1");

        /// <summary>Nội dung ghi nhật ký: cột lưu 2000 ký tự nên chỉ dựng chừng đó; tắt nhật ký thì không dựng</summary>
        protected string TomTat(object? x)
        {
            if (!_logOnOff || x == null) return "";
            using var w = new VietGon();
            try { using var j = new Newtonsoft.Json.JsonTextWriter(w); Newtonsoft.Json.JsonSerializer.CreateDefault().Serialize(j, x); } catch (VietGon.DuException) { }
            return w.ToString();
        }

        private sealed class VietGon : StringWriter
        {
            public sealed class DuException : Exception { }
            private bool _du;
            private void Kiem() { if (_du || GetStringBuilder().Length < 2000) return; _du = true; throw new DuException(); }
            public override void Write(char v) { if (_du) return; base.Write(v); Kiem(); }
            public override void Write(string? v) { if (_du) return; base.Write(v); Kiem(); }
            public override void Write(char[] b, int i, int n) { if (_du) return; base.Write(b, i, n); Kiem(); }
        }

        /// <summary>
        /// Lấy đường dẫn các thư mục lưu trữ
        /// </summary>
        /// <returns></returns>
        [NonAction]
        public string GetPathWithRefType(int? RefType)
        {
            switch (RefType)
            {
                case 1:
                    {
                        return "Files/Temp/";
                    }
                default:
                    {
                        return "Files/Temp/";
                    }
            }
        }

        /// <summary>
        /// HÀM ĐỔI LIST MODEL THÀNH DATATABLE
        /// </summary>
        /// <typeparam name="model"></typeparam>
        /// <param name="tableName"></param>
        /// <param name="listItem"></param>
        /// <returns></returns>
        [NonAction]
        public DataTable ConvertListModelToDataTable<model>(string tableName, List<model> listItem)
        {
            DataTable dataTable = new DataTable(tableName);
            //Get all the properties
            System.Reflection.PropertyInfo[] table_Props = typeof(model).GetProperties(System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.Instance);
            foreach (System.Reflection.PropertyInfo prop in table_Props)
            {
                //Setting column names as Property names
                dataTable.Columns.Add(prop.Name);
            }
            if (listItem != null)
            {
                foreach (var item in listItem)
                {
                    var values = new object[table_Props.Length];
                    for (int i = 0; i < table_Props.Length; i++)
                    {
                        //inserting property values to datatable rows
                        values[i] = table_Props[i].GetValue(item, null);
                    }
                    dataTable.Rows.Add(values);
                }
            }
            return dataTable;
        }
        #endregion
    }


    /// <summary>Ghi nhật ký ở luồng nền: lệnh của người dùng không phải chờ ghi xong xuống cơ sở dữ liệu</summary>
    public class NhatKyNen : log4net.Appender.ForwardingAppender
    {
        private readonly System.Collections.Concurrent.BlockingCollection<log4net.Core.LoggingEvent> _hang = new(5000);
        private Thread? _luong;

        public override void ActivateOptions()
        {
            base.ActivateOptions();
            if (_luong != null) return;
            _luong = new Thread(() => { foreach (var e in _hang.GetConsumingEnumerable()) try { base.Append(e); } catch (Exception) { } }) { IsBackground = true, Name = "NhatKyNen" };
            _luong.Start();
        }

        protected override void Append(log4net.Core.LoggingEvent e)
        {
            e.Fix = log4net.Core.FixFlags.Partial;
            if (!_hang.IsAddingCompleted) _hang.TryAdd(e);
        }

        protected override void Append(log4net.Core.LoggingEvent[] ds) { foreach (var e in ds) Append(e); }

        // Dừng máy chủ thì ghi nốt phần còn lại rồi mới đóng
        protected override void OnClose()
        {
            _hang.CompleteAdding();
            _luong?.Join(3000);
            base.OnClose();
        }
    }
}
