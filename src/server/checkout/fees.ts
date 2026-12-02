import { pricing } from "@/config/pricing";

interface CheckoutOrganization {
  firstPublishedEventId: string | null;
  platformFeeBps: number;
  platformFeeFixedPaise: number;
  feeMode: "PASS_TO_BUYER" | "ABSORB";
}

export function checkoutFees(
  eventId: string,
  org: CheckoutOrganization,
  subtotalPaise: number,
  paidQuantity: number,
) {
  // The legacy zero/zero defaults represent the standard plan.
  const custom = org.platformFeeBps !== 0 || org.platformFeeFixedPaise !== 0;
  const bps = custom ? org.platformFeeBps : pricing.standard.percent * 100;
  const fixed = custom ? org.platformFeeFixedPaise : pricing.standard.fixedPaise;
  const platformFeePaise = eventId === org.firstPublishedEventId
    ? 0
    : Math.round(subtotalPaise * bps / 10000) + fixed * paidQuantity;
  const buyerFeePaise = org.feeMode === "PASS_TO_BUYER" ? platformFeePaise : 0;
  const totalPaise = subtotalPaise + buyerFeePaise;
  if (totalPaise > 0 && totalPaise < 100)
    throw new Error("Paid bookings must total at least ₹1.");
  return { platformFeePaise, buyerFeePaise, totalPaise };
}
