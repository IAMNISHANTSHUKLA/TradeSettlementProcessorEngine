package com.ubs.tradesettlement.domain.enums;

public enum TradeStatus {
    RECEIVED("RECEIVED", "Trade has been received"),
    VALIDATED("VALIDATED", "Trade has been validated"),
    ENRICHED("ENRICHED", "Trade has been enriched"),
    RISK_APPROVED("RISK_APPROVED", "Risk checks passed"),
    SETTLED("SETTLED", "Trade has been settled"),
    FAILED("FAILED", "Trade processing failed");

    private final String code;
    private final String description;

    TradeStatus(String code, String description) {
        this.code = code;
        this.description = description;
    }

    public String getCode() {
        return code;
    }

    public String getDescription() {
        return description;
    }

    public static boolean isValidTransition(TradeStatus from, TradeStatus to) {
        return switch (from) {
            case RECEIVED -> to == VALIDATED || to == FAILED;
            case VALIDATED -> to == ENRICHED || to == FAILED;
            case ENRICHED -> to == RISK_APPROVED || to == FAILED;
            case RISK_APPROVED -> to == SETTLED || to == FAILED;
            default -> false;
        };
    }

    public static TradeStatus fromCode(String code) {
        for (TradeStatus status : values()) {
            if (status.code.equals(code)) {
                return status;
            }
        }
        throw new IllegalArgumentException("Unknown trade status: " + code);
    }
}
