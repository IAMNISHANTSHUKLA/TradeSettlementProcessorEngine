package com.ubs.tradesettlement.domain.enums;

public enum OutboxStatus {
    PENDING("PENDING"),
    PROCESSING("PROCESSING"),
    SENT("SENT"),
    FAILED("FAILED");

    private final String code;

    OutboxStatus(String code) {
        this.code = code;
    }

    public String getCode() {
        return code;
    }

    public static OutboxStatus fromCode(String code) {
        for (OutboxStatus status : values()) {
            if (status.code.equals(code)) {
                return status;
            }
        }
        throw new IllegalArgumentException("Unknown outbox status: " + code);
    }
}
