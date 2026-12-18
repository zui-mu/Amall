package com.amall.home;

import com.amall.common.ApiResponse;
import com.amall.home.dto.BannerItem;
import com.amall.home.dto.CategoryItem;
import com.amall.home.dto.HomeSection;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
public class HomeController {

    private final HomeService homeService;

    public HomeController(HomeService homeService) {
        this.homeService = homeService;
    }

    @GetMapping("/home/banners")
    public ApiResponse<List<BannerItem>> banners() {
        return ApiResponse.ok(homeService.getBanners());
    }

    @GetMapping("/categories")
    public ApiResponse<List<CategoryItem>> categories() {
        return ApiResponse.ok(homeService.getCategories());
    }

    @GetMapping("/home/sections")
    public ApiResponse<List<HomeSection>> sections() {
        return ApiResponse.ok(homeService.getSections());
    }
}
