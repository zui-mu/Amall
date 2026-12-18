package com.amall.catalog;

import com.amall.catalog.dto.ProductDetail;
import com.amall.catalog.dto.ProductDetailRow;
import com.amall.catalog.dto.ProductQuery;
import com.amall.catalog.dto.ProductSku;
import com.amall.catalog.dto.ProductSummary;
import com.amall.common.BusinessException;
import com.amall.common.PageResult;
import com.amall.common.ValidationException;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.ArrayList;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

@Service
public class ProductService {

    private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper();
    private static final TypeReference<List<String>> STRING_LIST_TYPE = new TypeReference<>() {};

    private final ProductMapper productMapper;

    public ProductService(ProductMapper productMapper) {
        this.productMapper = productMapper;
    }

    public PageResult<ProductSummary> queryProducts(ProductQuery query) {
        long total = productMapper.countProducts(
                query.query(),
                query.categoryId(),
                query.section(),
                query.minPriceCent(),
                query.maxPriceCent());
        long offset = (long) (query.page() - 1) * query.size();
        List<ProductSummary> items = total == 0 || offset >= total
                ? List.of()
                : productMapper.selectProducts(
                        query.query(),
                        query.categoryId(),
                        query.section(),
                        query.sort(),
                        query.minPriceCent(),
                        query.maxPriceCent(),
                        query.size(),
                        offset);
        boolean hasMore = (long) query.page() * query.size() < total;
        return new PageResult<>(items, query.page(), query.size(), total, hasMore);
    }

    public ProductDetail getProductDetail(long id) {
        if (id <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        ProductDetailRow row = productMapper.selectProductDetail(id);
        if (row == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "商品不存在");
        }
        if (!"ON_SALE".equals(row.getStatus())) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "PRODUCT_OFF_SHELF", "商品已下架");
        }
        if (!row.isCategoryEnabled()) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "PRODUCT_UNAVAILABLE", "商品暂不可售");
        }
        List<ProductSku> skus = productMapper.selectProductSkus(id);
        if (skus.isEmpty()) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "PRODUCT_UNAVAILABLE", "商品暂不可售");
        }
        int minPriceCent = row.getMinPriceCent() == null ? 0 : row.getMinPriceCent();
        boolean inStock = Boolean.TRUE.equals(row.getInStock());
        List<String> images = parseImages(row.getImagesJson(), row.getCoverUrl());
        return new ProductDetail(
                row.getId(),
                row.getCategoryId(),
                row.getCategoryName(),
                row.getName(),
                row.getDescription() == null ? "" : row.getDescription(),
                row.getCoverUrl() == null ? "" : row.getCoverUrl(),
                images,
                minPriceCent,
                inStock,
                skus);
    }

    private List<String> parseImages(String imagesJson, String coverUrl) {
        List<String> images = new ArrayList<>();
        if (imagesJson != null && !imagesJson.isBlank()) {
            try {
                List<String> parsed = OBJECT_MAPPER.readValue(imagesJson, STRING_LIST_TYPE);
                if (parsed != null) {
                    for (String image : parsed) {
                        if (image != null && !image.isBlank()) {
                            images.add(image.trim());
                        }
                    }
                }
            } catch (JsonProcessingException ignored) {
                // Invalid stored image JSON falls back to the cover image below.
            }
        }
        if (images.isEmpty() && coverUrl != null && !coverUrl.isBlank()) {
            images.add(coverUrl.trim());
        }
        return List.copyOf(images);
    }
}
