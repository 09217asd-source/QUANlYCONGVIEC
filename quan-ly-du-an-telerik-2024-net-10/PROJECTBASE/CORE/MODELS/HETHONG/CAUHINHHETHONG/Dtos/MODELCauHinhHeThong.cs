namespace MODELS.HETHONG.CAUHINHHETHONG.Dtos
{
    public class MODELCauHinhHeThong : MODELBase
    {
        public Guid Id { get; set; }
        public string? Email { get; set; }
        public string? Password { get; set; }
        public string? Host { get; set; }
        public int? Port { get; set; }
    }
}
