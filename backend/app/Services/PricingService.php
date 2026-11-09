<?php

namespace App\Services;

use App\Models\Product;
use App\Models\Promo;
use Carbon\Carbon;
use Illuminate\Support\Collection;

class PricingService
{
    /**
     * Hitung harga dan diskon untuk kumpulan item barang.
     *
     * @param array<int, array{product_id: int, qty: int}> $items
     * @param Carbon $now
     * @param int $businessId
     * @param Collection<int, Product> $productsById
     * @return array{
     *     items: array<int, array{
     *         product: Product,
     *         qty: int,
     *         price: int,
     *         subtotal: int,
     *         discount: int,
     *         promo_id: ?int
     *     }>,
     *     subtotal: int,
     *     product_discount_total: int,
     *     transaction_promo_id: ?int,
     *     transaction_discount: int,
     *     discount_total: int,
     *     total: int
     * }
     */
    public function price(array $items, Carbon $now, int $businessId, Collection $productsById): array
    {
        // 1. Ambil promo aktif milik bisnis ini
        $activePromos = Promo::where('business_id', $businessId)
            ->where('is_active', true)
            ->where(function ($q) use ($now) {
                $q->whereNull('starts_at')->orWhere('starts_at', '<=', $now);
            })
            ->where(function ($q) use ($now) {
                $q->whereNull('ends_at')->orWhere('ends_at', '>=', $now);
            })
            ->get();

        $productPromos = $activePromos->where('scope', 'product')->groupBy('product_id');
        $transactionPromos = $activePromos->where('scope', 'transaction');

        $lineItems = [];
        $subtotal = 0;
        $productDiscountTotal = 0;

        foreach ($items as $item) {
            $productId = $item['product_id'];
            $qty = $item['qty'];
            /** @var Product $product */
            $product = $productsById->get($productId);

            $price = (int) $product->sell_price;
            $lineSubtotal = $price * $qty;
            $subtotal += $lineSubtotal;

            // Cari promo produk terbaik
            $bestDiscount = 0;
            $bestPromoId = null;

            if ($productPromos->has($productId)) {
                $available = $productPromos->get($productId);
                foreach ($available as $promo) {
                    if ($promo->min_purchase > $lineSubtotal) {
                        continue;
                    }

                    if ($promo->type === 'percent') {
                        $discountAmount = (int) floor($lineSubtotal * $promo->value / 100);
                    } else { // nominal
                        $discountAmount = min($promo->value, $price) * $qty;
                    }

                    if ($discountAmount > $bestDiscount) {
                        $bestDiscount = $discountAmount;
                        $bestPromoId = $promo->id;
                    } elseif ($discountAmount === $bestDiscount && $discountAmount > 0) {
                        // Seri: id terkecil
                        if ($bestPromoId === null || $promo->id < $bestPromoId) {
                            $bestPromoId = $promo->id;
                        }
                    }
                }
            }

            $lineItems[] = [
                'product'  => $product,
                'qty'      => $qty,
                'price'    => $price,
                'subtotal' => $lineSubtotal,
                'discount' => $bestDiscount,
                'promo_id' => $bestPromoId,
            ];

            $productDiscountTotal += $bestDiscount;
        }

        // 2. Diskon transaksi
        $basis = $subtotal - $productDiscountTotal;
        $bestTxDiscount = 0;
        $bestTxPromoId = null;

        foreach ($transactionPromos as $txPromo) {
            // Syarat min_purchase <= subtotal SEBELUM diskon
            if ($txPromo->min_purchase > $subtotal) {
                continue;
            }

            if ($txPromo->type === 'percent') {
                $txDiscount = (int) floor($basis * $txPromo->value / 100);
            } else { // nominal
                $txDiscount = min($txPromo->value, $basis);
            }

            if ($txDiscount > $bestTxDiscount) {
                $bestTxDiscount = $txDiscount;
                $bestTxPromoId = $txPromo->id;
            } elseif ($txDiscount === $bestTxDiscount && $txDiscount > 0) {
                // Seri: id terkecil
                if ($bestTxPromoId === null || $txPromo->id < $bestTxPromoId) {
                    $bestTxPromoId = $txPromo->id;
                }
            }
        }

        $discountTotal = $productDiscountTotal + $bestTxDiscount;
        $total = max(0, $subtotal - $discountTotal);

        return [
            'items'                  => $lineItems,
            'subtotal'               => $subtotal,
            'product_discount_total' => $productDiscountTotal,
            'transaction_promo_id'   => $bestTxPromoId,
            'transaction_discount'   => $bestTxDiscount,
            'discount_total'         => $discountTotal,
            'total'                  => $total,
        ];
    }
}
