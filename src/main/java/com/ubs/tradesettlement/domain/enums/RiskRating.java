package com.ubs.tradesettlement.domain.enums;

public enum RiskRating {
    LOW("LOW", 1.0),
    MEDIUM("MEDIUM", 1.5),
    HIGH("HIGH", 2.0),
    VERY_HIGH("VERY_HIGH", 3.0);

    private final String code;
    private final double multiplier;

    RiskRating(String code, double multiplier) {
        this.code = code;
        this.multiplier = multiplier;
    }

    public String getCode() {
        return code;
    }

    public double getMultiplier() {
        return multiplier;
    }

    public static RiskRating fromCode(String code) {
        for (RiskRating rating : values()) {
            if (rating.code.equals(code)) {
                return rating;
            }
        }
        throw new IllegalArgumentException("Unknown risk rating: " + code);
    }
}
