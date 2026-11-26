<?php

namespace Tests\Feature;

use Tests\TestCase;

class WebViewsTest extends TestCase
{
    public function test_landing_page_loads_successfully(): void
    {
        $response = $this->get('/');
        $response->assertStatus(200);
        $response->assertSee('تطبيق وِرد');
    }

    public function test_privacy_policy_page_loads_successfully(): void
    {
        $response = $this->get('/privacy');
        $response->assertStatus(200);
        $response->assertSee('سياسة الخصوصية');
    }

    public function test_terms_page_loads_successfully(): void
    {
        $response = $this->get('/terms');
        $response->assertStatus(200);
        $response->assertSee('الشروط والأحكام');
    }

    public function test_delete_account_page_loads_successfully(): void
    {
        $response = $this->get('/delete-account');
        $response->assertStatus(200);
        $response->assertSee('حذف الحساب');
    }
}
