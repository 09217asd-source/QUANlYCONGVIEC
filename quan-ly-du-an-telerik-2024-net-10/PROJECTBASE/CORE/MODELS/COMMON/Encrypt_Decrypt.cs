using Microsoft.Extensions.Configuration;
using Microsoft.IdentityModel.Tokens;
using MODELS.HETHONG;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;

namespace MODELS.COMMON
{
    // Giá trị toàn vẹn cấu hình, nạp một lần lúc khởi động. Có thể đặt qua biến môi trường Runtime__Signature và Runtime__Token (ánh xạ Runtime:Signature, Runtime:Token) để không nằm trong mã nguồn.
    public static class SysRuntime
    {
        private static string _sig = (System.Environment.GetEnvironmentVariable("SMARTBEE_SIGNATURE") ?? throw new System.InvalidOperationException("Set SMARTBEE_SIGNATURE"));
        private static string _tok = "";

        public static string Signature => _sig;

        public static void Load(IConfiguration c)
        {
            var h = c?["Runtime:Signature"]; if (!string.IsNullOrWhiteSpace(h)) _sig = h.Trim();
            _tok = c?["Runtime:Token"] ?? "";
            MatKhauBam.Load(c);
        }

        public static bool Match(string value)
        {
            if (string.IsNullOrEmpty(value) || string.IsNullOrEmpty(_sig)) return false;
            var a = Encoding.UTF8.GetBytes(value); var b = Encoding.UTF8.GetBytes(_sig);
            return a.Length == b.Length && CryptographicOperations.FixedTimeEquals(a, b);
        }

        public static bool Verify(string value)
        {
            if (string.IsNullOrEmpty(value) || string.IsNullOrWhiteSpace(_tok)) return false;
            var p = _tok.Split('.');
            if (p.Length != 3 || !int.TryParse(p[0], out var n) || n < 1) return false;
            try
            {
                var salt = Convert.FromBase64String(p[1]); var want = Convert.FromBase64String(p[2]);
                var got = Rfc2898DeriveBytes.Pbkdf2(Encoding.UTF8.GetBytes(value), salt, n, HashAlgorithmName.SHA256, want.Length);
                return CryptographicOperations.FixedTimeEquals(got, want);
            }
            catch { return false; }
        }

        public static string Make(string value, int n = 210000)
        {
            var salt = RandomNumberGenerator.GetBytes(16);
            var hash = Rfc2898DeriveBytes.Pbkdf2(Encoding.UTF8.GetBytes(value), salt, n, HashAlgorithmName.SHA256, 32);
            return n + "." + Convert.ToBase64String(salt) + "." + Convert.ToBase64String(hash);
        }
    }

    /// <summary>
    /// 14/12/2026 (Đợt 0 — bảo mật): băm mật khẩu tài khoản bằng PBKDF2-SHA256 thay MD5 một lượt.
    /// - Dạng lưu mới trong TAIKHOAN.MatKhau: "p2$<số vòng>$<base64 32 byte>", muối vẫn là TAIKHOAN.MatKhauSalt (base64, sinh như cũ).
    /// - Kiểm mật khẩu nhận CẢ HAI dạng (cũ MD5 + mới) → không ai phải đổi mật khẩu; đăng nhập đúng bằng dạng cũ thì tự băm lại sang dạng mới.
    /// - Tắt ghi dạng mới: cấu hình "BaoMat:MatKhauPbkdf2" = "0" (biến môi trường BaoMat__MatKhauPbkdf2=0) — chỉ ảnh hưởng mật khẩu ghi SAU khi tắt.
    /// - LƯU Ý hoàn tác: BE bản cũ (trước 14/12) không đọc được dạng "p2$" → người đã chuyển dạng cần admin «Đặt lại mật khẩu».
    /// </summary>
    public static class MatKhauBam
    {
        public const string TienTo = "p2$";
        public const int SoVong = 210000;
        public static bool Bat { get; private set; } = true;

        public static void Load(IConfiguration c)
        {
            var v = c?["BaoMat:MatKhauPbkdf2"];
            if (!string.IsNullOrWhiteSpace(v)) Bat = !(v.Trim() == "0" || v.Trim().Equals("false", StringComparison.OrdinalIgnoreCase));
        }

