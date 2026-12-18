package com.amall.home;

import com.amall.catalog.dto.ProductSummary;
import com.amall.home.dto.BannerItem;
import com.amall.home.dto.CategoryItem;
import com.amall.home.dto.HomeSection;
import com.amall.home.dto.HomeSectionMeta;
import com.amall.home.dto.SectionProductRow;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class HomeService {

    static final List<String> HOME_SECTION_CODES = List.of("special", "hot", "bundle");

    private final HomeMapper homeMapper;

    public HomeService(HomeMapper homeMapper) {
        this.homeMapper = homeMapper;
    }

    public List<BannerItem> getBanners() {
        return homeMapper.selectEnabledBanners();
    }

    public List<CategoryItem> getCategories() {
        return homeMapper.selectEnabledCategories();
    }

    public List<HomeSection> getSections() {
        List<HomeSectionMeta> sections = homeMapper.selectEnabledHomeSections(HOME_SECTION_CODES);
        if (sections.isEmpty()) {
            return List.of();
        }
        Map<Long, List<ProductSummary>> productsBySection = new LinkedHashMap<>();
        for (HomeSectionMeta section : sections) {
            productsBySection.put(section.id(), new ArrayList<>());
        }
        List<SectionProductRow> rows = homeMapper.selectSectionProducts(HOME_SECTION_CODES);
        for (SectionProductRow row : rows) {
            List<ProductSummary> products = productsBySection.get(row.sectionId());
            if (products != null) {
                products.add(new ProductSummary(
                        row.id(),
                        row.name(),
                        row.minPriceCent(),
                        row.coverUrl(),
                        row.inStock()));
            }
        }
        return sections.stream()
                .map(section -> new HomeSection(
                        section.id(),
                        section.code(),
                        section.name(),
                        section.sortOrder(),
                        List.copyOf(productsBySection.get(section.id()))))
                .toList();
    }
}
