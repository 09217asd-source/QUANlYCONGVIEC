// 06/12/2026 — THAY DATABASECONNECT.dll (mã đóng, có ràng buộc ENCRYPT.ILicense) bằng mã nguồn trong dự án — «Phương án B».
// Giữ nguyên namespace DATABASECONNECT.Infrastructure + tên giao diện / hàm (kể cả chính tả «Excute») để ~160 tệp
// «using DATABASECONNECT.Infrastructure;» và 584 lệnh gọi SP không phải sửa.
//
// Hành vi (suy ra từ cách code đang dùng — thư viện cũ bị làm rối, không chạy được trên Mac để so):
//  • Truy vấn EF theo dõi thay đổi (tracking) như EF mặc định — thư viện cũ có riêng GetByIdAsDetached nên các hàm còn lại là tracking.
//  • Update(x): x là bản mới cùng khoá với bản đang theo dõi → chép giá trị vào bản đang theo dõi (không lỗi «already being tracked»).
//  • ExcuteStoredProcedure: «EXEC tên @a = @a, @o = @o OUTPUT» THEO TÊN khi mọi tên đều có trong SP (sys.parameters, nhớ RAM) —
//    đối chiếu PROD 06/12: 86 lệnh gọi khác thứ tự với SP nhưng đúng tên ⇒ thư viện cũ truyền theo tên; tên lạ (vd @id thay @NhanSuId)
//    → «EXEC tên @a, @b OUTPUT» THEO VỊ TRÍ; tham số null → DBNull; chạy trên CHÍNH kết nối EF của DbContext (DonViSessionInterceptor gắn UserId khi mở kết nối) và trong
//    giao dịch EF đang mở nếu có; đọc hết kết quả rồi mới trả → tham số OUTPUT có giá trị; gỡ tham số khỏi lệnh để mảng dùng lại được.
//  • Ghép cột → thuộc tính theo tên (không phân biệt hoa thường), tự đổi kiểu hợp lý (int→long, DateTime→DateOnly, chuỗi→Guid…);
//    cột không có thuộc tính / đổi kiểu không được → bỏ qua.
using System.Collections;
using System.Collections.Concurrent;
using System.Data;
using System.Data.Common;
using System.Globalization;
using System.Linq.Expressions;
using System.Reflection;
using EFCore.BulkExtensions;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Query;
using Microsoft.EntityFrameworkCore.Storage;

namespace DATABASECONNECT.Infrastructure
{
    public interface IRepository<T> : IDisposable where T : class
    {
        IQueryable<T> GetAll();
        IQueryable<T> GetAll(Expression<Func<T, bool>> predicate, params string[] includes);
        IQueryable<T> GetMultiPaging(Expression<Func<T, bool>> predicate, out int total, int index = 0, int size = 50, params string[] includes);
        T GetById(Guid id);
        Task<T> GetAsyncById(Guid id);
        T Find(Expression<Func<T, bool>> match);
        Task<T> FindAsync(Expression<Func<T, bool>> match);
        T GetByIdAsDetached(Guid id);
        void Add(T entity);
        void AddRange(IEnumerable<T> entities);
        void Update(T entity);
        void UpdateRange(IEnumerable<T> entities);
        void Delete(T entity);
        void Delete(Guid id);
        void DeleteRange(IEnumerable<T> entities);
        void BulkInsert(IList<T> entities);
        void BulkUpdate(IList<T> entities);
        void BulkRemove(IList<T> entities);
        bool Exists(Guid id);
        int SaveChanges();
        Task<int> SaveChangesAsync();
        int Count();
        Task<int> CountAsync();
        Task<IEnumerable<T>> ListAsync();
        Task<IEnumerable<T>> ListAsync(Expression<Func<T, bool>> predicate, Func<IQueryable<T>, IOrderedQueryable<T>> orderBy = null);
        Task<IEnumerable<T>> ListAsync(Expression<Func<T, bool>> predicate, Func<IQueryable<T>, IOrderedQueryable<T>> orderBy, Func<IQueryable<T>, IIncludableQueryable<T, object>> include);
        List<T> ExcuteStoredProcedure(string storeName, object parameters);
        T ExcuteStoredProcedureFirstOrDefault(string storeName, object parameters);
        List<T> ExcuteStoredProcedure(string storeName, params SqlParameter[] parameters);
        T ExcuteStoredProcedureFirstOrDefault(string storeName, params SqlParameter[] parameters);
        List<T> ExcuteSQL(string sql);
        T ExcuteSQLFirstOrDefault(string sql);
        IQueryable<T> ExecuteSqlQuery(string sql);
    }

