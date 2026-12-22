namespace MODELS.THONGKE.HOME.Dtos
{
    public class MODELBugChart : MODELBase
    {
        public string TenGoi { get; set; } = null!;
        /// <summary>
        /// [0,7,0,0,0,0,1,0,2,0,0,0]
        /// </summary>
        public List<int> Data { get; set; } = null!;
        /// <summary>
        /// "[0,7,0,0,0,0,1,0,2,0,0,0]"
        /// </summary>
        public string DataJSON { get; set; } = null!;
        public string Color { get; set; } = null!;
    }

}
