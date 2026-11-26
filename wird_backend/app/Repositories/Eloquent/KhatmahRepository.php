<?php

namespace App\Repositories\Eloquent;

use App\Models\Khatmah;
use App\Repositories\Contracts\KhatmahRepositoryInterface;

class KhatmahRepository implements KhatmahRepositoryInterface
{
    public function getAllByUser(int $userId)
    {
        return Khatmah::where('user_id', $userId)
            ->orderBy('is_active', 'desc')
            ->orderBy('is_completed', 'asc')
            ->orderBy('id', 'desc')
            ->get();
    }

    public function getCurrentByUser(int $userId): ?Khatmah
    {
        return Khatmah::where('user_id', $userId)
            ->where('is_active', true)
            ->where('is_completed', false)
            ->orderBy('id', 'desc')
            ->first();
    }

    public function deactivatePreviousActive(int $userId): void
    {
        Khatmah::where('user_id', $userId)
            ->where('is_active', true)
            ->update(['is_active' => false]);
    }

    public function create(array $data): Khatmah
    {
        return Khatmah::create($data);
    }

    public function update(Khatmah $khatmah, array $data): Khatmah
    {
        $khatmah->update($data);
        return $khatmah->fresh();
    }

    public function findById(int $id): ?Khatmah
    {
        return Khatmah::find($id);
    }

    public function findByIdAndUser(int $id, int $userId): ?Khatmah
    {
        return Khatmah::where('id', $id)->where('user_id', $userId)->first();
    }

    public function delete(Khatmah $khatmah): bool
    {
        return (bool) $khatmah->delete();
    }

    public function activate(Khatmah $khatmah): Khatmah
    {
        $this->deactivatePreviousActive($khatmah->user_id);
        $khatmah->update([
            'is_active' => true,
            'is_completed' => false,
        ]);
        return $khatmah->fresh();
    }
}