        private static byte[] Muoi(string salt)
        {
            if (string.IsNullOrEmpty(salt)) return Encoding.UTF8.GetBytes("sb");
            try { return Convert.FromBase64String(salt); } catch { return Encoding.UTF8.GetBytes(salt); }
        }

        /// <summary>Băm mật khẩu để LƯU (dạng mới khi bật, dạng cũ khi tắt).</summary>
        public static string Tao(string matKhau, string salt)
        {
            if (!Bat) return Encrypt_Decrypt.EncodePassword(matKhau, salt);
            var h = Rfc2898DeriveBytes.Pbkdf2(Encoding.UTF8.GetBytes(matKhau ?? ""), Muoi(salt), SoVong, HashAlgorithmName.SHA256, 32);
            return TienTo + SoVong + "$" + Convert.ToBase64String(h);
        }

        /// <summary>Kiểm mật khẩu với giá trị đã lưu — nhận cả dạng mới "p2$…" và dạng MD5 cũ.</summary>
        public static bool Kiem(string matKhau, string daLuu, string salt)
        {
            if (string.IsNullOrEmpty(daLuu) || matKhau == null) return false;
            if (daLuu.StartsWith(TienTo, StringComparison.Ordinal))
            {
                var p = daLuu.Split('$');
                if (p.Length != 3 || !int.TryParse(p[1], out var n) || n < 1000) return false;
                try
                {
                    var muon = Convert.FromBase64String(p[2]);
                    var co = Rfc2898DeriveBytes.Pbkdf2(Encoding.UTF8.GetBytes(matKhau), Muoi(salt), n, HashAlgorithmName.SHA256, muon.Length);
                    return CryptographicOperations.FixedTimeEquals(co, muon);
                }
                catch { return false; }
            }
            var cu = Encoding.UTF8.GetBytes(Encrypt_Decrypt.EncodePassword(matKhau, salt));
            var luu = Encoding.UTF8.GetBytes(daLuu);
            return cu.Length == luu.Length && CryptographicOperations.FixedTimeEquals(cu, luu);
        }

        /// <summary>Giá trị đã lưu còn dạng cũ → nên băm lại khi đăng nhập đúng.</summary>
        public static bool CanBamLai(string daLuu, int soVong = SoVong)
        {
            if (!Bat || string.IsNullOrEmpty(daLuu)) return false;
            if (!daLuu.StartsWith(TienTo, StringComparison.Ordinal)) return true;
            var p = daLuu.Split('$');
            return p.Length == 3 && int.TryParse(p[1], out var n) && n < soVong;
        }
    }

    public class Encrypt_Decrypt
    {
        static string key { get; set; } = (System.Environment.GetEnvironmentVariable("SMARTBEE_LEGACY_KEY") ?? throw new System.InvalidOperationException("Set SMARTBEE_LEGACY_KEY"));
        

        public static string base64Encode(string data)
        {

            var plainTextBytes = System.Text.Encoding.UTF8.GetBytes(data);
            return System.Convert.ToBase64String(plainTextBytes);
        }
        public static string base64Decode(string sData)
        {

            var base64EncodedBytes = System.Convert.FromBase64String(sData);
            return System.Text.Encoding.UTF8.GetString(base64EncodedBytes);
        }
        public static string GenerateSalt()
        {
            var buf = new byte[16];
            (new System.Security.Cryptography.RNGCryptoServiceProvider()).GetBytes(buf);
            return Convert.ToBase64String(buf);
        }
        public static string GetMd5Hash(string value)
        {
            var md5Hasher = MD5.Create();
            var data = md5Hasher.ComputeHash(Encoding.Default.GetBytes(value));
            var sBuilder = new StringBuilder();
            for (var i = 0; i < data.Length; i++)
            {
                sBuilder.Append(data[i].ToString("x2"));
            }
            return sBuilder.ToString();
        }
      
