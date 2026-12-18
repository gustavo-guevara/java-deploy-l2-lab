package com.tradegw.pricing;

import java.util.Map;

/** Shared pricing library, shipped as its own jar (lib/pricing-lib.jar). */
public final class PriceEngine {
    private static final Map<String, Double> MID = Map.of(
        "AAPL", 248.10, "MSFT", 512.40, "GS", 742.85, "JPM", 301.20, "NVDA", 182.55);

    private final int spreadBps;

    public PriceEngine(int spreadBps) { this.spreadBps = spreadBps; }

    /** Returns {bid, ask} for a symbol, or null if the symbol is unknown. */
    public double[] quote(String symbol) {
        Double mid = MID.get(symbol);
        if (mid == null) return null;
        double half = mid * spreadBps / 20000.0;
        return new double[] { round(mid - half), round(mid + half) };
    }

    private static double round(double v) { return Math.round(v * 100) / 100.0; }
}
