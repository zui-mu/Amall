package com.amall.orders;

import com.amall.orders.dto.AddressRow;
import java.util.List;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface AddressMapper {

    @Select("SELECT id, user_id, recipient, phone, province, city, district, detail_address, is_default "
            + "FROM addresses WHERE user_id = #{userId} ORDER BY is_default DESC, id DESC")
    List<AddressRow> selectByUser(@Param("userId") long userId);

    @Select("SELECT id, user_id, recipient, phone, province, city, district, detail_address, is_default "
            + "FROM addresses WHERE id = #{id} AND user_id = #{userId}")
    AddressRow selectByIdAndUser(@Param("id") long id, @Param("userId") long userId);

    @Select("SELECT COUNT(*) FROM addresses WHERE user_id = #{userId}")
    int countByUser(@Param("userId") long userId);

    @Select("SELECT COUNT(*) FROM addresses WHERE user_id = #{userId} AND is_default = 1")
    int countDefault(@Param("userId") long userId);

    @Update("UPDATE addresses SET is_default = 0 WHERE user_id = #{userId}")
    int clearDefault(@Param("userId") long userId);

    @Insert("INSERT INTO addresses (user_id, recipient, phone, province, city, district, detail_address, is_default) "
            + "VALUES (#{userId}, #{recipient}, #{phone}, #{province}, #{city}, #{district}, #{detailAddress}, #{isDefault})")
    int insert(
            @Param("userId") long userId,
            @Param("recipient") String recipient,
            @Param("phone") String phone,
            @Param("province") String province,
            @Param("city") String city,
            @Param("district") String district,
            @Param("detailAddress") String detailAddress,
            @Param("isDefault") boolean isDefault);

    @Select("SELECT LAST_INSERT_ID()")
    long selectLastInsertId();

    @Update("UPDATE addresses SET recipient = #{recipient}, phone = #{phone}, province = #{province}, "
            + "city = #{city}, district = #{district}, detail_address = #{detailAddress}, "
            + "is_default = #{isDefault} WHERE id = #{id} AND user_id = #{userId}")
    int update(
            @Param("id") long id,
            @Param("userId") long userId,
            @Param("recipient") String recipient,
            @Param("phone") String phone,
            @Param("province") String province,
            @Param("city") String city,
            @Param("district") String district,
            @Param("detailAddress") String detailAddress,
            @Param("isDefault") boolean isDefault);

    @Update("UPDATE addresses SET is_default = 1 WHERE id = #{id} AND user_id = #{userId}")
    int markDefault(@Param("id") long id, @Param("userId") long userId);

    @Select("SELECT id FROM addresses WHERE user_id = #{userId} ORDER BY id ASC LIMIT 1")
    Long selectFirstId(@Param("userId") long userId);

    @Delete("DELETE FROM addresses WHERE id = #{id} AND user_id = #{userId}")
    int delete(@Param("id") long id, @Param("userId") long userId);
}
