<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailySpiritualAudit;
use App\Models\DailyTasbihLog;
use App\Models\ProtectionEvent;
use App\Models\User;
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
        // Normalize numeric client_id values (from older mobile builds) to strings before validation
        if (is_array($request->input('created_wirds'))) {
            $normalizedCreated = $request->input('created_wirds');
            foreach ($normalizedCreated as $idx => $item) {
                if (is_array($item) && isset($item['client_id']) && (is_int($item['client_id']) || is_float($item['client_id']))) {
                    $normalizedCreated[$idx]['client_id'] = (string) $item['client_id'];
                }
            }
            $request->merge(['created_wirds' => $normalizedCreated]);
        }

        $validated = $request->validate([
            'created_wirds' => 'nullable|array|max:100',
            'created_wirds.*.client_id' => 'nullable|string|max:100',
            'created_wirds.*.title' => 'required_with:created_wirds|string|max:255',
            'created_wirds.*.type' => 'required_with:created_wirds|string|in:quran,reading,youtube,custom,hadith,sleep,adhkar,hifz',
            'created_wirds.*.schedule_type' => 'nullable|string|in:fixed_time,prayer_linked',
            'created_wirds.*.fixed_time' => ['nullable', 'string', 'regex:/^([01]?\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/'],
            'created_wirds.*.prayer_name' => 'nullable|string|max:50',
            'created_wirds.*.offset_minutes' => 'nullable|integer|min:-720|max:720',
            'created_wirds.*.pre_alarm_minutes' => 'nullable|integer|min:0|max:120',
            'created_wirds.*.sleep_guard_mode' => 'nullable|string|in:auto_block,notify_then_block',
            'created_wirds.*.sleep_snooze_minutes' => 'nullable|integer|min:5|max:30',
            'created_wirds.*.block_social_media' => 'nullable|boolean',
            'created_wirds.*.block_before_minutes' => 'nullable|integer|min:0|max:120',
            'created_wirds.*.alert_sound_raw' => 'nullable|string|max:80',
            'created_wirds.*.alert_ring_mode' => 'nullable|string|in:ring_loud,app_sound,silent',
            'created_wirds.*.ring_on_silent' => 'nullable|boolean',
            'created_wirds.*.boost_volume' => 'nullable|boolean',
            'created_wirds.*.custom_sound_name' => 'nullable|string|max:150',
            'created_wirds.*.target_units' => 'nullable|integer|min:1|max:10000',
            'created_wirds.*.unit_label' => 'nullable|string|max:50',
            'created_wirds.*.frequency' => 'nullable|string|in:daily,weekly,custom_days,every_other_day',
            'created_wirds.*.selected_days' => 'nullable|array|max:7',
            'created_wirds.*.selected_days.*' => 'integer|min:0|max:6',
            'created_wirds.*.duration_plan' => 'nullable|string|max:50',
            'created_wirds.*.media_link' => 'nullable|string|url:http,https|max:500',
            'created_wirds.*.current_page' => 'nullable|integer|min:1|max:10000',

            'wird_logs' => 'nullable|array|max:100',
            'wird_logs.*.wird_id' => 'required_with:wird_logs',
            'wird_logs.*.from_page' => 'required_with:wird_logs|integer|min:1|max:10000',
            'wird_logs.*.to_page' => 'required_with:wird_logs|integer|min:1|max:10000|gte:wird_logs.*.from_page',
            'wird_logs.*.log_date' => 'nullable|date',
            'wird_logs.*.reading_mode' => 'nullable|string|max:50',
            'wird_logs.*.notes' => 'nullable|string|max:500',

            'khatmah_progress' => 'nullable|array|max:100',
            'khatmah_progress.*.khatmah_id' => 'nullable|integer|min:1',
            'khatmah_progress.*.from_page' => 'required_with:khatmah_progress|integer|min:1|max:604',
            'khatmah_progress.*.to_page' => 'required_with:khatmah_progress|integer|min:1|max:604|gte:khatmah_progress.*.from_page',
            'khatmah_progress.*.log_date' => 'nullable|date',
            'khatmah_progress.*.notes' => 'nullable|string|max:500',

            'audits' => 'nullable|array|max:100',
            'audits.*.audit_date' => 'required_with:audits|date',
            'audits.*.prayers_completed' => 'nullable|boolean',
            'audits.*.sunnah_completed' => 'nullable|boolean',
            'audits.*.wird_completed' => 'nullable|boolean',
            'audits.*.dhikr_completed' => 'nullable|boolean',
            'audits.*.sabah_adhkar_completed' => 'nullable|boolean',
            'audits.*.masaa_adhkar_completed' => 'nullable|boolean',
            'audits.*.gaze_completed' => 'nullable|boolean',
            'audits.*.charity_completed' => 'nullable|boolean',
            'audits.*.family_completed' => 'nullable|boolean',
            'audits.*.witr_completed' => 'nullable|boolean',
            'audits.*.forgiveness_completed' => 'nullable|boolean',
            'audits.*.wird_completion_source' => 'nullable|string|max:50',
            'audits.*.notes' => 'nullable|string|max:500',

            'tasbih_logs' => 'nullable|array|max:100',
            'tasbih_logs.*.log_date' => 'nullable|date',
            'tasbih_logs.*.count' => 'required_with:tasbih_logs|integer|min:0|max:1000000',
            'tasbih_logs.*.target_count' => 'nullable|integer|min:1|max:100000',
            'tasbih_logs.*.source' => 'nullable|string|max:30',

            'wird_toggles' => 'nullable|array|max:100',
            'wird_toggles.*.wird_id' => 'required_with:wird_toggles',
            'wird_toggles.*.completed' => 'required_with:wird_toggles|boolean',
            'wird_toggles.*.log_date' => 'nullable|date',

            'protection_events' => 'nullable|array|max:100',
            'protection_events.*.client_event_id' => 'nullable|string|max:64',
            'protection_events.*.event_type' => 'required_with:protection_events|string|in:blocked_search,blocked_site,blocked_app,temptation_attempt',
            'protection_events.*.target' => 'nullable|string|max:255',
            'protection_events.*.category' => 'nullable|string|max:50',
            'protection_events.*.was_blocked' => 'nullable|boolean',
            'protection_events.*.event_date' => 'nullable|date',
        ]);

        // Guard against non-scalar wird_id / client_id in nested items
        foreach (($validated['wird_logs'] ?? []) as $wl) {
            if (!is_int($wl['wird_id']) && !is_string($wl['wird_id'])) {
                return response()->json(['status' => false, 'message' => 'معرّف الورد غير صالح.'], 422);
            }
        }
        foreach (($validated['wird_toggles'] ?? []) as $wt) {
            if (!is_int($wt['wird_id']) && !is_string($wt['wird_id'])) {
                return response()->json(['status' => false, 'message' => 'معرّف الورد غير صالح.'], 422);
            }
        }

        $syncedCreatedWirds = 0;
        $syncedWirdLogs = 0;
        $syncedKhatmah = 0;
        $syncedAudits = 0;
        $syncedTasbih = 0;
        $syncedWirdToggles = 0;
        $syncedProtectionEvents = 0;
        $clientIdMapResponse = [];

        DB::transaction(function () use (
            $user,
            $validated,
            &$syncedCreatedWirds,
            &$syncedWirdLogs,
            &$syncedKhatmah,
            &$syncedAudits,
            &$syncedTasbih,
            &$syncedWirdToggles,
            &$syncedProtectionEvents,
            &$clientIdMapResponse
        ) {
            $parseUserDate = static fn (?string $raw): string => $user->parseUserDate($raw);

            $clientIdMap = [];

            // Lock the user row first so concurrent sync retries serialize cleanly (prevents unique key races on Tasbih/Audit/Protection)
            User::where('id', $user->id)->lockForUpdate()->first();

            // Lock user's active wirds to prevent duplicate offline batch races
            $userWirdsById = $user->wirds()->lockForUpdate()->get()->keyBy('id');

            // 0. Process Offline Created Wirds first
            if (!empty($validated['created_wirds'])) {
                foreach ($validated['created_wirds'] as $cw) {
                    $cleanTitle = trim($cw['title'] ?? '');
                    $cwType = $cw['type'] ?? 'custom';

                    $existing = $userWirdsById->first(
                        fn ($w) => (bool) $w->is_active && $w->type === $cwType && trim((string) $w->title) === $cleanTitle
                    );

                    if ($existing) {
                        if (!empty($cw['client_id'])) {
                            $cid = (string) $cw['client_id'];
                            $clientIdMap[$cid] = $existing;
                            $clientIdMapResponse[$cid] = $existing->id;
                        }
                        continue;
                    }

                    $newWird = $user->wirds()->create([
                        'title' => $cleanTitle,
                        'type' => $cwType,
                        'schedule_type' => $cw['schedule_type'] ?? 'fixed_time',
                        'fixed_time' => $cw['fixed_time'] ?? '08:00',
                        'prayer_name' => $cw['prayer_name'] ?? null,
                        'offset_minutes' => $cw['offset_minutes'] ?? 0,
                        'pre_alarm_minutes' => $cw['pre_alarm_minutes'] ?? 10,
                        'sleep_guard_mode' => $cw['sleep_guard_mode'] ?? 'auto_block',
                        'sleep_snooze_minutes' => $cw['sleep_snooze_minutes'] ?? 10,
                        'block_social_media' => $cw['block_social_media'] ?? ($cwType === 'sleep'),
                        'block_before_minutes' => $cw['block_before_minutes'] ?? 0,
                        'alert_sound_raw' => $cw['alert_sound_raw'] ?? null,
                        'alert_ring_mode' => $cw['alert_ring_mode'] ?? 'app_sound',
                        'ring_on_silent' => $cw['ring_on_silent'] ?? false,
                        'boost_volume' => $cw['boost_volume'] ?? false,
                        'custom_sound_name' => $cw['custom_sound_name'] ?? null,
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
                    $userWirdsById->put($newWird->id, $newWird);
                    if (!empty($cw['client_id'])) {
                        $cid = (string) $cw['client_id'];
                        $clientIdMap[$cid] = $newWird;
                        $clientIdMapResponse[$cid] = $newWird->id;
                    }
                    $syncedCreatedWirds++;
                }
            }

            // 1. Process Offline Wird Logs
            if (!empty($validated['wird_logs'])) {
                foreach ($validated['wird_logs'] as $wlog) {
                    $wirdIdKey = (string) $wlog['wird_id'];
                    $wird = $clientIdMap[$wirdIdKey] ?? (is_numeric($wlog['wird_id']) ? $userWirdsById->get((int) $wlog['wird_id']) : null);
                    if (!$wird) {
                        continue;
                    }

                    $logDate = $parseUserDate($wlog['log_date'] ?? null);
                    $maxPage = ($wird->type === 'quran') ? 604 : 10000;
                    $fromPage = min($maxPage, max(1, (int) $wlog['from_page']));
                    $toPage = min($maxPage, max($fromPage, (int) $wlog['to_page']));

                    $duplicateExists = WirdLog::where('user_id', $user->id)
                        ->where('wird_id', $wird->id)
                        ->where('log_date', $logDate)
                        ->where('from_page', $fromPage)
                        ->where('to_page', $toPage)
                        ->exists();
                    if ($duplicateExists) {
                        continue;
                    }

                    $pagesRead = max(1, $toPage - $fromPage + 1);
                    $readSoFar = (int) WirdLog::where('user_id', $user->id)
                        ->where('wird_id', $wird->id)
                        ->where('log_date', $logDate)
                        ->sum('actual_units');

                    $newTotal = $readSoFar + $pagesRead;
                    $bonus = max(0, $newTotal - max($wird->target_units, $readSoFar));

                    WirdLog::create([
                        'user_id' => $user->id,
                        'wird_id' => $wird->id,
                        'log_date' => $logDate,
                        'from_page' => $fromPage,
                        'to_page' => $toPage,
                        'actual_units' => $pagesRead,
                        'bonus_units' => $bonus,
                        'reading_mode' => $wlog['reading_mode'] ?? 'in_app',
                        'notes' => $wlog['notes'] ?? null,
                    ]);

                    $nextPage = min($maxPage, $toPage + 1);
                    $wird->update([
                        'current_page' => max((int) $wird->current_page, $nextPage),
                        'pending_physical_pledge' => false,
                    ]);

                    $syncedWirdLogs++;
                }
            }

            // 2. Process Offline Khatmah Progress (preserves original offline log_date & optional khatmah_id)
            if (!empty($validated['khatmah_progress'])) {
                $defaultKhatmah = null;
                foreach ($validated['khatmah_progress'] as $klog) {
                    $targetKhatmah = null;
                    if (!empty($klog['khatmah_id'])) {
                        $targetKhatmah = $user->khatmahs()->find((int) $klog['khatmah_id']);
                    }
                    if (!$targetKhatmah) {
                        $defaultKhatmah ??= $this->khatmahService->getCurrentOrCreateDefault($user->id);
                        $targetKhatmah = $defaultKhatmah;
                    }
                    $targetKhatmah->refresh();
                    if ($targetKhatmah->is_completed) {
                        continue;
                    }

                    $kDate = $parseUserDate($klog['log_date'] ?? null);
                    $duplicateKhatmahLog = WirdLog::where('user_id', $user->id)
                        ->where('khatmah_id', $targetKhatmah->id)
                        ->where('log_date', $kDate)
                        ->where('from_page', $klog['from_page'])
                        ->where('to_page', $klog['to_page'])
                        ->exists();
                    if ($duplicateKhatmahLog) {
                        continue;
                    }
                    $result = $this->khatmahService->logProgress(
                        $targetKhatmah,
                        $klog['from_page'],
                        $klog['to_page'],
                        $klog['notes'] ?? null,
                        $user->id,
                        false,
                        $kDate
                    );
                    if (empty($result['error'])) {
                        $syncedKhatmah++;
                    }
                }
            }

            // 3. Process Offline Spiritual Audits (all 9 questions + manual_unchecked preservation)
            if (!empty($validated['audits'])) {
                foreach ($validated['audits'] as $auditData) {
                    $auditDate = $parseUserDate($auditData['audit_date']);
                    $sabahDone = $auditData['sabah_adhkar_completed'] ?? null;
                    $masaaDone = $auditData['masaa_adhkar_completed'] ?? null;
                    $dhikrDone = $auditData['dhikr_completed'] ?? null;
                    if ($sabahDone === true || $masaaDone === true) {
                        $dhikrDone = true;
                    }

                    $wirdSource = $auditData['wird_completion_source'] ?? null;
                    if (($auditData['wird_completed'] ?? null) === false && $wirdSource === null) {
                        $wirdSource = 'manual_unchecked';
                    }

                    DailySpiritualAudit::updateOrCreate(
                        [
                            'user_id' => $user->id,
                            'audit_date' => $auditDate,
                        ],
                        array_filter([
                            'prayers_completed' => $auditData['prayers_completed'] ?? null,
                            'sunnah_completed' => $auditData['sunnah_completed'] ?? null,
                            'wird_completed' => $auditData['wird_completed'] ?? null,
                            'dhikr_completed' => $dhikrDone,
                            'sabah_adhkar_completed' => $sabahDone,
                            'masaa_adhkar_completed' => $masaaDone,
                            'gaze_completed' => $auditData['gaze_completed'] ?? null,
                            'charity_completed' => $auditData['charity_completed'] ?? null,
                            'family_completed' => $auditData['family_completed'] ?? null,
                            'witr_completed' => $auditData['witr_completed'] ?? null,
                            'forgiveness_completed' => $auditData['forgiveness_completed'] ?? null,
                            'wird_completion_source' => $wirdSource,
                            'notes' => $auditData['notes'] ?? null,
                        ], fn($val) => !is_null($val))
                    );
                    $syncedAudits++;
                }
            }

            // 4. Process Offline Tasbih Logs (locks row & preserves user's saved target_count)
            if (!empty($validated['tasbih_logs'])) {
                foreach ($validated['tasbih_logs'] as $tlog) {
                    $logDate = $parseUserDate($tlog['log_date'] ?? null);
                    $incoming = (int) $tlog['count'];

                    $record = DailyTasbihLog::where('user_id', $user->id)
                        ->where('log_date', $logDate)
                        ->lockForUpdate()
                        ->first();

                    if (!$record) {
                        $record = new DailyTasbihLog([
                            'user_id' => $user->id,
                            'log_date' => $logDate,
                            'count' => 0,
                            'target_count' => (int) ($tlog['target_count'] ?? 500),
                            'source' => $tlog['source'] ?? 'widget',
                            'milestone_500_reached' => false,
                        ]);
                    }

                    $target = isset($tlog['target_count'])
                        ? (int) $tlog['target_count']
                        : (int) ($record->target_count ?: 500);
                    $newCount = max((int) ($record->count ?? 0), $incoming);
                    $record->count = $newCount;
                    $record->target_count = $target;
                    $record->source = $tlog['source'] ?? ($record->source ?: 'widget');
                    $record->milestone_500_reached = (bool) $record->milestone_500_reached || ($newCount >= $target);
                    $record->save();

                    if ($newCount >= 33) {
                        DailySpiritualAudit::updateOrCreate(
                            ['user_id' => $user->id, 'audit_date' => $logDate],
                            ['dhikr_completed' => true]
                        );
                    }
                    $syncedTasbih++;
                }
            }

            // 5. Process Offline Wird Toggles (resolves clientIdMap and avoids overwriting detailed logs)
            if (!empty($validated['wird_toggles'])) {
                foreach ($validated['wird_toggles'] as $wt) {
                    $wirdIdKey = (string) $wt['wird_id'];
                    $wird = $clientIdMap[$wirdIdKey] ?? (is_numeric($wt['wird_id']) ? $userWirdsById->get((int) $wt['wird_id']) : null);
                    if (!$wird) {
                        continue;
                    }

                    $logDate = $parseUserDate($wt['log_date'] ?? null);
                    $wantCompleted = (bool) $wt['completed'];

                    $existingLog = WirdLog::where('user_id', $user->id)
                        ->where('wird_id', $wird->id)
                        ->where('log_date', $logDate)
                        ->first();

                    if ($wantCompleted && !$existingLog) {
                        $isPageWird = in_array($wird->type, ['quran', 'reading'], true);
                        $maxPage = ($wird->type === 'quran') ? 604 : 10000;
                        $fromPage = $isPageWird ? min($maxPage, max(1, (int) $wird->current_page)) : null;
                        $toPage = $isPageWird ? min($maxPage, $fromPage + max(0, (int) $wird->target_units - 1)) : null;

                        WirdLog::create([
                            'user_id' => $user->id,
                            'wird_id' => $wird->id,
                            'log_date' => $logDate,
                            'from_page' => $fromPage,
                            'to_page' => $toPage,
                            'actual_units' => $isPageWird ? max(1, $toPage - $fromPage + 1) : max(1, (int) $wird->target_units),
                            'bonus_units' => 0,
                            'reading_mode' => 'widget',
                            'notes' => 'تم الإتمام من ودجت الشاشة الرئيسية',
                        ]);
                        if ($isPageWird && $toPage !== null) {
                            $resolvedPage = ($wird->type === 'quran' && $toPage >= 604)
                                ? 1
                                : max((int) $wird->current_page, min($maxPage, $toPage + 1));
                            $wird->update(['current_page' => $resolvedPage]);
                        }
                        $syncedWirdToggles++;
                    } elseif (!$wantCompleted && $existingLog) {
                        WirdLog::where('user_id', $user->id)
                            ->where('wird_id', $wird->id)
                            ->where('log_date', $logDate)
                            ->delete();
                        $syncedWirdToggles++;
                    }
                }
            }

            // 6. Process Offline Protection / Search Events (idempotent via client_event_id + bulk insert)
            if (!empty($validated['protection_events'])) {
                $incomingEventIds = collect($validated['protection_events'])
                    ->pluck('client_event_id')
                    ->filter()
                    ->unique()
                    ->values()
                    ->all();

                $existingEventIds = !empty($incomingEventIds)
                    ? ProtectionEvent::where('user_id', $user->id)
                        ->whereIn('client_event_id', $incomingEventIds)
                        ->pluck('client_event_id')
                        ->flip()
                        ->all()
                    : [];

                $rowsToInsert = [];
                $nowTs = now();
                foreach ($validated['protection_events'] as $pe) {
                    $eventId = !empty($pe['client_event_id']) ? (string) $pe['client_event_id'] : null;
                    if ($eventId !== null && isset($existingEventIds[$eventId])) {
                        continue;
                    }
                    if ($eventId !== null) {
                        $existingEventIds[$eventId] = true;
                    }

                    $rowsToInsert[] = [
                        'user_id' => $user->id,
                        'client_event_id' => $eventId,
                        'event_date' => $parseUserDate($pe['event_date'] ?? null),
                        'event_type' => $pe['event_type'],
                        'target' => $pe['target'] ?? null,
                        'category' => $pe['category'] ?? 'research_site',
                        'was_blocked' => (bool) ($pe['was_blocked'] ?? true),
                        'created_at' => $nowTs,
                        'updated_at' => $nowTs,
                    ];
                }

                if (!empty($rowsToInsert)) {
                    $inserted = ProtectionEvent::insertOrIgnore($rowsToInsert);
                    $syncedProtectionEvents = is_int($inserted) ? $inserted : count($rowsToInsert);
                }
            }
        });

        AnalyticsController::forgetUserCache($user->id);

        return response()->json([
            'status' => true,
            'message' => 'تمت المزامنة بنجاح وتحديث كافة البيانات غير المتصلة',
            'synced' => [
                'created_wirds' => $syncedCreatedWirds,
                'wird_logs' => $syncedWirdLogs,
                'khatmah_progress' => $syncedKhatmah,
                'audits' => $syncedAudits,
                'tasbih_logs' => $syncedTasbih,
                'wird_toggles' => $syncedWirdToggles,
                'protection_events' => $syncedProtectionEvents,
            ],
            'client_id_map' => $clientIdMapResponse,
            'server_time' => now()->toIso8601String(),
        ]);
    }
}