    public interface IRepositoryFactory
    {
        IRepository<T> GetRepository<T>() where T : class;
    }

    public interface IUnitOfWork : IDisposable
    {
        IRepository<TEntity> GetRepository<TEntity>() where TEntity : class;
        int Commit(bool acceptAllChangesOnSuccess = true);
        Task<int> CommitAsync(bool acceptAllChangesOnSuccess = true);
    }

    public interface IUnitOfWork<TContext> : IUnitOfWork where TContext : DbContext
    {
        TContext Context { get; }
    }

    public class UnitOfWork<TContext> : IRepositoryFactory, IUnitOfWork<TContext> where TContext : DbContext
    {
        private readonly Dictionary<Type, object> _kho = new();
        public TContext Context { get; }

        public UnitOfWork(TContext context) { Context = context ?? throw new ArgumentNullException(nameof(context)); }

        public IRepository<TEntity> GetRepository<TEntity>() where TEntity : class
        {
            if (!_kho.TryGetValue(typeof(TEntity), out var r)) { r = new Repository<TEntity>(Context); _kho[typeof(TEntity)] = r; }
            return (IRepository<TEntity>)r;
        }

        /// <summary>Chạy lệnh SQL có tham số (OUTPUT nhận về qua chính SqlParameter truyền vào). Trả số dòng ảnh hưởng.</summary>
        public int StoreProcedureWithOuput(string sql, params object[] parameters) => Context.Database.ExecuteSqlRaw(sql, parameters ?? Array.Empty<object>());

        public int Commit(bool acceptAllChangesOnSuccess = true) => Context.SaveChanges(acceptAllChangesOnSuccess);
        public Task<int> CommitAsync(bool acceptAllChangesOnSuccess = true) => Context.SaveChangesAsync(acceptAllChangesOnSuccess);

        // DbContext do DI quản lý (scoped) — không huỷ ở đây.
        protected virtual void Dispose(bool disposing) { if (disposing) _kho.Clear(); }
        public void Dispose() { Dispose(true); GC.SuppressFinalize(this); }
    }

    public class Repository<T> : IRepository<T> where T : class
    {
        private const int THOI_GIAN_CHO_MAC_DINH = 300;   // giây — SP báo cáo / lương nặng
        protected readonly DbContext _context;
        private DbSet<T> _set;
        protected DbSet<T> Set => _set ??= _context.Set<T>();   // lười: T có thể là model kết quả SP (không phải bảng)

        public Repository(DbContext context) { _context = context ?? throw new ArgumentNullException(nameof(context)); }

