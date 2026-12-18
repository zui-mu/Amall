package com.amall.home;

import com.amall.home.dto.BannerItem;
import com.amall.home.dto.CategoryItem;
import com.amall.home.dto.HomeSectionMeta;
import com.amall.home.dto.SectionProductRow;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface HomeMapper {

    List<BannerItem> selectEnabledBanners();

    List<CategoryItem> selectEnabledCategories();

    List<HomeSectionMeta> selectEnabledHomeSections(@Param("codes") List<String> codes);

    List<SectionProductRow> selectSectionProducts(@Param("codes") List<String> codes);
}
