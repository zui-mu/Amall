package com.amall.orders;

import com.amall.common.BusinessException;
import com.amall.common.ValidationException;
import com.amall.orders.dto.Address;
import com.amall.orders.dto.AddressRequest;
import com.amall.orders.dto.AddressRow;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AddressService {

    private static final Pattern PHONE_PATTERN = Pattern.compile("^1[3-9]\\d{9}$");

    private final AddressMapper addressMapper;

    public AddressService(AddressMapper addressMapper) {
        this.addressMapper = addressMapper;
    }

    @Transactional(readOnly = true)
    public List<Address> list(long userId) {
        List<Address> result = new ArrayList<>();
        for (AddressRow row : addressMapper.selectByUser(userId)) {
            result.add(toView(row));
        }
        return List.copyOf(result);
    }

    @Transactional
    public Address create(long userId, AddressRequest request) {
        if (request == null) {
            throw new ValidationException("请求体不能为空");
        }
        String recipient = required(request.recipient(), "recipient", 64);
        String phone = validPhone(request.phone());
        String province = required(request.province(), "province", 64);
        String city = required(request.city(), "city", 64);
        String district = required(request.district(), "district", 64);
        String detailAddress = required(request.detailAddress(), "detailAddress", 255);
        boolean isDefault = Boolean.TRUE.equals(request.isDefault());
        if (addressMapper.countByUser(userId) == 0) {
            isDefault = true;
        }
        if (isDefault) {
            addressMapper.clearDefault(userId);
        }
        addressMapper.insert(
                userId, recipient, phone, province, city, district, detailAddress, isDefault);
        long id = addressMapper.selectLastInsertId();
        AddressRow created = addressMapper.selectByIdAndUser(id, userId);
        if (created == null) {
            throw new BusinessException(HttpStatus.INTERNAL_SERVER_ERROR, "INTERNAL_ERROR", "地址创建失败");
        }
        return toView(created);
    }

    @Transactional
    public Address update(long userId, long id, AddressRequest request) {
        if (id <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        if (request == null) {
            throw new ValidationException("请求体不能为空");
        }
        AddressRow existing = addressMapper.selectByIdAndUser(id, userId);
        if (existing == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "地址不存在");
        }
        String recipient = request.recipient() == null
                ? existing.getRecipient()
                : required(request.recipient(), "recipient", 64);
        String phone = request.phone() == null ? existing.getPhone() : validPhone(request.phone());
        String province = request.province() == null
                ? existing.getProvince()
                : required(request.province(), "province", 64);
        String city = request.city() == null ? existing.getCity() : required(request.city(), "city", 64);
        String district = request.district() == null
                ? existing.getDistrict()
                : required(request.district(), "district", 64);
        String detailAddress = request.detailAddress() == null
                ? existing.getDetailAddress()
                : required(request.detailAddress(), "detailAddress", 255);
        boolean isDefault = request.isDefault() == null ? existing.getIsDefault() : request.isDefault();
        if (isDefault) {
            addressMapper.clearDefault(userId);
        }
        addressMapper.update(
                id, userId, recipient, phone, province, city, district, detailAddress, isDefault);
        return toView(addressMapper.selectByIdAndUser(id, userId));
    }

    @Transactional
    public void delete(long userId, long id) {
        if (id <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        AddressRow existing = addressMapper.selectByIdAndUser(id, userId);
        if (existing == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "地址不存在");
        }
        addressMapper.delete(id, userId);
        if (addressMapper.countByUser(userId) > 0 && addressMapper.countDefault(userId) == 0) {
            Long firstId = addressMapper.selectFirstId(userId);
            if (firstId != null) {
                addressMapper.markDefault(firstId, userId);
            }
        }
    }

    private static String required(String value, String field, int maxLength) {
        String normalized = value == null ? "" : value.trim();
        if (normalized.isEmpty()) {
            throw new ValidationException(field + ": 不能为空");
        }
        if (normalized.length() > maxLength) {
            throw new ValidationException(field + ": 长度不能超过 " + maxLength);
        }
        return normalized;
    }

    private static String validPhone(String value) {
        String phone = value == null ? "" : value.trim();
        if (!PHONE_PATTERN.matcher(phone).matches()) {
            throw new ValidationException("phone: 请输入 11 位有效手机号码");
        }
        return phone;
    }

    private static Address toView(AddressRow row) {
        return new Address(
                row.getId(),
                row.getRecipient(),
                row.getPhone(),
                row.getProvince(),
                row.getCity(),
                row.getDistrict(),
                row.getDetailAddress(),
                row.getIsDefault());
    }
}
