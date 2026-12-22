using Ganss.Xss;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using MODELS.BASE;
using System.Net;
using System.Net.Mail;
using System.Reflection;
using System.Text.RegularExpressions;

namespace MODELS.COMMON
{
    public static class CommonFunc
    {
        public static string GetModelState(ModelStateDictionary dic)
        {
            string error = "";
            Regex tagRegex = new Regex(@"<[^>]+>");
            var arrError = dic.Select(f => f.Value.Errors).Where(p => p.Count > 0).ToList();

            foreach (var item in arrError)
            {
                //CHECK XSS
                var sanitiser = new HtmlSanitizer();
                var sanitised = sanitiser.Sanitize(item[0].ErrorMessage);
                if (item[0].ErrorMessage != sanitised)
                    return "Lỗi sai kiểu dữ liệu đầu vào";

                error += item[0].ErrorMessage + "<br />";
            }

            return error;
        }

        public static string GetModelStateAPI(ModelStateDictionary modelState)
        {
            var errorList = (from item in modelState.Values
                             from error in item.Errors
                             select error.ErrorMessage).ToList();

            return errorList[0];
        }

        public static string GenerateRandomNo()
        {
            int min = 100000;
            int max = 999999;
            Random rdm = new Random();
            return rdm.Next(min, max).ToString();
        }

        public static string GenerateCode(long nextCode)
        {
            var code = DateTime.Now.ToString("yy");
            if (nextCode == 0)
                code += "0000000001";
            else
            {
                if (nextCode < 10) code += "000000000" + nextCode;
                else if (nextCode < 100) code += "00000000" + nextCode;
                else if (nextCode < 1000) code += "0000000" + nextCode;
                else if (nextCode < 10000) code += "000000" + nextCode;
                else if (nextCode < 100000) code += "00000" + nextCode;
                else if (nextCode < 1000000) code += "0000" + nextCode;
                else if (nextCode < 10000000) code += "0000" + nextCode;
                else if (nextCode < 100000000) code += "000" + nextCode;
                else if (nextCode < 1000000000) code += "00" + nextCode;
                else if (nextCode < 10000000000) code += "0" + nextCode;
                else code += nextCode;
            }
            return code;
        }

        public static string ConvertExceptionToMessage(Exception ex, string message)
        {
            return message + " " + ex.Message;
        }

        public static string TrimEx(this string str)
        {
            if (str == null)
            {
                return "";
            }

            return str.Trim();
        }

        public static string RandomString(int length)
        {
            Random rand = new Random();
            const string pool = "abcdefghijklmnopqrstuvwxyz0123456789";
            var chars = Enumerable.Range(0, length)
                .Select(x => pool[rand.Next(0, pool.Length)]);
            return new string(chars.ToArray());
        }

        public static string RemoveSign4VietnameseString(string str)
        {
            for (int i = 1; i < VietnameseSigns.Length; i++)
            {
                for (int j = 0; j < VietnameseSigns[i].Length; j++)
                    str = str.Replace(VietnameseSigns[i][j], VietnameseSigns[0][i - 1]);
            }
            return str;
        }

        private static readonly string[] VietnameseSigns = new string[]
        {

            "aAeEoOuUiIdDyY",

            "áàạảãâấầậẩẫăắằặẳẵ",

            "ÁÀẠẢÃÂẤẦẬẨẪĂẮẰẶẲẴ",

            "éèẹẻẽêếềệểễ",

            "ÉÈẸẺẼÊẾỀỆỂỄ",

            "óòọỏõôốồộổỗơớờợởỡ",

            "ÓÒỌỎÕÔỐỒỘỔỖƠỚỜỢỞỠ",

            "úùụủũưứừựửữ",

            "ÚÙỤỦŨƯỨỪỰỬỮ",

            "íìịỉĩ",

            "ÍÌỊỈĨ",

            "đ",

            "Đ",

            "ýỳỵỷỹ",

            "ÝỲỴỶỸ"
        };

