package com.amall.orders.dto;

public class OrderItemRow {

    private long id;
    private long orderId;
    private long productId;
    private long skuId;
    private String productName;
    private String coverUrl;
    private String specName;
    private int unitPriceCent;
    private int quantity;
    private int subtotalCent;

    public long getId() {
        return id;
    }

    public void setId(long id) {
        this.id = id;
    }

    public long getOrderId() {
        return orderId;
    }

    public void setOrderId(long orderId) {
        this.orderId = orderId;
    }

    public long getProductId() {
        return productId;
    }

    public void setProductId(long productId) {
        this.productId = productId;
    }

    public long getSkuId() {
        return skuId;
    }

    public void setSkuId(long skuId) {
        this.skuId = skuId;
    }

    public String getProductName() {
        return productName;
    }

    public void setProductName(String productName) {
        this.productName = productName;
    }

    public String getCoverUrl() {
        return coverUrl;
    }

    public void setCoverUrl(String coverUrl) {
        this.coverUrl = coverUrl;
    }

    public String getSpecName() {
        return specName;
    }

    public void setSpecName(String specName) {
        this.specName = specName;
    }

    public int getUnitPriceCent() {
        return unitPriceCent;
    }

    public void setUnitPriceCent(int unitPriceCent) {
        this.unitPriceCent = unitPriceCent;
    }

    public int getQuantity() {
        return quantity;
    }

    public void setQuantity(int quantity) {
        this.quantity = quantity;
    }

    public int getSubtotalCent() {
        return subtotalCent;
    }

    public void setSubtotalCent(int subtotalCent) {
        this.subtotalCent = subtotalCent;
    }
}
