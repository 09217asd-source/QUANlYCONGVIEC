using System.Runtime.Caching;

namespace FE.Helpers
{
    public class InMemoryCache : ICacheService
    {
        public T? Get<T>(string cacheKey) where T : class
        {
            T? item = MemoryCache.Default.Get(cacheKey) as T;
            // 11/12/2026: FE vừa đổi bản (cổng điều phối) → lấy lại thông tin đăng nhập từ bản dự phòng mã hoá, người dùng không phải đăng nhập lại
            if (item == null && typeof(T) == typeof(string) && cacheKey.EndsWith("_info", StringComparison.Ordinal) && HeThongDiemCuoi.DocPhien(cacheKey) is (string gt, DateTime het))
            {
                MemoryCache.Default.Set(cacheKey, gt, new CacheItemPolicy { AbsoluteExpiration = het, Priority = CacheItemPriority.NotRemovable });
                item = gt as T;
            }
            return item;
        }

        public void Set<T>(string cacheKey, T item, int minute = 5) where T : class
        {
            T? itemExist = MemoryCache.Default.Get(cacheKey) as T;
            if (itemExist != null)
            {
                MemoryCache.Default.Remove(cacheKey);
            }
            // 11/12/2026: thông tin người đăng nhập («<user>_info») không được để MemoryCache tự dọn khi máy thiếu RAM
            //   (trước đây bị đẩy ra màn đăng nhập sau vài phút dù cookie còn hạn) — vẫn hết hạn theo thời gian như cũ.
            if (cacheKey.EndsWith("_info", StringComparison.Ordinal))
            {
                MemoryCache.Default.Add(cacheKey, item, new CacheItemPolicy { AbsoluteExpiration = DateTime.Now.AddMinutes(minute), Priority = CacheItemPriority.NotRemovable });
                if (item is string chuoi) HeThongDiemCuoi.GhiPhien(cacheKey, chuoi, DateTime.Now.AddMinutes(minute));   // 11/12/2026: chỉ ghi khi bật lưu phiên (tiến trình con của cổng / cài tại chỗ trong IIS)
            }
            else
                MemoryCache.Default.Add(cacheKey, item, DateTime.Now.AddMinutes(minute));
        }
    }

    interface ICacheService
    {
        T? Get<T>(string cacheKey) where T : class;
        void Set<T>(string cacheKey, T item, int minute = 5) where T : class;
    }
}
