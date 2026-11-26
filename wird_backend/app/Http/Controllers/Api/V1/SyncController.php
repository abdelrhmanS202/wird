<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailySpiritualAudit;
use App\Models\Wird;
use App\Models\WirdLog;
use App\Services\KhatmahService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SyncController extends Controller
{
    public function __construct(
        protected KhatmahService $khatmahService
    ) {}

    /**
     * Comprehensive Offline-First Sync Endpoint.
     * Processes batches of reading logs, khatmah advances, and spiritual audits in an atomic transaction.
     */
    public function sync(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'created_wirds' => 'nullable|array',
            'created_wirds.*.client_id' => 'nullable',
            'created_wirds.*.title' => 'required_with:created_wirds|string|max:255',
            'created_wirds.*.type' => 'required_with:created_wirds|string|in:quran,reading,youtube,custom,hadith,sleep,adhkar,hifz',
            'created_wirds.*.schedule_type' => 'nullable|string',
            'created_wirds.*.fixed_time' => 'nullable|string',
            'created_wirds.*.prayer_name' => 'nullable|string',
            'created_wirds.*.offset_minutes' => 'nullable|integer',
            'created_wirds.*.pre_alarm_minutes' => 'nullable|integer',
            'created_wirds.*.target_units' => 'nullable|integer',
            'created_wirds.*.unit_label' => 'nullable|string|max:50',
            'created_wirds.*.frequency' => 'nullable|string',
            'created_wirds.*.selected_days' => 'nullable|array',
            'created_wirds.*.duration_plan' => 'nullable|string',
            'created_wirds.*.media_link' => 'nullable|string|max:500',
            'created_wirds.*.current_page' => 'nullable|integer',

            'wird_logs' => 'nullable|array',
            'wird_logs.*.wird_id' => 'required_with:wird_logs',
            'wird_logs.*.from_page' => 'required_with:wird_logs|integer|min:1',
            'wird_logs.*.to_page' => 'required_with:wird_logs|integer|gte:wird_logs.*.from_page',
            'wird_logs.*.log_date' => 'nullable|date',
            'wird_logs.*.reading_mode' => 'nullable|string',
            'wird_logs.*.notes' => 'nullable|string|max:500',

            'khatmah_progress' => 'nullable|array',
            'khatmah_progress.*.from_page' => 'required_with:khatmah_progress|integer|min:1|max:604',
            'khatmah_progress.*.to_page' => 'required_with:khatmah_progress|integer|min:1|max:604|gte:khatmah_progress.*.from_page',
            'khatmah_progress.*.notes' => 'nullable|string|max:500',

            'audits' => 'nullable|array',
            'audits.*.audit_date' => 'required_with:audits|date',
            'audits.*.prayers_completed' => 'nullable|boolean',
            'audits.*.wird_completed' => 'nullable|boolean',
            'audits.*.dhikr_completed' => 'nullable|boolean',
            'audits.*.gaze_completed' => 'nullable|boolean',
            'audits.*.witr_completed' => 'nullable|boolean',
            'audits.*.wird_completion_source' => 'nullable|string|max:50',
            'audits.*.notes' => 'nullable|string|max:500',
        ]);

        $syncedCreatedWirds = 0;
        $syncedWirdLogs = 0;
        $syncedKhatmah = 0;
        $syncedAudits = 0;

        DB::transaction(function () use ($user, $validated, &$syncedCreatedWirds, &$syncedWirdLogs, &$syncedKhatmah, &$syncedAudits) {
            $today = $user->userDateString();
            $clientIdMap = [];

            // 0. Process Offline Created Wirds first
            if (!empty($validated['created_wirds'])) {
                foreach ($validated['created_wirds'] as $cw) {
                    $cleanTitle = trim($cw['title'] ?? '');
                    $cwType = $cw['type'] ?? 'custom';

                    // Check if an active wird already exists for this user with same title or core type
                    $existing = $user->wirds()
                        ->where('is_active', true)
                        ->where(function ($q) use ($cwType, $cleanTitle) {
                            $q->where('title', $cleanTitle);
                            if (in_array($cwType, ['quran', 'adhkar', 'hadith', 'sleep', 'reading'])) {
                                $q->orWhere('type', $cwType);
                            }
                        })
                        ->first();

                    if ($existing) {
                        if (!empty($cw['client_id'])) {
                            $clientIdMap[(string) $cw['client_id']] = $existing;
                        }
                        continue;
                    }

                    $newWird = $user->wirds()->create([
                        'title' => $cw['title'],
                        'type' => $cw['type'],
                        'schedule_type' => $cw['schedule_type'] ?? 'fixed_time',
                        'fixed_time' => $cw['fixed_time'] ?? '08:00',
                        'prayer_name' => $cw['prayer_name'] ?? null,
                        'offset_minutes' => $cw['offset_minutes'] ?? 0,
                        'pre_alarm_minutes' => $cw['pre_alarm_minutes'] ?? 10,
                        'target_units' => $cw['target_units'] ?? 1,
                        'unit_label' => $cw['unit_label'] ?? 'صفحة',
                        'frequency' => $cw['frequency'] ?? 'daily',
                        'selected_days' => $cw['selected_days'] ?? null,
                        'duration_plan' => $cw['duration_plan'] ?? 'lifetime',
                        'media_link' => $cw['media_link'] ?? null,
                        'current_page' => $cw['current_page'] ?? 1,
                        'pending_physical_pledge' => false,
                        'is_active' => true,
                    ]);
                    if (!empty($cw['client_id'])) {
                        $clientIdMap[(string) $cw['client_id']] = $newWird;
                    }
                    $syncedCreatedWirds++;
                }
            }

            // 1. Process Offline Wird Logs
            if (!empty($validated['wird_logs'])) {
                foreach ($validated['wird_logs'] as $wlog) {
                    $wirdId = (string) $wlog['wird_id'];
                    $wird = isset($clientIdMap[$wirdId]) ? $clientIdMap[$wirdId] : $user->wirds()->find($wlog['wird_id']);

                    // Fallback to active Quran wird if client reference was offline/desynchronized
                    if (!$wird && ($wlog['reading_mode'] ?? '') === 'in_app') {
                        $wird = $user->wirds()->where('type', 'quran')->where('is_active', true)->first();
                    }

                    if (!$wird) continue;

                    $logDate = $wlog['log_date'] ?? $today;
                    $pagesRead = max(1, $wlog['to_page'] - $wlog['from_page'] + 1);

                    // Check units read so far on that date
                    $readSoFar = WirdLog::where('user_id', $user->id)
                        ->where('wird_id', $wird->id)
                        ->where('log_date', $logDate)
                        ->sum('actual_units');

                    $newTotal = $readSoFar + $pagesRead;
                    $bonus = max(0, $newTotal - max($wird->target_units, $readSoFar));

                    WirdLog::create([
                        'user_id' => $user->id,
                        'wird_id' => $wird->id,
                        'log_date' => $logDate,
                        'from_page' => $wlog['from_page'],
                        'to_page' => $wlog['to_page'],
                        'actual_units' => $pagesRead,
                        'bonus_units' => $bonus,
                        'reading_mode' => $wlog['reading_mode'] ?? 'in_app',
                        'notes' => $wlog['notes'] ?? null,
                    ]);

                    $maxPage = ($wird->type === 'quran') ? 604 : 10000;
                    $nextPage = min($maxPage, $wlog['to_page'] + 1);
                    $wird->update([
                        'current_page' => max($wird->current_page, $nextPage),
                        'pending_physical_pledge' => false,
                    ]);

                    $syncedWirdLogs++;
                }
            }

            // 2. Process Offline Khatmah Progress
            if (!empty($validated['khatmah_progress'])) {
                $currentKhatmah = $this->khatmahService->getCurrentOrOrCreateDefault($user->id);
                foreach ($validated['khatmah_progress'] as $klog) {
                    $this->khatmahService->logProgress(
                        $currentKhatmah,
                        $klog['from_page'],
                        $klog['to_page'],
                        $klog['notes'] ?? null,
                        $user->id
                    );
                    $syncedKhatmah++;
                }
            }

            // 3. Process Offline Spiritual Audits
            if (!empty($validated['audits'])) {
                foreach ($validated['audits'] as $auditData) {
                    DailySpiritualAudit::updateOrCreate(
                        [
                            'user_id' => $user->id,
                            'audit_date' => $auditData['audit_date'],
                        ],
                        array_filter([
                            'prayers_completed' => $auditData['prayers_completed'] ?? null,
                            'wird_completed' => $auditData['wird_completed'] ?? null,
                            'dhikr_completed' => $auditData['dhikr_completed'] ?? null,
                            'gaze_completed' => $auditData['gaze_completed'] ?? null,
                            'witr_completed' => $auditData['witr_completed'] ?? null,
                            'wird_completion_source' => $auditData['wird_completion_source'] ?? null,
                            'notes' => $auditData['notes'] ?? null,
                        ], fn($val) => !is_null($val))
                    );
                    $syncedAudits++;
                }
            }
        });

        return response()->json([
            'status' => true,
            'message' => 'تمت المزامنة بنجاح وتحديث كافة البيانات غير المتصلة',
            'synced' => [
                'created_wirds' => $syncedCreatedWirds,
                'wird_logs' => $syncedWirdLogs,
                'khatmah_progress' => $syncedKhatmah,
                'audits' => $syncedAudits,
            ],
            'server_time' => now()->toIso8601String(),
        ]);
    }
}
