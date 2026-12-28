import 'package:flutter/foundation.dart';
import '../datasources/quran_data_source.dart';
import '../models/quran_models.dart';

class MutashabihMatch {
  final AyahItem ayah;
  final String matchType; // 'تطابق تام' | 'تشابه في البداية' | 'تشابه في الخاتمة' | 'آية متشابهة'
  final double score;

  const MutashabihMatch({
    required this.ayah,
    required this.matchType,
    required this.score,
  });
}

/// Offline engine that indexes similar Quranic verses (متشابهات الآيات في السور)
/// across all 6,236 ayahs using normalized Arabic word n-grams and prefix/suffix matching.
class MutashabihatService extends ChangeNotifier {
  static final MutashabihatService instance = MutashabihatService._internal();
  factory MutashabihatService() => instance;
  MutashabihatService._internal();

  bool _isBuilt = false;
  bool _isBuilding = false;
  final Map<int, List<MutashabihMatch>> _matchesByAyahNumber = {};

  bool get isBuilt => _isBuilt;

  Future<void> ensureLoaded() async {
    if (_isBuilt || _isBuilding) return;
    _isBuilding = true;
    try {
      await QuranDataSource.loadQuranData();
      final entries = await QuranDataSource.ensureSearchIndexLoaded();
      final built = await compute(_buildMutashabihatIndexInIsolate, entries);
      _matchesByAyahNumber
        ..clear()
        ..addAll(built);
      _isBuilt = true;
      notifyListeners();
    } finally {
      _isBuilding = false;
    }
  }

  bool hasMutashabihat(int ayahGlobalNumber) {
    if (!_isBuilt) return false;
    final list = _matchesByAyahNumber[ayahGlobalNumber];
    return list != null && list.isNotEmpty;
  }

  int matchCountForAyah(int ayahGlobalNumber) {
    if (!_isBuilt) return 0;
    return _matchesByAyahNumber[ayahGlobalNumber]?.length ?? 0;
  }

  List<MutashabihMatch> getMatchesForAyah(int ayahGlobalNumber) {
    if (!_isBuilt) return const [];
    return _matchesByAyahNumber[ayahGlobalNumber] ?? const [];
  }
}

/// Top-level isolate worker to build Mutashabihat index off the UI thread.
Map<int, List<MutashabihMatch>> _buildMutashabihatIndexInIsolate(
  List<NormalizedAyahEntry> entries,
) {
  final Map<int, List<MutashabihMatch>> result = {};
  if (entries.isEmpty) return result;

  bool isDifferentSurah(AyahItem a, AyahItem b) {
    if (a.surahNumber != null && b.surahNumber != null) {
      return a.surahNumber != b.surahNumber;
    }
    return a.surahName.trim() != b.surahName.trim();
  }

  double wordOverlapSimilarity(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    final setA = a.toSet();
    final setB = b.toSet();
    int inter = 0;
    for (final w in setA) {
      if (setB.contains(w)) inter++;
    }
    final union = setA.length + setB.length - inter;
    return union == 0 ? 0.0 : inter / union;
  }

  final Map<String, List<int>> exactTextMap = {};
  final Map<String, List<int>> prefix4Map = {};
  final Map<String, List<int>> suffix4Map = {};
  final Map<String, List<int>> ngram4Map = {};

  for (int i = 0; i < entries.length; i++) {
    final words = entries[i].words;
    if (words.length < 3) continue;

    final fullKey = words.join(' ');
    exactTextMap.putIfAbsent(fullKey, () => []).add(i);

    if (words.length >= 4) {
      final pre = '${words[0]} ${words[1]} ${words[2]} ${words[3]}';
      prefix4Map.putIfAbsent(pre, () => []).add(i);

      final len = words.length;
      final suf = '${words[len - 4]} ${words[len - 3]} ${words[len - 2]} ${words[len - 1]}';
      suffix4Map.putIfAbsent(suf, () => []).add(i);

      // Sliding 4-word n-grams (skip overly generic phrases occurring > 18 times)
      for (int k = 0; k <= len - 4; k++) {
        final gram = '${words[k]} ${words[k + 1]} ${words[k + 2]} ${words[k + 3]}';
        final bucket = ngram4Map.putIfAbsent(gram, () => []);
        if (bucket.length <= 20) {
          bucket.add(i);
        }
      }
    }
  }

  for (int i = 0; i < entries.length; i++) {
    final entry = entries[i];
    final words = entry.words;
    if (words.length < 3) continue;

    final Map<int, ({String type, double score})> candidateScores = {};
    final fullKey = words.join(' ');

    // 1. Exact verse match (strongest)
    final exactList = exactTextMap[fullKey];
    if (exactList != null && exactList.length > 1 && exactList.length <= 35) {
      for (final j in exactList) {
        if (j == i) continue;
        candidateScores[j] = (type: 'تطابق تام', score: 1.0);
      }
    }

    if (words.length >= 4) {
      final len = words.length;
      final pre = '${words[0]} ${words[1]} ${words[2]} ${words[3]}';
      final suf = '${words[len - 4]} ${words[len - 3]} ${words[len - 2]} ${words[len - 1]}';

      // 2. Shared 4-word opening (تشابه في البداية)
      final preList = prefix4Map[pre];
      if (preList != null && preList.length > 1 && preList.length <= 18) {
        for (final j in preList) {
          if (j == i || candidateScores.containsKey(j)) continue;
          final sim = wordOverlapSimilarity(words, entries[j].words);
          if (sim >= 0.30 || isDifferentSurah(entry.ayah, entries[j].ayah)) {
            candidateScores[j] = (type: 'تشابه في البداية', score: 0.78 + sim * 0.2);
          }
        }
      }

      // 3. Shared 4-word ending (تشابه في الخاتمة)
      final sufList = suffix4Map[suf];
      if (sufList != null && sufList.length > 1 && sufList.length <= 15) {
        for (final j in sufList) {
          if (j == i || candidateScores.containsKey(j)) continue;
          final sim = wordOverlapSimilarity(words, entries[j].words);
          if (sim >= 0.38) {
            candidateScores[j] = (type: 'تشابه في الخاتمة', score: 0.72 + sim * 0.2);
          }
        }
      }

      // 4. Shared internal 4-word phrase with strong similarity
      final Set<int> ngramCandidates = {};
      for (int k = 0; k <= len - 4; k++) {
        final gram = '${words[k]} ${words[k + 1]} ${words[k + 2]} ${words[k + 3]}';
        final bucket = ngram4Map[gram];
        if (bucket != null && bucket.length > 1 && bucket.length <= 14) {
          for (final j in bucket) {
            if (j != i && !candidateScores.containsKey(j)) {
              ngramCandidates.add(j);
            }
          }
        }
      }

      for (final j in ngramCandidates) {
        final sim = wordOverlapSimilarity(words, entries[j].words);
        if (sim >= 0.48) {
          candidateScores[j] = (type: 'آية متشابهة', score: 0.55 + sim * 0.35);
        }
      }
    }

    if (candidateScores.isEmpty) continue;

    final matches = candidateScores.entries.map((e) {
      final other = entries[e.key].ayah;
      final diffSurahBonus = isDifferentSurah(entry.ayah, other) ? 0.08 : 0.0;
      return MutashabihMatch(
        ayah: other,
        matchType: e.value.type,
        score: (e.value.score + diffSurahBonus).clamp(0.0, 1.1),
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.score.compareTo(a.score);
        if (cmp != 0) return cmp;
        return a.ayah.page.compareTo(b.ayah.page);
      });

    result[entry.ayah.number] = matches.take(8).toList();
  }

  return result;
}