        // ===== Truy vấn EF =====
        public IQueryable<T> GetAll() => Set;
        public IQueryable<T> GetAll(Expression<Func<T, bool>> predicate, params string[] includes)
        {
            IQueryable<T> q = Set;
            if (includes != null) foreach (var i in includes) if (!string.IsNullOrWhiteSpace(i)) q = q.Include(i);
            return predicate == null ? q : q.Where(predicate);
        }
        public IQueryable<T> GetMultiPaging(Expression<Func<T, bool>> predicate, out int total, int index = 0, int size = 50, params string[] includes)
        {
            var q = GetAll(predicate, includes);
            total = q.Count();
            if (size <= 0) size = 50;
            return q.Skip(Math.Max(index, 0) * size).Take(size);
        }
        public T GetById(Guid id) => Set.Find(id);
        public async Task<T> GetAsyncById(Guid id) => await Set.FindAsync(id);
        public T Find(Expression<Func<T, bool>> match) => Set.FirstOrDefault(match);
        public Task<T> FindAsync(Expression<Func<T, bool>> match) => Set.FirstOrDefaultAsync(match);
        public T GetByIdAsDetached(Guid id)
        {
            var e = Set.Find(id);
            if (e != null) _context.Entry(e).State = EntityState.Detached;
            return e;
        }
        public bool Exists(Guid id) => Set.Find(id) != null;
        public int Count() => Set.Count();
        public Task<int> CountAsync() => Set.CountAsync();
        public async Task<IEnumerable<T>> ListAsync() => await Set.ToListAsync();
        public async Task<IEnumerable<T>> ListAsync(Expression<Func<T, bool>> predicate, Func<IQueryable<T>, IOrderedQueryable<T>> orderBy = null)
            => await ListAsync(predicate, orderBy, null);
        public async Task<IEnumerable<T>> ListAsync(Expression<Func<T, bool>> predicate, Func<IQueryable<T>, IOrderedQueryable<T>> orderBy, Func<IQueryable<T>, IIncludableQueryable<T, object>> include)
        {
            IQueryable<T> q = Set;
            if (include != null) q = include(q);
            if (predicate != null) q = q.Where(predicate);
            if (orderBy != null) q = orderBy(q);
            return await q.ToListAsync();
        }

        // ===== Ghi (lưu khi UnitOfWork.Commit) =====
        public void Add(T entity) { if (entity != null) Set.Add(entity); }
        public void AddRange(IEnumerable<T> entities) { if (entities != null) Set.AddRange(entities); }

        public void Update(T entity)
        {
            if (entity == null) return;
            var e = _context.Entry(entity);
            if (e.State == EntityState.Detached)
            {
                var dang = BanDangTheoDoi(e);
                if (dang != null)
                {
                    dang.CurrentValues.SetValues(entity);
                    if (dang.State == EntityState.Unchanged) dang.State = EntityState.Modified;
                    return;
                }
                Set.Update(entity);
            }
            else if (e.State != EntityState.Added) e.State = EntityState.Modified;
        }
        public void UpdateRange(IEnumerable<T> entities) { if (entities != null) foreach (var x in entities.ToList()) Update(x); }

        public void Delete(T entity)
        {
            if (entity == null) return;
            var e = _context.Entry(entity);
            if (e.State == EntityState.Detached)
            {
                var dang = BanDangTheoDoi(e);
                if (dang != null) { Set.Remove((T)dang.Entity); return; }
            }
            Set.Remove(entity);
        }
        public void Delete(Guid id) { var e = Set.Find(id); if (e != null) Set.Remove(e); }
        public void DeleteRange(IEnumerable<T> entities) { if (entities != null) foreach (var x in entities.ToList()) Delete(x); }

        public void BulkInsert(IList<T> entities) { if (entities?.Count > 0) _context.BulkInsert(entities); }
        public void BulkUpdate(IList<T> entities) { if (entities?.Count > 0) _context.BulkUpdate(entities); }
        public void BulkRemove(IList<T> entities) { if (entities?.Count > 0) _context.BulkDelete(entities); }

        public int SaveChanges() => _context.SaveChanges();
        public Task<int> SaveChangesAsync() => _context.SaveChangesAsync();

        /// <summary>Bản khác (khác tham chiếu) cùng khoá chính đang được DbContext theo dõi.</summary>
        private EntityEntry BanDangTheoDoi(EntityEntry moi)
        {
            var khoa = moi.Metadata.FindPrimaryKey();
            if (khoa == null) return null;
            var gt = khoa.Properties.Select(p => moi.Property(p.Name).CurrentValue).ToArray();
            if (gt.Any(v => v == null)) return null;
            foreach (var d in _context.ChangeTracker.Entries<T>())
            {
                if (ReferenceEquals(d.Entity, moi.Entity)) continue;
                var ok = true;
                for (int i = 0; i < khoa.Properties.Count && ok; i++) ok = Equals(d.Property(khoa.Properties[i].Name).CurrentValue, gt[i]);
                if (ok) return d;
            }
            return null;
        }

