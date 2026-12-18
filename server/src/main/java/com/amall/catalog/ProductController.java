package com.amall.catalog;

import com.amall.catalog.dto.ProductDetail;
import com.amall.catalog.dto.ProductQuery;
import com.amall.catalog.dto.ProductSummary;
import com.amall.common.ApiResponse;
import com.amall.common.PageResult;
import com.amall.common.ValidationException;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/products")
public class ProductController {

    private final ProductService productService;

    public ProductController(ProductService productService) {
        this.productService = productService;
    }

    @GetMapping
    public ApiResponse<PageResult<ProductSummary>> list(
            @RequestParam(name = "query", required = false) String query,
            @RequestParam(name = "categoryId", required = false) Long categoryId,
            @RequestParam(name = "section", required = false) String section,
            @RequestParam(name = "page", defaultValue = "1") Integer page,
            @RequestParam(name = "size", defaultValue = "10") Integer size,
            @RequestParam(name = "sort", required = false) String sort,
            @RequestParam(name = "minPriceCent", required = false) Integer minPriceCent,
            @RequestParam(name = "maxPriceCent", required = false) Integer maxPriceCent) {
        int resolvedPage = page == null ? ProductQuery.DEFAULT_PAGE : page;
        int resolvedSize = size == null ? ProductQuery.DEFAULT_SIZE : size;
        ProductQuery productQuery = new ProductQuery(
                query,
                categoryId,
                section,
                resolvedPage,
                resolvedSize,
                sort,
                minPriceCent,
                maxPriceCent);
        return ApiResponse.ok("查询成功", productService.queryProducts(productQuery));
    }

    @GetMapping("/{id}")
    public ApiResponse<ProductDetail> detail(@PathVariable("id") Long id) {
        if (id == null || id <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        return ApiResponse.ok("查询成功", productService.getProductDetail(id));
    }
}