        /// <summary>
        /// Chuyển đổi dữ liệu base64 thành mảng byte[]
        /// Hỗ trợ cả chuỗi base64 thuần và data URI (data:mime;base64,...)
        /// </summary>
        /// <param name="data">Dữ liệu base64 (object hoặc string)</param>
        /// <returns>Mảng byte[] từ chuỗi base64</returns>
        public static byte[] ConvertBase64ToFile(object data)
        {
            if (data == null)
                throw new ArgumentNullException(nameof(data), "Dữ liệu base64 không được null");

            var base64 = data.ToString();
            if (string.IsNullOrWhiteSpace(base64))
                throw new ArgumentException("Dữ liệu base64 không được rỗng", nameof(data));

            // Loại bỏ data URI prefix nếu có (vd: data:application/pdf;base64,...)
            if (base64.Contains(","))
            {
                base64 = base64.Substring(base64.IndexOf(',') + 1);
            }

            // Loại bỏ khoảng trắng, xuống dòng
            base64 = base64.Trim().Replace("\n", "").Replace("\r", "").Replace(" ", "");

            return Convert.FromBase64String(base64);
        }

        #region CHECK VALIDATE
        public static bool IsValidEmail(string email)
        {
            if (email == null) return false;

            var trimmedEmail = email.Trim();

            if (trimmedEmail.EndsWith("."))
            {
                return false;
            }
            try
            {
                var addr = new System.Net.Mail.MailAddress(email);
                return addr.Address == trimmedEmail;
            }
            catch
            {
                return false;
            }
        }


        public static bool IsValidPhone(string phoneNo)
        {
            var phoneNumber = phoneNo.Trim()
                .Replace(" ", "")
                .Replace("-", "")
                .Replace("(", "")
                .Replace(")", "");
            return Regex.Match(phoneNumber, @"^\d{5,15}$").Success;
        }
        #endregion

        #region EMAIL
        public static void SendMail(MODELEmailConfig _config, string subject, string fromMail, string sender, string toMail, string content)
        {
            try
            {
                MailMessage message = new MailMessage();
                message.IsBodyHtml = true;

                message.From = new MailAddress(fromMail, sender, System.Text.Encoding.UTF8);
                message.To.Add(toMail);
                message.Subject = subject;
                message.SubjectEncoding = System.Text.Encoding.UTF8;
                message.Body = content;
                message.BodyEncoding = System.Text.Encoding.UTF8;

                // SMTP
                string SMTP_UserName = _config.Email;
                string SMTP_Password = _config.Password;

                SmtpClient smtp = new SmtpClient(_config.Host, _config.Port);
                smtp.UseDefaultCredentials = false;
                smtp.EnableSsl = true;  // SSL 
                smtp.DeliveryMethod = SmtpDeliveryMethod.Network;
                smtp.Credentials = new NetworkCredential(SMTP_UserName, SMTP_Password);

                smtp.Send(message);
            }
            catch
            {
                throw new Exception("Gửi email không thành công. Vui lòng liên hệ quản trị hệ thống");
            }
        }

        // Thư kèm lịch (iCalendar): Gmail tự thêm vào Google Lịch của người nhận
        public static void SendMailLich(MODELEmailConfig _config, string subject, string sender, string toMail, string html, string lich, string cachThuc)
        {
            using var message = new MailMessage { From = new MailAddress(_config.Email, sender, System.Text.Encoding.UTF8), Subject = subject.Replace("\r", " ").Replace("\n", " "), SubjectEncoding = System.Text.Encoding.UTF8, IsBodyHtml = true, Body = html, BodyEncoding = System.Text.Encoding.UTF8 };
            message.To.Add(toMail);
            if (!string.IsNullOrEmpty(lich))
            {
                var ct = new System.Net.Mime.ContentType("text/calendar") { CharSet = "utf-8" }; ct.Parameters.Add("method", cachThuc); ct.Parameters.Add("name", "smartbee.ics");
                message.AlternateViews.Add(AlternateView.CreateAlternateViewFromString(html, System.Text.Encoding.UTF8, "text/html"));
                message.AlternateViews.Add(AlternateView.CreateAlternateViewFromString(lich.Replace("[[TU]]", _config.Email), ct));
            }
            using var smtp = new SmtpClient(_config.Host, _config.Port) { UseDefaultCredentials = false, EnableSsl = true, DeliveryMethod = SmtpDeliveryMethod.Network, Timeout = 20000, Credentials = new NetworkCredential(_config.Email, _config.Password) };
            smtp.Send(message);
        }