        // ===== Stored procedure / SQL thô =====
        public List<T> ExcuteStoredProcedure(string storeName, object parameters) => ExcuteStoredProcedure(storeName, DoiThamSo(parameters));
        public T ExcuteStoredProcedureFirstOrDefault(string storeName, object parameters) => ExcuteStoredProcedure(storeName, parameters).FirstOrDefault();
        public T ExcuteStoredProcedureFirstOrDefault(string storeName, params SqlParameter[] parameters) => ExcuteStoredProcedure(storeName, parameters).FirstOrDefault();

        public List<T> ExcuteStoredProcedure(string storeName, params SqlParameter[] parameters)
        {
            if (string.IsNullOrWhiteSpace(storeName)) throw new ArgumentException("Thiếu tên stored procedure.", nameof(storeName));
            var ten = storeName.Trim();
            var ds = (parameters ?? Array.Empty<SqlParameter>()).Where(p => p != null && p.Direction != ParameterDirection.ReturnValue).ToArray();
            foreach (var p in ds)
            {
                if (string.IsNullOrWhiteSpace(p.ParameterName)) throw new ArgumentException("Tham số SP thiếu tên (" + ten + ").");
                // 07/12/2026: code cũ có tên thừa dấu cách («@iIsDuyet », «@iTuNgay ») → không khớp sys.parameters → rơi về truyền THEO VỊ TRÍ
                // sai thứ tự (lỗi «Operand type clash» / «nvarchar to int» ở Đề nghị thanh toán, Tạm ứng, Thanh toán tạm ứng) — bỏ dấu cách hai đầu.
                p.ParameterName = p.ParameterName.Trim();
                if (!p.ParameterName.StartsWith("@")) p.ParameterName = "@" + p.ParameterName;
                if ((p.Direction == ParameterDirection.Input || p.Direction == ParameterDirection.InputOutput) && p.Value == null) p.Value = DBNull.Value;
            }
            // Theo TÊN khi mọi tên tham số đều có trong SP (code có ~86 chỗ khác thứ tự với SP nhưng đúng tên);
            // còn lại (tên trong code khác tên trong SP) → theo VỊ TRÍ như ghi chú cũ «OUTPUT phải ở cuối».
            return ChayDoc(cmd =>
            {
                var theoTen = ds.Length > 0 && ThamSoSp(cmd, ten, ds.Select(p => p.ParameterName));
                var phan = ds.Select(p => (theoTen ? p.ParameterName + " = " : "") + p.ParameterName
                    + (p.Direction == ParameterDirection.Output || p.Direction == ParameterDirection.InputOutput ? " OUTPUT" : ""));
                return "EXEC " + ten + (ds.Length > 0 ? " " + string.Join(", ", phan) : "");
            }, ds);
        }

        private static readonly ConcurrentDictionary<string, HashSet<string>> _thamSoSp = new(StringComparer.OrdinalIgnoreCase);

        /// <summary>Mọi tên trong <paramref name="ten"/> đều là tham số của SP? Tra sys.parameters (nhớ RAM; thiếu tên thì tra lại một lần — SP vừa ALTER).</summary>
        private static bool ThamSoSp(DbCommand goc, string sp, IEnumerable<string> ten)
        {
            HashSet<string> Doc()
            {
                using var c = goc.Connection.CreateCommand();
                c.Transaction = goc.Transaction;
                c.CommandText = "SELECT name FROM sys.parameters WHERE object_id = OBJECT_ID(@sp)";
                var p = c.CreateParameter(); p.ParameterName = "@sp"; p.Value = sp; c.Parameters.Add(p);
                var hs = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                using (var r = c.ExecuteReader()) while (r.Read()) hs.Add(r.GetString(0));
                _thamSoSp[sp] = hs;
                return hs;
            }
            try
            {
                var ds = ten.ToList();
                var hs = _thamSoSp.TryGetValue(sp, out var h) ? h : Doc();
                if (ds.All(hs.Contains)) return true;
                if (_thamSoSp.ContainsKey(sp) && hs == h) hs = Doc();
                return hs.Count > 0 && ds.All(hs.Contains);
            }
            catch { return false; }
        }

