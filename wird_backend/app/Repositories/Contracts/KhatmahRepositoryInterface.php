<?php

namespace App\Repositories\Contracts;

use App\Models\Khatmah;

interface KhatmahRepositoryInterface
{
    public function getAllByUser(int $userId);
    public function getCurrentByUser(int $userId): ?Khatmah;
    public function deactivatePreviousActive(int $userId): void;
    public function create(array $data): Khatmah;
    public function update(Khatmah $khatmah, array $data): Khatmah;
    public function findById(int $id): ?Khatmah;
    public function findByIdAndUser(int $id, int $userId): ?Khatmah;
    public function delete(Khatmah $khatmah): bool;
    public function activate(Khatmah $khatmah): Khatmah;
}
