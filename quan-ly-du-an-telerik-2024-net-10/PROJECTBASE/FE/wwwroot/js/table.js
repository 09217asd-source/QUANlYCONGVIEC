
      function adjustGridHeight() {
     var grid = $("#gridData").data("kendoGrid");
     if (!grid) return;

     setTimeout(function () {
         var windowHeight = $(window).height();

         // Lấy chiều cao header và footer thực tế
         var headerHeight = $(".main-header").outerHeight() || 0;
         var footerHeight = $(".main-footer").outerHeight() || 0;

         // Nếu bạn có thêm phần breadcrumb/header phía trong content, thêm ở đây
         var otherOffsets = 49; // padding, margin phụ khác nếu cần

         // Chiều cao cho toàn bộ grid wrapper
         var totalGridHeight = windowHeight - headerHeight - footerHeight - otherOffsets;

         
         var wrapper = grid.wrapper;
         var gridHeaderHeight = wrapper.find(".k-grid-header").outerHeight() || 0;
         var pagerHeight = wrapper.find(".k-pager-wrap").outerHeight() || 0;
         var contentHeight = totalGridHeight - gridHeaderHeight - pagerHeight;

         // Gán lại chiều cao
         wrapper.height(totalGridHeight);

         var content = wrapper.find(".k-grid-content");
         var lockedContent = wrapper.find(".k-grid-content-locked");

         content.css({
             height: contentHeight + "px",
             overflowY: "auto"
         });

         lockedContent.css({
             height: contentHeight + "px",
             overflowY: "hidden"
         });

         // Đồng bộ cuộn
         content.off("scroll.sync").on("scroll.sync", function () {
             lockedContent.scrollTop(content.scrollTop());
         });
         
         grid.resize();

     }, 200);

 }
function adjustGridHeightBase(gridId) {
    setTimeout(() => {
        const $grid = $("#" + gridId).data("kendoGrid");
        if (!$grid) return;

        var gridElement = $("#" + gridId),
            dataArea = gridElement.find(".k-grid-content"),
            otherElementsHeight = 0;
        var padding = 13;

        gridElement.children().not(".k-grid-content").each(function() {
            otherElementsHeight += $(this).outerHeight(true);
        });
 
        var windowHeight = $(window).height(); 
        var mainHeight = $(".main-header").outerHeight(true) || 0;
        var footerHeight = $(".main-footer").outerHeight() || 0;
        var ktabstrip = $("ul.k-tabstrip-items").outerHeight()|| 0;
     
        const gridHeaderHeight = gridElement.find(".k-grid-header").outerHeight() || 0;
        var gridFooter = $(".k-grid-footer").outerHeight(true) || 0; 
        const pagerHeight = gridElement.find(".k-pager-wrap").outerHeight() || 0;
        const toolbarHeight =
        gridElement.find(".k-toolbar.k-grid-toolbar").outerHeight() || 0; 
        var fiterDataHeight = $(".filter-data").outerHeight() || 0;
        var cardtoolbarHeight = $(".card-toolbar").first().outerHeight() || 0;
        var cardfooterHeight = $(".card-footer").last().outerHeight() || 0;
        
        var pctabs = $(".pc-tabs").not("#accordion .pc-tabs").first().outerHeight() || 0;
      
         fiterDataHeight = $("#accordion").outerHeight() || 0;
        // Special DOM 
        const collapseHeader = $(".collapse-header").first().outerHeight() || 0; // view quản lý cây dự án
        const DuAnAccordion = $(".content-header:has(#DuAnAccordion)").outerHeight() || 0; // view quản lý cây dự án 

 
        var availableHeight = windowHeight - mainHeight - footerHeight
        - fiterDataHeight - pctabs - padding
        - gridHeaderHeight - pagerHeight - gridFooter - toolbarHeight - ktabstrip
        - cardtoolbarHeight - cardfooterHeight  
        - (collapseHeader + DuAnAccordion);
        
        
        // console.log('availableHeight :', availableHeight);
        // console.log('1111-DuAnAccordion :', DuAnAccordion);
        // console.log('collapseHeader :', collapseHeader);
        // console.log('footerHeight :', footerHeight);
        // console.log('mainHeight :', mainHeight);
        // console.log('fiterDataHeight :', fiterDataHeight);
        // console.log('toolbarHeight :', toolbarHeight);
        // console.log('gridFooter :', gridFooter);
        // console.log('pagerHeight :', pagerHeight);
        // console.log('gridHeaderHeight :', gridHeaderHeight);
        // console.log('cardfooterHeight :', cardfooterHeight);
        // console.log('cardtoolbarHeight :', cardtoolbarHeight); 
        // console.log('ktabstrip :', ktabstrip);
        // console.log('pctabs :', pctabs);
     
        if (availableHeight < 113) { 
            availableHeight = 113;
        } 
        if ($grid) { 
            var gridnorecords = gridElement.find(".k-grid-norecords"); 
            gridElement.find(".k-grid-content-locked").height(availableHeight); 
            dataArea.height(availableHeight);
            
        } 
    }, 700);

} 
function onGridDataBound(e) { 
    adjustGridHeightBase("gridData");
}

