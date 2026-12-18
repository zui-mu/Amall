package com.amall.catalog;

import com.amall.catalog.dto.ProductSummary;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface ProductMapper {

    long countProducts(
            @Param("query") String query,
            @Param("categoryId") Long categoryId,
            @Param("section") String section,
            @Param("minPriceCent") Integer minPriceCent,
            @Param("maxPriceCent") Integer maxPriceCent);

    List<ProductSummary> selectProducts(
            @Param("query") String query,
            @Param("categoryId") Long categoryId,
            @Param("section") String section,
            @Param("sort") String sort,
            @Param("minPriceCent") Integer minPriceCent,
            @Param("maxPriceCent") Integer maxPriceCent,
            @Param("limit") int limit,
            @Param("offset") long offset);

    com.amall.catalog.dto.ProductDetailRow selectProductDetail(@Param("id") long id);

    List<com.amall.catalog.dto.ProductSku> selectProductSkus(@Param("productId") long productId);
}