        public static bool SendMailNoConfig(string subject, string sender, string toMail, string content, bool isFormatHTML = false)
        {
            try
            {
                string fromMail = (System.Environment.GetEnvironmentVariable("SMARTBEE_SMTP_FROM") ?? string.Empty);
                MailMessage message = new MailMessage();
                message.IsBodyHtml = true;

                message.From = new MailAddress(fromMail, sender, System.Text.Encoding.UTF8);
                message.To.Add(toMail);
                message.Subject = subject;
                message.SubjectEncoding = System.Text.Encoding.UTF8;
                message.IsBodyHtml = isFormatHTML;
                message.Body = content;
                message.BodyEncoding = System.Text.Encoding.UTF8;

                // SMTP
                string SMTP_UserName = fromMail;
                string SMTP_Password = (System.Environment.GetEnvironmentVariable("SMARTBEE_SMTP_PASSWORD") ?? string.Empty);

                SmtpClient smtp = new SmtpClient("smtp.gmail.com", 587);
                smtp.UseDefaultCredentials = false;
                smtp.EnableSsl = true;  // SSL 
                smtp.DeliveryMethod = SmtpDeliveryMethod.Network;
                smtp.Credentials = new NetworkCredential(SMTP_UserName, SMTP_Password);

                smtp.Send(message);
                return true;
            }
            catch (Exception)
            {
                return false;
            }

        }
        public static string SetMailBody(string otpNumber)
        {
            string mailBody = string.Empty;

            mailBody += "<html xmlns='http://www.w3.org/1999/xhtml' xmlns:v='urn:schemas-microsoft-com:vml' xmlns:o='urn:schemas-microsoft-com:office:office'> ";
            mailBody += "    <head>";
            mailBody += "        <meta charset='UTF-8'> ";
            mailBody += "        <meta http-equiv='X-UA-Compatible' content='IE=edge'>";
            mailBody += "        <meta name='viewport' content='width=device-width, initial-scale=1'>";
            mailBody += "        <title>*|MC:SUBJECT|*</title>";
            mailBody += "        <link href='https://localhost:5186' rel='stylesheet' />";
            mailBody += "</head>";


            return mailBody;
        }
        #endregion

        #region UPLOAD FILE
        public static List<MODELTepDinhKem> UploadData(object lienKetId, string rootPath, string folderName, string tempFolder, bool IsDeleteTempFolder = true)
        {
            List<MODELTepDinhKem> result = new List<MODELTepDinhKem>();
            if (string.IsNullOrWhiteSpace(tempFolder)) return result;   // 12/12/2026: không có thư mục tạm = không đính kèm (trước đây rỗng → trỏ vào thư mục tạm chung của mọi người)
            string sourceDirPath = DuongTepAnToan.ThuMucTam(rootPath, tempFolder);   // 12/12/2026: tempFolder từ người gửi — chỉ GUID, không ra ngoài Files/Temp/UploadFile (hàm này chép rồi XOÁ thư mục nguồn)
            string destinationDirPath = Path.Combine(rootPath, "Files\\" + folderName + "\\" + lienKetId.ToString());
            string relativeDirPath = "Files/" + folderName + "/" + lienKetId.ToString();

            result = SyncUploadFile(sourceDirPath, destinationDirPath, relativeDirPath, IsDeleteTempFolder);

            return result;
        }