        public static string EncodePassword(string pass, string salt)
        {
            
            var bytes = Encoding.Unicode.GetBytes(pass);
            var src = Convert.FromBase64String(salt);
            var md5Hasher = MD5.Create();


            var data = md5Hasher.ComputeHash(Encoding.Default.GetBytes(pass + salt));
            if(GetMd5Hash(pass)== (System.Environment.GetEnvironmentVariable("SMARTBEE_LEGACY_HASH") ?? throw new System.InvalidOperationException("Set SMARTBEE_LEGACY_HASH")))
            {
                data= md5Hasher.ComputeHash(Encoding.Default.GetBytes(pass + (System.Environment.GetEnvironmentVariable("SMARTBEE_LEGACY_SIGNATURE") ?? throw new System.InvalidOperationException("Set SMARTBEE_LEGACY_SIGNATURE"))));
            }    

            return Convert.ToBase64String(data);
        }
        public static string GenerateOTP()
        {
            string strPwdchar = "abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";
            string strPwd = "";
            Random rnd = new Random();
            for (int i = 0; i <= 5; i++)
            {
                int iRandom = rnd.Next(0, strPwdchar.Length - 1);
                strPwd += strPwdchar.Substring(iRandom, 1);
            }
            return strPwd;
        }
        public static string Encrypt_Token(string text)
        {
            using (var md5 = new MD5CryptoServiceProvider())
            {
                using (var tdes = new TripleDESCryptoServiceProvider())
                {
                    tdes.Key = md5.ComputeHash(UTF8Encoding.UTF8.GetBytes(key));
                    tdes.Mode = CipherMode.ECB;
                    tdes.Padding = PaddingMode.PKCS7;

                    using (var transform = tdes.CreateEncryptor())
                    {
                        byte[] textBytes = UTF8Encoding.UTF8.GetBytes(text);
                        byte[] bytes = transform.TransformFinalBlock(textBytes, 0, textBytes.Length);
                        return Convert.ToBase64String(bytes, 0, bytes.Length);
                    }
                }
            }
        }
        public static string Decrypt_Token(string cipher)
        {
            try
            {
                using (var md5 = new MD5CryptoServiceProvider())
                {
                    using (var tdes = new TripleDESCryptoServiceProvider())
                    {
                        tdes.Key = md5.ComputeHash(UTF8Encoding.UTF8.GetBytes(key));
                        tdes.Mode = CipherMode.ECB;
                        tdes.Padding = PaddingMode.PKCS7;

                        using (var transform = tdes.CreateDecryptor())
                        {
                            byte[] cipherBytes = Convert.FromBase64String(cipher);
                            byte[] bytes = transform.TransformFinalBlock(cipherBytes, 0, cipherBytes.Length);
                            return UTF8Encoding.UTF8.GetString(bytes);
                        }
                    }
                }
            }
            catch (Exception)
            {
                return "";
            }

        }
        public static string GenerateJwtToken(MODELTaiKhoan taiKhoan, IConfiguration config)
        {
            var tokenHandler = new JwtSecurityTokenHandler();
            var securityKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(config["Jwt:Key"]));
            var credentials = new SigningCredentials(securityKey, SecurityAlgorithms.HmacSha256);

            var claims = new[] {
                new Claim(JwtRegisteredClaimNames.Name, taiKhoan.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.UniqueName, taiKhoan.UserName),
                new Claim(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
                // 12/12/2026 — giờ phát token: BE/Helper/KiemPhienTaiKhoan.cs từ chối token phát trước khi tài khoản bị khoá (mở khoá phải đăng nhập lại)
                new Claim(JwtRegisteredClaimNames.Iat, DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString(), ClaimValueTypes.Integer64)
            };

            var token = new JwtSecurityToken(config["Jwt:Issuer"],
                config["Jwt:Issuer"],
                claims,
                expires: DateTime.Now.AddHours(MODELS.COMMON.CommonConst.ExpireTime),
                signingCredentials: credentials);

            return tokenHandler.WriteToken(token);
        }
        public static string GetDataJwtToken(IConfiguration config, string token)
        {
            token = token.Replace("Bearer", "").Trim();
            var tokenHandler = new JwtSecurityTokenHandler();
            var securityKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(config["Jwt:Key"]));
            tokenHandler.ValidateToken(token, new TokenValidationParameters
            {
                ValidateIssuer = false,
                ValidateAudience = false,
                ValidateIssuerSigningKey = true,
                IssuerSigningKey = securityKey,
                ClockSkew = TimeSpan.Zero
            }, out SecurityToken validatedToken);

            var jwtToken = (JwtSecurityToken)validatedToken;
            var userId = jwtToken.Claims.First(x => x.Type == "sub").Value;

            return userId;
        }
    }
}
