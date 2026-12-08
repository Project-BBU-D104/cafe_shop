<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        DB::table('shops')->orderBy('id')->each(function (object $shop): void {
            DB::transaction(function () use ($shop): void {
                DB::table('shops')->where('id', $shop->id)->lockForUpdate()->first();

                $orders = DB::table('orders')
                    ->where('shop_id', $shop->id)
                    ->where('order_number', 'like', 'BB-%')
                    ->orderBy('created_at')
                    ->orderBy('id')
                    ->get();

                foreach ($orders as $order) {
                    $date = Carbon::parse($order->created_at, config('app.timezone'))
                        ->setTimezone($shop->timezone ?: config('app.timezone'));
                    $prefix = 'O-'.$date->format('Ymd').'-';
                    $lastNumber = DB::table('orders')
                        ->where('shop_id', $shop->id)
                        ->where('order_number', 'like', $prefix.'%')
                        ->orderByRaw('LENGTH(order_number) DESC')
                        ->orderByDesc('order_number')
                        ->lockForUpdate()
                        ->value('order_number');
                    $sequence = $lastNumber === null ? 1 : ((int) substr($lastNumber, strlen($prefix))) + 1;
                    $number = $prefix.str_pad((string) $sequence, 3, '0', STR_PAD_LEFT);

                    DB::table('orders')->where('id', $order->id)->update(['order_number' => $number]);
                    DB::table('inventory_movements')
                        ->where('shop_id', $shop->id)
                        ->where('reference_type', 'order')
                        ->where('reference_id', $order->id)
                        ->where('notes', 'Order '.$order->order_number)
                        ->update(['notes' => 'Order '.$number]);
                }
            });
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Historical order numbers remain normalized when rolling back code.
    }
};
