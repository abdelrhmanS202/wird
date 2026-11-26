<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Wird;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthAndWirdsApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_register_and_receive_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'محمد أحمد',
            'email' => 'mohamed@example.com',
            'password' => 'secret123',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonStructure(['data' => ['user', 'token']]);
    }

    public function test_user_can_login_with_google_using_mock_token(): void
    {
        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'mock_google_token',
            'name' => 'أحمد علي',
            'email' => 'ahmed.google@example.com',
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonStructure(['data' => ['user', 'token']]);
    }

    public function test_unauthenticated_cannot_access_wirds(): void
    {
        $response = $this->getJson('/api/v1/wirds');
        $response->assertStatus(401);
    }

    public function test_user_can_create_and_list_only_own_wirds(): void
    {
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();

        // Create a wird for user2 directly in DB
        Wird::create([
            'user_id' => $user2->id,
            'title' => 'ورد المستخدم الثاني الخاص جداً',
            'type' => 'quran',
            'schedule_type' => 'fixed_time',
            'fixed_time' => '10:00',
            'is_active' => true,
        ]);

        // User1 creates their own wird via API
        Sanctum::actingAs($user1);

        $createResponse = $this->postJson('/api/v1/wirds', [
            'title' => 'ورد سيرة النبي ﷺ',
            'type' => 'youtube',
            'target_units' => 1,
            'unit_label' => 'فيديو',
            'schedule_type' => 'fixed_time',
            'fixed_time' => '08:00',
        ]);

        $createResponse->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.title', 'ورد سيرة النبي ﷺ');

        // Listing wirds for User1 should only return User1's wird (count = 1, NOT 2)
        $listResponse = $this->getJson('/api/v1/wirds');
        $listResponse->assertStatus(200)
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'ورد سيرة النبي ﷺ');
    }

    public function test_user_cannot_update_or_delete_other_users_wirds(): void
    {
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();

        $wirdUser2 = Wird::create([
            'user_id' => $user2->id,
            'title' => 'ورد المستخدم الثاني',
            'type' => 'reading',
            'is_active' => true,
        ]);

        Sanctum::actingAs($user1);

        // Attempt to update user2's wird
        $updateResponse = $this->putJson("/api/v1/wirds/{$wirdUser2->id}", [
            'title' => 'محاولة اختراق التعديل',
        ]);
        $updateResponse->assertStatus(404);

        // Attempt to delete user2's wird
        $deleteResponse = $this->deleteJson("/api/v1/wirds/{$wirdUser2->id}");
        $deleteResponse->assertStatus(404);

        // Verify record still exists intact in DB
        $this->assertDatabaseHas('wirds', [
            'id' => $wirdUser2->id,
            'title' => 'ورد المستخدم الثاني',
        ]);
    }

    public function test_wird_schedule_detects_conflicts_with_circular_midnight(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // Create a wird at 23:55
        $this->postJson('/api/v1/wirds', [
            'title' => 'ورد قبل منتصف الليل',
            'type' => 'custom',
            'schedule_type' => 'fixed_time',
            'fixed_time' => '23:55',
        ])->assertStatus(201);

        // Try creating a wird at 00:05 (10 minutes later across midnight)
        $conflictResponse = $this->postJson('/api/v1/wirds', [
            'title' => 'ورد بعد منتصف الليل',
            'type' => 'custom',
            'schedule_type' => 'fixed_time',
            'fixed_time' => '00:05',
        ]);

        $conflictResponse->assertStatus(422)
            ->assertJsonPath('status', false);
    }

    public function test_wirds_are_automatically_deduplicated(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // Intentionally create duplicate wirds in DB
        Wird::create([
            'user_id' => $user->id,
            'title' => 'رياض الصالحين',
            'type' => 'hadith',
            'schedule_type' => 'fixed_time',
            'fixed_time' => '08:00',
            'is_active' => true,
        ]);
        Wird::create([
            'user_id' => $user->id,
            'title' => 'رياض الصالحين',
            'type' => 'hadith',
            'schedule_type' => 'fixed_time',
            'fixed_time' => '22:00',
            'is_active' => true,
        ]);
        Wird::create([
            'user_id' => $user->id,
            'title' => 'أذكار الصباح والمساء',
            'type' => 'adhkar',
            'schedule_type' => 'prayer_linked',
            'prayer_name' => 'الفجر',
            'is_active' => true,
        ]);
        Wird::create([
            'user_id' => $user->id,
            'title' => 'أذكار الصباح والمساء',
            'type' => 'adhkar',
            'schedule_type' => 'prayer_linked',
            'prayer_name' => 'الظهر',
            'is_active' => true,
        ]);

        $this->assertEquals(4, $user->wirds()->where('is_active', true)->count());

        // Calling index should automatically prune duplicates and return only 2 unique wirds
        $response = $this->getJson('/api/v1/wirds');
        $response->assertStatus(200)
            ->assertJsonCount(2, 'data');

        // Check that DB now only has 2 active wirds
        $this->assertEquals(2, $user->wirds()->where('is_active', true)->count());
    }

    public function test_destroy_all_wirds(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد القرآن الكريم',
            'type' => 'quran',
            'is_active' => true,
        ]);

        $response = $this->deleteJson('/api/v1/wirds');
        $response->assertStatus(200)
            ->assertJsonPath('status', true);

        $this->assertEquals(0, $user->wirds()->where('is_active', true)->count());
    }
}