function checkExistOneGrid() {
    let grid = $(".k-grid");
    if(grid > 1) {
        return false;
    } else {
        return true;
    }
}
// hàm reset height grid khi đóng mở block lọc dữ liệu
function resizeGridWidthAccordion(status, accordionHeight, selector) {  
    $grid = $(".k-grid"); 
    if (!$grid.data("kendoGrid")) return;  

    $grid.each(function() {
        var dataArea = $(this).find(".k-grid-content");  
        var dataAreaLocked = $(this).find(".k-grid-content-locked");
    
        var currentHeight = $(dataArea).outerHeight();     
        if (status == 1) { 
            $(dataArea).height(currentHeight - accordionHeight);
            $(dataAreaLocked).height(currentHeight - accordionHeight);
        }else { 
            $(dataArea).height(currentHeight + accordionHeight);
            $(dataAreaLocked).height(currentHeight + accordionHeight);
        }
    }) 
} 
function closeAccordion() {
    $(".accordion-collapse.collapse.show").addClass("no-transition");
    $(".accordion-collapse.collapse.show").collapse('hide');  
    $(".accordion-collapse").removeClass("no-transition");
}
$(document).ready(function () {
    var wrapper = document.getElementById("idpagebodywrapper");
    var footer = document.querySelector("footer.main-footer");
    setTimeout(() => {
        closeAccordion();
    }, 70);
    if (footer) {
        footer.style.height = "1px";
    }
    // setTimeout(() => { 
    //     const accordionHeight = $(".accordion-collapse").outerHeight() || 0;    
    //     $(document).on('show.bs.collapse', ".accordion-collapse", function () {   
        //         resizeGridWidthAccordion(1, accordionHeight)
        //     });
        //     $(document).on('hide.bs.collapse', ".accordion-collapse", function () { 
            //         resizeGridWidthAccordion(0, accordionHeight) 
            //     });
    // }, 700);
    setTimeout(() => { 
        $(document).on('show.bs.collapse',".accordion-collapse", function () {  
            var $accordion = $(this);
            // Lấy chiều cao đã lưu từ khi mở  
            const accordionHeight = $accordion.data('accordion-height') || ($accordion.outerHeight() > 0 ? $accordion.outerHeight() : 0); 
            resizeGridWidthAccordion(1, accordionHeight, $accordion);  
        });
        $(document).on('hide.bs.collapse',".accordion-collapse", function () {  
            var $accordion = $(this);   
            const accordionHeight = $accordion.outerHeight() > 0 ? $accordion.outerHeight() : 0;  
            $accordion.data('accordion-height', accordionHeight);
            resizeGridWidthAccordion(0, accordionHeight, $accordion);   
        });
    }, 50); 
    
    adjustGridHeightBase("gridData");
    $(window).resize(function () {
        adjustGridHeightBase("gridData");
        
    });

});


 