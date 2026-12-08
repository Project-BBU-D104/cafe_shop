<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\OrderStatus;
use App\Enums\PaymentStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\SalesReportRequest;
use App\Models\Order;
use App\Models\OrderItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;

class SalesReportController extends Controller
{
    public function __invoke(SalesReportRequest $request): JsonResponse
    {
        return response()->json(['data' => $this->reportData($request)]);
    }

    public function topProducts(SalesReportRequest $request): JsonResponse
    {
        $data = $this->reportData($request);

        return response()->json(['data' => [
            'from' => $data['from'],
            'to' => $data['to'],
            'currency' => $data['currency'],
            'best_sellers' => array_slice($data['best_sellers'], 0, 5),
        ]]);
    }

    private function reportData(SalesReportRequest $request): array
    {
        $shop = $request->user()->shop;
        $timezone = $shop?->timezone ?? config('app.timezone');

        // Dates arrive in the shop's timezone; stored timestamps are UTC.
        $from = $request->validated('from') ?? now($timezone)->format('Y-m-d');
        $to = $request->validated('to') ?? $from;
        $start = Carbon::parse($from, $timezone)->startOfDay()->utc();
        $end = Carbon::parse($to, $timezone)->startOfDay()->addDay()->utc();

        $orders = Order::query()
            ->where('shop_id', $request->user()->shop_id)
            ->where('payment_status', PaymentStatus::Paid)
            ->where('status', '!=', OrderStatus::Cancelled)
            ->where('paid_at', '>=', $start)
            ->where('paid_at', '<', $end)
            ->with('items')
            ->orderByDesc('paid_at')
            ->orderByDesc('id')
            ->get();

        $total = '0.00';
        $sellers = [];
        foreach ($orders as $order) {
            $total = bcadd($total, (string) $order->total_amount, 2);

            foreach ($order->items as $item) {
                $key = json_encode([$item->product_name, $item->variant_name]);
                $sellers[$key] ??= [
                    'product_name' => $item->product_name,
                    'variant_name' => $item->variant_name,
                    'quantity' => 0,
                    'item_subtotal' => '0.00',
                ];
                $sellers[$key]['quantity'] += $item->quantity;
                $sellers[$key]['item_subtotal'] = bcadd($sellers[$key]['item_subtotal'], (string) $item->line_total, 2);
            }
        }

        $sellers = array_values($sellers);
        usort($sellers, fn (array $a, array $b): int => $b['quantity'] <=> $a['quantity']
            ?: strcmp($a['product_name'], $b['product_name'])
            ?: strcmp($a['variant_name'], $b['variant_name']));

        $count = $orders->count();

        return [
            'from' => $from,
            'to' => $to,
            'currency' => $shop?->currency ?? 'USD',
            'summary' => [
                'total_sales' => $total,
                'paid_order_count' => $count,
                // bcdiv truncates; adding half a cent first gives round-half-up.
                'average_order_value' => $count > 0 ? bcadd(bcdiv($total, (string) $count, 6), '0.005', 2) : '0.00',
            ],
            'best_sellers' => $sellers,
            'sales' => $orders->map(fn (Order $order): array => [
                'order_id' => $order->id,
                'order_number' => $order->order_number,
                'order_items' => $order->items->map(fn (OrderItem $item): array => [
                    'product_name' => $item->product_name,
                    'variant_name' => $item->variant_name,
                    'quantity' => $item->quantity,
                ])->values(),
                'paid_at' => $order->paid_at->setTimezone($timezone)->format('Y-m-d\TH:i:sP'),
                'payment_method' => $order->payment_method->value,
                'amount_paid' => (string) $order->total_amount,
            ])->values(),
        ];
    }
}