        public static List<MODELTepDinhKem> SyncUploadFile(string sourceDirPath, string destinationDirPath, string relativeDirPath = "", bool IsDeleteTempFolder = true)
        {
            try
            {
                List<MODELTepDinhKem> lstAttachment = new List<MODELTepDinhKem>();

                //copy file
                if (Directory.Exists(sourceDirPath))
                {
                    string[] arrFiles = Directory.GetFiles(sourceDirPath);
                    if (arrFiles.Count() > 0) //có đính kèm
                    {
                        //Kiểm tra nếu thư mục chưa tồn tại thì tạo mới.
                        if (!Directory.Exists(destinationDirPath))
                        {
                            Directory.CreateDirectory(destinationDirPath);
                        }
                        //Copy file qua thư mục mới
                        foreach (string f in arrFiles)
                        {
                            FileInfo info = new FileInfo(f);
                            //Kiểm tra nếu file tồn tại thì thêm số đánh dấu: file(1).pdf
                            string tempFileName = Path.GetFileNameWithoutExtension(f);
                            //Bỏ ký tự đặc biệt
                            tempFileName = RemoveSign(tempFileName);

                            bool isLoop = true;
                            int counter = 0;
                            while (isLoop)
                            {
                                string tempFileNameWithExtension = tempFileName + info.Extension;
                                string tempFilePath = Path.Combine(destinationDirPath, tempFileNameWithExtension);
                                //Nếu tên file đã tồn tại thì tạo tên file mới.
                                if (File.Exists(tempFilePath) || File.Exists(tempFilePath + KhoTepDoc.DUOI_DAU))   // 16/12/2026: tên đã có tệp đã tối ưu (kho tệp thông minh) cũng coi là trùng
                                {
                                    counter += 1;
                                    tempFileName = Path.GetFileNameWithoutExtension(f) + "(" + counter.ToString() + ")"; //new name
                                }
                                else
                                    isLoop = false;

                            }
                            //Xác định destFileName   
                            if (counter <= 0)
                            {
                                tempFileName = Path.GetFileNameWithoutExtension(f);
                                //Bỏ ký tự đặc biệt
                                tempFileName = RemoveSign(tempFileName);
                            }

                            string destDirPath = Path.Combine(destinationDirPath, tempFileName + info.Extension);

                            //Copy file
                            if (File.Exists(f))
                            {
                                File.Copy(f, destDirPath, true);
                                //Lấy thông tin file.
                                MODELTepDinhKem tepDinhKem = new MODELTepDinhKem();
                                tepDinhKem.TenFile = tempFileName;
                                tepDinhKem.DoLon = info.Length;
                                tepDinhKem.TenMoRong = info.Extension;
                                tepDinhKem.Url = relativeDirPath + "/" + tepDinhKem.TenFile + tepDinhKem.TenMoRong;

                                lstAttachment.Add(tepDinhKem);
                            }
                        }
                    }
                    //Xóa thư mục tạm.
                    if (IsDeleteTempFolder)
                    {
                        Directory.Delete(sourceDirPath, true);
                    }
                }

                return lstAttachment;
            }
            catch (Exception ex)
            {
                throw ex;
            }
        }

        private static string RemoveSign(string input)
        {
            string[] strS = { "'", "~", "@", "#", "%", "^", "&", "`", "../", "\\", ":", "*", "?", "<", ">", "|", ",", "-", "+" };
            int iSeek = 0;
            for (int i = 0; i <= strS.Length - 1; i++)
            {
                iSeek = input.IndexOf(strS[i]);
                if (iSeek != -1)
                {
                    input = input.Replace(input.Substring(input.IndexOf(strS[i]), 1), "_");
                }
            }

            return input;
        }
        #endregion

        #region SO SÁNH GIÁ TRỊ 2 OBJECT
        public static bool CompareObject<T>(object A, object B)
        {
            if (A != null && B != null)
            {
                var type = typeof(T);
                var allProperties = type.GetProperties(BindingFlags.Public | BindingFlags.Instance);
                var allSimpleProperties = allProperties.Where(pi => pi.PropertyType.IsSimpleType());
                var unequalProperties =
                       from pi in allSimpleProperties
                       let AValue = type.GetProperty(pi.Name).GetValue(A, null)
                       let BValue = type.GetProperty(pi.Name).GetValue(B, null)
                       where AValue != BValue && (AValue == null || !AValue.Equals(BValue))
                       select pi.Name;
                return unequalProperties.Count() > 0 ? false : true;
            }
            else
            {
                return false;
            }
        }

        private static bool IsSimpleType(this Type type)
        {
            if (type.IsGenericType && type.GetGenericTypeDefinition() == typeof(Nullable<>))
            {
                // nullable type, check if the nested type is simple.
                return type.GetGenericArguments()[0].IsSimpleType();
            }
            return type.IsPrimitive
              || type.IsEnum
              || type.Equals(typeof(string))
              || type.Equals(typeof(decimal));
        }
        #endregion
    }

