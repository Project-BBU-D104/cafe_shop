<?php

namespace Tests\Feature\Api\V1;

use App\Enums\UserRole;
use App\Models\Category;
use App\Models\Order;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SalesReportApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_top_products_are_available_to_every_role_without_full_report_data(): void
    {
        $this->freezeTime();
        $this->getJson('/api/v1/reports/top-products')->assertUnauthorized();
        $shop = $this->authenticate();
        for ($index = 1; $index <= 6; $index++) {
            $variant = $this->createVariant($shop, '2.50', "Product {$index}", 'Hot');
            $this->payFor([$this->line($variant, $index)]);
        }

        foreach (UserRole::cases() as $role) {
            Sanctum::actingAs($this->userWithRole($shop, $role));
            $this->getJson('/api/v1/reports/top-products')
                ->assertOk()
                ->assertJsonCount(5, 'data.best_sellers')
                ->assertJsonPath('data.best_sellers.0.product_name', 'Product 6')
                ->assertJsonPath('data.best_sellers.0.quantity', 6)
                ->assertJsonPath('data.currency', 'USD')
                ->assertJsonMissingPath('data.sales')
                ->assertJsonMissingPath('data.summary');
        }

        $otherShop = $this->createShop('OTHER');
        Sanctum::actingAs($this->userWithRole($otherShop, UserRole::Cashier));
        $this->getJson('/api/v1/reports/top-products')
            ->assertOk()
            ->assertJsonCount(0, 'data.best_sellers');
        $this->getJson('/api/v1/reports/sales')->assertForbidden();
    }

    public function test_report_reconciles_with_checkout(): void
    {
        $this->travelTo('2026-11-29 09:00:00');
        $shop = $this->authenticate();
        $latte = $this->createVariant($shop, '2.50', 'Latte', 'Hot');
        $tea = $this->createVariant($shop, '1.00', 'Tea', 'Iced');

        $first = $this->payFor([$this->line($latte, 2), $this->line($tea)], '1.00');
        $second = $this->payFor([$this->line($tea)], '1.00');

        $this->getJson('/api/v1/reports/sales')
            ->assertOk()
            ->assertJsonPath('data.from', '2026-11-29')
            ->assertJsonPath('data.to', '2026-11-29')
            ->assertJsonPath('data.currency', 'USD')
            ->assertJsonPath('data.summary.total_sales', '5.50')
            ->assertJsonPath('data.summary.paid_order_count', 2)
            ->assertJsonPath('data.summary.average_order_value', '2.75')
            ->assertJsonPath('data.best_sellers.0.product_name', 'Latte')
            ->assertJsonPath('data.best_sellers.0.quantity', 2)
            ->assertJsonPath('data.best_sellers.0.item_subtotal', '5.00')
            ->assertJsonPath('data.best_sellers.1.item_subtotal', '2.00')
            ->assertJsonPath('data.sales.0.order_id', $second->id)
            ->assertJsonPath('data.sales.0.order_number', $second->order_number)
            ->assertJsonPath('data.sales.0.amount_paid', '0.00')
            ->assertJsonCount(1, 'data.sales.0.order_items')
            ->assertJsonPath('data.sales.0.order_items.0.product_name', 'Tea')
            ->assertJsonPath('data.sales.0.order_items.0.variant_name', 'Iced')
            ->assertJsonPath('data.sales.0.order_items.0.quantity', 1)
            ->assertJsonPath('data.sales.1.order_id', $first->id)
            ->assertJsonPath('data.sales.1.order_number', $first->order_number)
            ->assertJsonPath('data.sales.1.payment_method', 'cash')
            ->assertJsonPath('data.sales.1.amount_paid', '5.50')
            ->assertJsonCount(2, 'data.sales.1.order_items')
            ->assertJsonPath('data.sales.1.order_items.0.product_name', 'Latte')
            ->assertJsonPath('data.sales.1.order_items.0.quantity', 2);
    }

    public function test_report_uses_shop_payment_day(): void
    {
        $this->travelTo(Carbon::parse('2026-11-29 12:00:00', 'Asia/Phnom_Penh'));
        $shop = $this->authenticate(UserRole::Admin, 'Asia/Phnom_Penh');
        $variant = $this->createVariant($shop, '2.50', 'Latte', 'Hot');

        // UTC instants around the shop-local midnight boundaries of Nov 29.
        $instants = [
            '2026-11-28 16:59:59', // Nov 28 23:59:59 local — before Today
            '2026-11-28 17:00:00', // Nov 29 00:00:00 local — first second of Today
            '2026-11-29 16:59:59', // Nov 29 23:59:59 local — last second of Today
            '2026-11-29 17:00:00', // Nov 30 00:00:00 local — after Today
        ];
        $numbers = [];
        foreach ($instants as $instant) {
            $order = $this->payFor([$this->line($variant)]);
            Order::whereKey($order->id)->update([
                'created_at' => '2026-11-27 08:00:00',
                'paid_at' => $instant,
            ]);
            $numbers[] = $order->order_number;
        }

        $this->getJson('/api/v1/reports/sales')
            ->assertOk()
            ->assertJsonPath('data.from', '2026-11-29')
            ->assertJsonPath('data.to', '2026-11-29')
            ->assertJsonCount(2, 'data.sales')
            ->assertJsonPath('data.sales.0.order_number', $numbers[2])
            ->assertJsonPath('data.sales.0.paid_at', '2026-11-29T23:59:59+07:00')
            ->assertJsonPath('data.sales.1.order_number', $numbers[1]);

        $this->getJson('/api/v1/reports/sales?from=2026-11-28&to=2026-11-29')
            ->assertOk()
            ->assertJsonCount(3, 'data.sales')
            ->assertJsonPath('data.sales.0.order_number', $numbers[2])
            ->assertJsonPath('data.sales.2.order_number', $numbers[0]);

        $this->getJson('/api/v1/reports/sales?from=2026-11-28')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('to');
        $this->getJson('/api/v1/reports/sales?to=2026-11-29')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('from');
        $this->getJson('/api/v1/reports/sales?from=2026-02-30&to=2026-03-01')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('from');
        $this->getJson('/api/v1/reports/sales?from=2026-11-29&to=2026-11-28')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('to');
    }

    public function test_report_is_scoped_and_role_gated(): void
    {
        $this->freezeTime();
        $this->getJson('/api/v1/reports/sales')->assertUnauthorized();

        $shop = $this->authenticate();
        $variant = $this->createVariant($shop, '2.50', 'Latte', 'Hot');

        $this->postJson('/api/v1/orders', [
            'type' => 'takeaway',
            'items' => [$this->line($variant)],
        ])->assertCreated();

        $cancelled = $this->postJson('/api/v1/orders', [
            'type' => 'takeaway',
            'items' => [$this->line($variant)],
        ])->assertCreated()->json('data.id');
        $this->postJson("/api/v1/orders/{$cancelled}/cancel")->assertOk();

        Order::create([
            'shop_id' => $this->createShop('OTHER')->id,
            'order_number' => 'BB-FOREIGN',
            'type' => 'takeaway',
            'status' => 'completed',
            'payment_status' => 'paid',
            'payment_method' => 'cash',
            'subtotal' => '9.99',
            'total_amount' => '9.99',
            'paid_at' => now(),
        ]);

        foreach ([UserRole::Owner, UserRole::Admin, UserRole::Manager] as $role) {
            Sanctum::actingAs($this->userWithRole($shop, $role));

            $this->getJson('/api/v1/reports/sales')
                ->assertOk()
                ->assertJsonPath('data.summary', [
                    'total_sales' => '0.00',
                    'paid_order_count' => 0,
                    'average_order_value' => '0.00',
                ])
                ->assertJsonCount(0, 'data.best_sellers')
                ->assertJsonCount(0, 'data.sales');
        }

        Sanctum::actingAs($this->userWithRole($shop, UserRole::Cashier));
        $this->getJson('/api/v1/reports/sales')->assertForbidden();
    }

    public function test_best_sellers_use_item_snapshots(): void
    {
        $this->freezeTime();
        $shop = $this->authenticate();
        $hot = $this->createVariant($shop, '2.50', 'Latte', 'Hot');
        $iced = $hot->product->variants()->create([
            'name' => 'Iced',
            'price' => '3.00',
            'is_default' => false,
            'is_available' => true,
        ]);
        $tea = $this->createVariant($shop, '1.00', 'Tea', 'Hot');

        $this->payFor([$this->line($hot), $this->line($iced), $this->line($tea)]);

        $hot->product->update(['name' => 'Zebra']);
        $hot->update(['name' => 'Warm']);
        $tea->delete();

        $this->getJson('/api/v1/reports/sales')
            ->assertOk()
            ->assertJsonCount(3, 'data.best_sellers')
            ->assertJsonPath('data.best_sellers.0', [
                'product_name' => 'Latte',
                'variant_name' => 'Hot',
                'quantity' => 1,
                'item_subtotal' => '2.50',
            ])
            ->assertJsonPath('data.best_sellers.1', [
                'product_name' => 'Latte',
                'variant_name' => 'Iced',
                'quantity' => 1,
                'item_subtotal' => '3.00',
            ])
            ->assertJsonPath('data.best_sellers.2', [
                'product_name' => 'Tea',
                'variant_name' => 'Hot',
                'quantity' => 1,
                'item_subtotal' => '1.00',
            ]);
    }

    private function authenticate(UserRole $role = UserRole::Admin, string $timezone = 'UTC'): Shop
    {
        $shop = $this->createShop(fake()->unique()->lexify('??????'), $timezone);

        Sanctum::actingAs($this->userWithRole($shop, $role));

        return $shop;
    }

    private function userWithRole(Shop $shop, UserRole $role): User
    {
        return User::create([
            'shop_id' => $shop->id,
            'name' => 'Shop User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'password',
            'role' => $role,
            'is_active' => true,
        ]);
    }

    private function createShop(string $code, string $timezone = 'UTC'): Shop
    {
        return Shop::create([
            'name' => 'Coffee Shop',
            'code' => $code,
            'tax_rate' => '10.00',
            'timezone' => $timezone,
        ]);
    }

    private function createVariant(Shop $shop, string $price, string $productName, string $variantName): ProductVariant
    {
        $category = Category::create(['shop_id' => $shop->id, 'name' => fake()->unique()->word()]);
        $product = Product::create([
            'shop_id' => $shop->id,
            'category_id' => $category->id,
            'name' => $productName,
        ]);

        return $product->variants()->create([
            'name' => $variantName,
            'price' => $price,
            'is_default' => true,
            'is_available' => true,
        ]);
    }

    /**
     * @return array{product_variant_id: int, quantity: int}
     */
    private function line(ProductVariant $variant, int $quantity = 1): array
    {
        return ['product_variant_id' => $variant->id, 'quantity' => $quantity];
    }

    /**
     * @param  array<int, array{product_variant_id: int, quantity: int}>  $items
     */
    private function payFor(array $items, ?string $discount = null): Order
    {
        $id = $this->postJson('/api/v1/orders', [
            'type' => 'takeaway',
            'items' => $items,
            'discount_amount' => $discount,
        ])->assertCreated()->json('data.id');

        $this->postJson("/api/v1/orders/{$id}/pay", ['method' => 'cash'])->assertCreated();

        return Order::findOrFail($id);
    }
}