        public List<T> ExcuteSQL(string sql) => ChayDoc(_ => sql, Array.Empty<SqlParameter>());
        public T ExcuteSQLFirstOrDefault(string sql) => ExcuteSQL(sql).FirstOrDefault();
        public IQueryable<T> ExecuteSqlQuery(string sql) => Set.FromSqlRaw(sql);

        private static SqlParameter[] DoiThamSo(object o)
        {
            switch (o)
            {
                case null: return Array.Empty<SqlParameter>();
                case SqlParameter p: return new[] { p };
                case IEnumerable<SqlParameter> ds: return ds.ToArray();
                case IDictionary dic:
                    return dic.Keys.Cast<object>().Select(k => new SqlParameter("@" + k.ToString().TrimStart('@'), dic[k] ?? DBNull.Value)).ToArray();
                case IEnumerable e when o is not string:
                    return e.Cast<object>().OfType<SqlParameter>().ToArray();
            }
            return o.GetType().GetProperties(BindingFlags.Public | BindingFlags.Instance).Where(p => p.CanRead && p.GetIndexParameters().Length == 0)
                .Select(p => new SqlParameter("@" + p.Name, p.GetValue(o) ?? DBNull.Value)).ToArray();
        }

        private List<T> ChayDoc(Func<DbCommand, string> lamSql, SqlParameter[] thamSo)
        {
            var db = _context.Database;
            var cn = db.GetDbConnection();
            var tuMo = cn.State != ConnectionState.Open;
            if (tuMo) db.OpenConnection();   // qua EF → interceptor gắn UserId (RLS) như lệnh EF
            using var cmd = cn.CreateCommand();
            try
            {
                cmd.CommandType = CommandType.Text;
                cmd.CommandTimeout = db.GetCommandTimeout() ?? THOI_GIAN_CHO_MAC_DINH;
                var gd = db.CurrentTransaction?.GetDbTransaction();
                if (gd != null) cmd.Transaction = gd;
                cmd.CommandText = lamSql(cmd);
                foreach (var p in thamSo) cmd.Parameters.Add(p);
                using (var dr = cmd.ExecuteReader())
                {
                    var kq = DocKetQua(dr);
                    while (dr.NextResult()) { }   // đọc hết các tập kết quả → tham số OUTPUT có giá trị
                    return kq;
                }
            }
            finally
            {
                cmd.Parameters.Clear();   // trả SqlParameter về tự do: mảng tham số dùng lại cho lệnh sau được
                if (tuMo) db.CloseConnection();
            }
        }

        // ===== Ghép cột → thuộc tính =====
        private static readonly ConcurrentDictionary<Type, Dictionary<string, PropertyInfo>> _thuocTinh = new();