    /// <summary>
    /// 06/12/2026 — THÙNG RÁC TỆP cho các màn đính kèm cũ (xoá hẳn dòng): thay cho File.Delete, chuyển tệp vật lý vào
    /// «Files/_ThungRac/…» (giữ nguyên đường dẫn con) để phục hồi được. Dòng dữ liệu được BE ghi vào HT_TEP_DAXOA (TepDaXoaInterceptor).
    /// Phục hồi: TraLai(webRoot, url) chuyển tệp về chỗ cũ. Lỗi ổ đĩa → bỏ qua (giống cũ: không chặn lưu chứng từ).
    /// </summary>
    public static class TepThungRac
    {
        private static readonly Regex _files = new(@"([\\/])Files([\\/])", RegexOptions.IgnoreCase);
        public static string DuongThungRac(string duongDayDu)
        {
            var m = _files.Match(duongDayDu ?? "");
            if (m.Success) return duongDayDu!.Substring(0, m.Index) + m.Groups[1].Value + "Files" + m.Groups[2].Value + "_ThungRac" + m.Groups[2].Value + duongDayDu.Substring(m.Index + m.Length);
            return Path.Combine(Path.GetDirectoryName(duongDayDu ?? "") ?? "", "_ThungRac", Path.GetFileName(duongDayDu ?? ""));
        }
        /// <summary>Thay cho System.IO.File.Delete(fileDelete): chuyển tệp vào thùng rác (ghi đè bản cũ trong thùng rác nếu trùng).</summary>
        public static void Giu(string duongDayDu)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(duongDayDu)) return;
                if (!File.Exists(duongDayDu))
                {   // 16/12/2026: tệp đã tối ưu (kho tệp thông minh) — chuyển tệp đánh dấu vào thùng rác (khối giữ nguyên)
                    if (duongDayDu.Replace('\\', '/').IndexOf("/_ThungRac/", StringComparison.OrdinalIgnoreCase) >= 0) { KhoTepDoc.XoaDau(duongDayDu); return; }
                    KhoTepDoc.ChuyenDau(duongDayDu, DuongThungRac(duongDayDu));
                    return;
                }
                if (duongDayDu.Replace('\\', '/').IndexOf("/_ThungRac/", StringComparison.OrdinalIgnoreCase) >= 0) { File.Delete(duongDayDu); return; }
                var dich = DuongThungRac(duongDayDu);
                Directory.CreateDirectory(Path.GetDirectoryName(dich)!);
                File.Move(duongDayDu, dich, true);
            }
            catch { try { if (File.Exists(duongDayDu)) File.Delete(duongDayDu); } catch { } }
        }
        /// <summary>06/12/2026 — thay tệp (cập nhật dòng, không xoá): ghi bản cũ để BE TepDaXoaInterceptor đưa vào nhật ký HT_TEP_DAXOA cùng lần lưu.
        /// banCu: đủ cột của dòng cũ, «Id» là Id MỚI (phục hồi = thêm một dòng phiên bản cũ, không đè dòng hiện tại); traId = Id dòng hiện tại (tra dự án).</summary>
        public const string KhoaThayThe = "SB_TEP_THAYTHE";
        public static void GhiThayThe(Microsoft.AspNetCore.Http.HttpContext? http, string bang, Guid traId, Dictionary<string, object?> banCu)
        {
            try
            {
                if (http == null) return;
                if (http.Items[KhoaThayThe] is not List<Dictionary<string, object?>> ds) { ds = new(); http.Items[KhoaThayThe] = ds; }
                ds.Add(new Dictionary<string, object?> { ["Bang"] = bang, ["TraId"] = traId, ["DuLieu"] = banCu });
            }
            catch { }
        }
        /// <summary>Đường tương đối (Url lưu trong dòng đính kèm, vd «Files/QUANLYTAMUNG/…») của bản trong thùng rác.</summary>
        public static string UrlThungRac(string? url)
        {
            var u = (url ?? "").Replace('\\', '/').TrimStart('~').TrimStart('/');
            return u.StartsWith("Files/", StringComparison.OrdinalIgnoreCase) ? "Files/_ThungRac/" + u.Substring(6) : (Path.GetDirectoryName(u) ?? "").Replace('\\', '/') + "/_ThungRac/" + Path.GetFileName(u);
        }
        /// <summary>Phục hồi: chuyển tệp từ thùng rác về chỗ cũ (đã có tệp ở chỗ cũ thì giữ). Trả true nếu tệp có ở chỗ cũ sau khi chạy.</summary>
        public static bool TraLai(string webRoot, string? url)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(url)) return false;
                var goc = Path.Combine(webRoot, url.Replace('\\', '/').TrimStart('~').TrimStart('/'));
                if (File.Exists(goc) || File.Exists(goc + KhoTepDoc.DUOI_DAU)) return true;
                var rac = DuongThungRac(goc);
                if (!File.Exists(rac)) return KhoTepDoc.ChuyenDau(rac, goc);   // 16/12/2026: bản trong thùng rác đã tối ưu → trả tệp đánh dấu về chỗ cũ
                Directory.CreateDirectory(Path.GetDirectoryName(goc)!);
                File.Move(rac, goc);
                return true;
            }
            catch { return false; }
        }
    }
}
