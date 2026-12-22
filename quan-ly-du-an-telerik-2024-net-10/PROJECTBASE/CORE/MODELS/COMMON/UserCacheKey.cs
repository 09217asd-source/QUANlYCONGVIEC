namespace MODELS.COMMON
{
    /// <summary>
    /// Khoá cache theo người dùng có dạng "&lt;username&gt;_&lt;hậu tố&gt;" (info, menu, role, grouprole, FULLPERMISION).
    /// Hậu tố không được chứa dấu "_" vì username có thể chứa dấu này.
    /// </summary>
    public static class UserCacheKey
    {
        /// <summary>
        /// Kiểm tra khoá cache có đúng là của người dùng hay không (không phân biệt hoa thường).
        /// Lấy phần trước dấu "_" cuối cùng làm username để "an" không khớp "lan_info" hay "an_binh_info".
        /// </summary>
        public static bool BelongsTo(string? cacheKey, string? userName)
        {
            if (string.IsNullOrWhiteSpace(cacheKey) || string.IsNullOrWhiteSpace(userName))
                return false;

            var separator = cacheKey.LastIndexOf('_');
            if (separator <= 0)
                return false;

            return string.Equals(cacheKey.Substring(0, separator).Trim(), userName.Trim(), StringComparison.OrdinalIgnoreCase);
        }
    }
}
