<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\AccountPurgeService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\View\View;

class WebPagesController extends Controller
{
    public function __construct(
        private readonly AccountPurgeService $accountPurgeService
    ) {}

    public function welcome(): View
    {
        return view('welcome');
    }

    public function privacy(): View
    {
        return view('privacy');
    }

    public function terms(): View
    {
        return view('terms');
    }

    public function showDeleteAccount(): View
    {
        return view('delete-account');
    }

    public function deleteAccount(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'email' => 'required|email|max:255',
            'password' => 'required|string|max:128',
        ]);

        $email = strtolower(trim($validated['email']));
        $user = User::where('email', $email)->first();

        if (!$user || !Hash::check($validated['password'], $user->password)) {
            return back()
                ->withInput(['email' => $email])
                ->withErrors(['email' => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.']);
        }

        $this->accountPurgeService->purge($user);

        return redirect('/delete-account')->with(
            'status',
            'تم حذف حسابك وكافة البيانات والملفات المرتبطة به نهائياً من خوادمنا.'
        );
    }
}