        private static List<T> DocKetQua(DbDataReader dr)
        {
            var kq = new List<T>();
            if (dr.FieldCount == 0) return kq;
            var kieu = typeof(T);
            var tt = _thuocTinh.GetOrAdd(kieu, k =>
            {
                var d = new Dictionary<string, PropertyInfo>(StringComparer.Ordinal);
                foreach (var p in k.GetProperties(BindingFlags.Public | BindingFlags.Instance))
                    if (p.CanWrite && p.GetIndexParameters().Length == 0 && !d.ContainsKey(p.Name)) d[p.Name] = p;   // thuộc tính lớp con che lớp cha: lấy cái đầu
                return d;
            });
            var cot = new PropertyInfo[dr.FieldCount];
            for (int i = 0; i < dr.FieldCount; i++)
            {
                var ten = dr.GetName(i);
                if (string.IsNullOrEmpty(ten)) continue;
                if (tt.TryGetValue(ten, out var p)) cot[i] = p;   // đúng chữ trước
                else cot[i] = tt.Values.FirstOrDefault(x => string.Equals(x.Name, ten, StringComparison.OrdinalIgnoreCase));
            }
            var dungGiaTri = kieu.IsValueType || kieu == typeof(string);
            while (dr.Read())
            {
                T o = dungGiaTri ? default : (T)Activator.CreateInstance(kieu, true);
                for (int i = 0; i < cot.Length; i++)
                {
                    var p = cot[i];
                    if (p == null || dr.IsDBNull(i)) continue;
                    var v = dr.GetValue(i);
                    if (DoiKieu(v, p.PropertyType, out var gt))
                    {
                        try { p.SetValue(o, gt); } catch { /* bỏ cột không gán được */ }
                    }
                }
                kq.Add(o);
            }
            return kq;
        }

        internal static bool DoiKieu(object v, Type dich, out object kq)
        {
            kq = null;
            if (v == null || v is DBNull) return false;
            var goc = Nullable.GetUnderlyingType(dich) ?? dich;
            if (goc.IsInstanceOfType(v)) { kq = v; return true; }
            try
            {
                if (goc == typeof(string)) { kq = v is DateTime dt ? dt.ToString("yyyy-MM-ddTHH:mm:ss.FFFFFFF", CultureInfo.InvariantCulture) : Convert.ToString(v, CultureInfo.InvariantCulture); return true; }
                if (goc == typeof(Guid)) { if (v is string s && Guid.TryParse(s, out var g)) { kq = g; return true; } if (v is byte[] b && b.Length == 16) { kq = new Guid(b); return true; } return false; }
                if (goc == typeof(DateOnly)) { if (v is DateTime d) { kq = DateOnly.FromDateTime(d); return true; } if (v is DateTimeOffset dto) { kq = DateOnly.FromDateTime(dto.DateTime); return true; } if (v is string s && DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d2)) { kq = DateOnly.FromDateTime(d2); return true; } return false; }
                if (goc == typeof(TimeOnly)) { if (v is TimeSpan ts) { kq = TimeOnly.FromTimeSpan(ts); return true; } if (v is DateTime d) { kq = TimeOnly.FromDateTime(d); return true; } return false; }
                if (goc == typeof(DateTime)) { if (v is DateTimeOffset dto) { kq = dto.DateTime; return true; } if (v is DateOnly don) { kq = don.ToDateTime(TimeOnly.MinValue); return true; } if (v is string s && DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d)) { kq = d; return true; } return false; }
                if (goc == typeof(DateTimeOffset)) { if (v is DateTime d) { kq = new DateTimeOffset(d); return true; } return false; }
                if (goc == typeof(TimeSpan)) { if (v is DateTime d) { kq = d.TimeOfDay; return true; } if (v is string s && TimeSpan.TryParse(s, CultureInfo.InvariantCulture, out var t)) { kq = t; return true; } return false; }
                if (goc == typeof(bool)) { if (v is string s) { if (bool.TryParse(s, out var b)) { kq = b; return true; } if (s == "1" || s == "0") { kq = s == "1"; return true; } return false; } kq = Convert.ToBoolean(v, CultureInfo.InvariantCulture); return true; }
                if (goc.IsEnum) { kq = v is string s ? Enum.Parse(goc, s, true) : Enum.ToObject(goc, Convert.ChangeType(v, Enum.GetUnderlyingType(goc), CultureInfo.InvariantCulture)); return true; }
                if (v is IConvertible && typeof(IConvertible).IsAssignableFrom(goc)) { kq = Convert.ChangeType(v, goc, CultureInfo.InvariantCulture); return true; }
            }
            catch { }
            return false;
        }

        public void Dispose() { GC.SuppressFinalize(this); }
    }
}
