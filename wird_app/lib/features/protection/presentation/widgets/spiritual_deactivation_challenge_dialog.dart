import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../../quran/presentation/services/quran_audio_service.dart';

/// Thematic Quranic Passage for reflection & mindful friction
class SpiritualChallengePassage {
  final String theme;
  final IconData themeIcon;
  final Color themeColor;
  final String surahName;
  final int surahNumber;
  final String ayahRange;
  final List<AyahItem> ayahs;

  const SpiritualChallengePassage({
    required this.theme,
    required this.themeIcon,
    required this.themeColor,
    required this.surahName,
    required this.surahNumber,
    required this.ayahRange,
    required this.ayahs,
  });
}

/// Mindful & Spiritual Friction Challenge Dialog
///
/// Prevents impulsive deactivation of spiritual protection, DNS filtering,
/// deletion of temptation apps, and unblocking triggers by requiring
/// authentic Quranic reading, reflection, and live recitation by Sheikh Yasser Al-Dossari.
class SpiritualDeactivationChallengeDialog extends StatefulWidget {
  final String featureTitle;

  const SpiritualDeactivationChallengeDialog({
    super.key,
    required this.featureTitle,
  });

  /// Opens the challenge and returns true ONLY if the user completes the
  /// reflection countdown, reads the short passage, and confirms. Returns false if they retract.
  static Future<bool> verify(BuildContext context, {required String featureTitle}) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SpiritualDeactivationChallengeDialog(featureTitle: featureTitle),
    );
    return result ?? false;
  }

  @override
  State<SpiritualDeactivationChallengeDialog> createState() =>
      _SpiritualDeactivationChallengeDialogState();
}

class _SpiritualDeactivationChallengeDialogState
    extends State<SpiritualDeactivationChallengeDialog> {
  // Reflection countdown: 60 seconds (1 full minute) for mindful reflection
  static const int _totalTimerSeconds = 60;
  int _remainingSeconds = _totalTimerSeconds;
  Timer? _timer;

  final ScrollController _scrollController = ScrollController();
  bool _hasScrolledToBottom = false;

  // Curated, impactful Quranic passages covering Nafs, Day of Judgment, Desire, and Taqwa
  static const List<SpiritualChallengePassage> _passages = [
    // 1. النهي عن الهوى ومخافة مقام الرب (سورة النازعات: 37 - 41)
    SpiritualChallengePassage(
      theme: 'النهي عن الهوى والشهوات',
      themeIcon: Icons.shield_rounded,
      themeColor: Color(0xFFE53935),
      surahName: 'النازعات',
      surahNumber: 79,
      ayahRange: '٣٧ - ٤١',
      ayahs: [
        AyahItem(
          number: 5749,
          numberInSurah: 37,
          surahNumber: 79,
          surahName: 'النازعات',
          page: 584,
          juz: 30,
          text: 'فَأَمَّا مَن طَغَىٰ',
          tafsir: 'فأما من جاوز الحد في العصيان وتجرأ على محارم الله.',
        ),
        AyahItem(
          number: 5750,
          numberInSurah: 38,
          surahNumber: 79,
          surahName: 'النازعات',
          page: 584,
          juz: 30,
          text: 'وَءَاثَرَ ٱلْحَيَوٰةَ ٱلدُّنْيَا',
          tafsir: 'وفضّل شهوات الدنيا الفانية ولذاتها على نعيم الآخرة الباقي.',
        ),
        AyahItem(
          number: 5751,
          numberInSurah: 39,
          surahNumber: 79,
          surahName: 'النازعات',
          page: 584,
          juz: 30,
          text: 'فَإِنَّ ٱلْجَحِيمَ هِيَ ٱلْمَأْوَىٰ',
          tafsir: 'فإن نار جهنم المتسعرة هي مستقره ومصيره.',
        ),
        AyahItem(
          number: 5752,
          numberInSurah: 40,
          surahNumber: 79,
          surahName: 'النازعات',
          page: 584,
          juz: 30,
          text: 'وَأَمَّا مَنْ خَافَ مَقَامَ رَبِّهِۦ وَنَهَى ٱلنَّفْسَ عَنِ ٱلْهَوَىٰ',
          tafsir: 'وأما من خاف قيامه بين يدي ربه للحساب، وكفّ نفسه الأمارة عن الشهوات المحرمة.',
        ),
        AyahItem(
          number: 5753,
          numberInSurah: 41,
          surahNumber: 79,
          surahName: 'النازعات',
          page: 584,
          juz: 30,
          text: 'فَإِنَّ ٱلْجَنَّةَ هِيَ ٱلْمَأْوَىٰ',
          tafsir: 'فإن الجنة بطيب نعيمها هي مأواه وجزاؤه عند ربه.',
        ),
      ],
    ),

    // 2. مراجعة النفس ومحاسبتها (سورة الحشر: 18 - 20)
    SpiritualChallengePassage(
      theme: 'مراجعة النفس ومحاسبتها',
      themeIcon: Icons.account_balance_rounded,
      themeColor: Color(0xFFFB8C00),
      surahName: 'الحشر',
      surahNumber: 59,
      ayahRange: '١٨ - ٢٠',
      ayahs: [
        AyahItem(
          number: 5144,
          numberInSurah: 18,
          surahNumber: 59,
          surahName: 'الحشر',
          page: 548,
          juz: 28,
          text: 'يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ ٱتَّقُوا۟ ٱللَّهَ وَلْتَنظُرْ نَفْسٌ مَّا قَدَّمَتْ لِغَدٍ ۖ وَٱتَّقُوا۟ ٱللَّهَ ۚ إِنَّ ٱللَّهَ خَبِيرٌۢ بِمَا تَعْمَلُونَ',
          tafsir: 'يا معشر المؤمنين خافوا الله وراقبوه، ولتتفكر كل نفس فيما أعدته ليوم القيامة من صالح الأعمال أو سيئها.',
        ),
        AyahItem(
          number: 5145,
          numberInSurah: 19,
          surahNumber: 59,
          surahName: 'الحشر',
          page: 548,
          juz: 28,
          text: 'وَلَا تَكُونُوا۟ كَٱلَّذِينَ نَسُوا۟ ٱللَّهَ فَأَنسَىٰهُمْ أَنفُسَهُمْ ۚ أُو۟لَٰٓئِكَ هُمُ ٱلْفَٰسِقُونَ',
          tafsir: 'ولا تكونوا كالذين تركوا طاعة الله ونسوا مراقبته، فأنساهم العمل بما ينجي أنفسهم من عذابه.',
        ),
        AyahItem(
          number: 5146,
          numberInSurah: 20,
          surahNumber: 59,
          surahName: 'الحشر',
          page: 548,
          juz: 28,
          text: 'لَا يَسْتَوِىٓ أَصْحَٰبُ ٱلنَّارِ وَأَصْحَٰبُ ٱلْجَنَّةِ ۚ أَصْحَٰبُ ٱلْجَنَّةِ هُمُ ٱلْفَآئِزُونَ',
          tafsir: 'لا يستوي أهل النار المعذبون وأهل الجنة المنعمون، فأهل الجنة هم الظافرون برضوان الله.',
        ),
      ],
    ),

    // 3. يوم القيامة وكتاب الأعمال (سورة الإسراء: 13 - 15)
    SpiritualChallengePassage(
      theme: 'يوم القيامة وعرض الأعمال',
      themeIcon: Icons.menu_book_rounded,
      themeColor: Color(0xFFD4AF37),
      surahName: 'الإسراء',
      surahNumber: 17,
      ayahRange: '١٣ - ١٥',
      ayahs: [
        AyahItem(
          number: 2042,
          numberInSurah: 13,
          surahNumber: 17,
          surahName: 'الإسراء',
          page: 283,
          juz: 15,
          text: 'وَكُلَّ إِنسَٰنٍ أَلْزَمْنَٰهُ طَٰٓئِرَهُۥ فِى عُنُقِهِۦ ۖ وَنُخْرِجُ لَهُۥ يَوْمَ ٱلْقِيَٰمَةِ كِتَٰبًا يَلْقَىٰهُ مَنشُورًا',
          tafsir: 'وكل إنسان جعلنا عمله ملازماً له لا يفارقه، ونخرج له يوم القيامة كتاباً مبسوطاً يقرأ فيه كل ما أسلف.',
        ),
        AyahItem(
          number: 2043,
          numberInSurah: 14,
          surahNumber: 17,
          surahName: 'الإسراء',
          page: 283,
          juz: 15,
          text: 'ٱقْرَأْ كِتَٰبَكَ كَفَىٰ بِنَفْسِكَ ٱلْيَوْمَ عَلَيْكَ حَسِيبًا',
          tafsir: 'يقال له: اقرأ كتاب عملك بنفسك، فحسبك اليوم نفسك حاسبة عليك، فستشهد على نفسك بما فعلت.',
        ),
        AyahItem(
          number: 2044,
          numberInSurah: 15,
          surahNumber: 17,
          surahName: 'الإسراء',
          page: 283,
          juz: 15,
          text: 'مَّنِ ٱهْتَدَىٰ فَإِنَّمَا يَهْتَدِى لِنَفْسِهِۦ ۖ وَمَن ضَلَّ فَإِنَّمَا يَضِلُّ عَلَيْهَا ۚ وَلَا تَزِرُ وَازِرَةٌ وِزْرَ أُخْرَىٰ',
          tafsir: 'من استقام على طريق الحق فإنما يعود نفع هدايته على نفسه، ومن انحرف فإنما يقع شؤم ضلاله على نفسه وحدها.',
        ),
      ],
    ),

    // 4. أهوال يوم القيامة والعرض على الله (سورة الحاقة: 18 - 24)
    SpiritualChallengePassage(
      theme: 'أهوال القيامة والعرض الأكبر',
      themeIcon: Icons.visibility_rounded,
      themeColor: Color(0xFF8E24AA),
      surahName: 'الحاقة',
      surahNumber: 69,
      ayahRange: '١٨ - ٢٤',
      ayahs: [
        AyahItem(
          number: 5341,
          numberInSurah: 18,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'يَوْمَئِذٍ تُعْرَضُونَ لَا تَخْفَىٰ مِنكُمْ خَافِيَةٌ',
          tafsir: 'في ذلك اليوم العصيب تُعرضون على الله لحسابه، لا يخفى عليه شيء من أسراركم وخلواتكم.',
        ),
        AyahItem(
          number: 5342,
          numberInSurah: 19,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'فَأَمَّا مَنْ أُوتِىَ كِتَٰبَهُۥ بِيَمِينِهِۦ فَيَقُولُ هَآؤُمُ ٱقْرَءُوا۟ كِتَٰبِيَهْ',
          tafsir: 'فأما المؤمن الذي يعطى كتاب حسناته بيمينه فيفرح فرحاً عظيماً وينادي من حوله مسروراً.',
        ),
        AyahItem(
          number: 5343,
          numberInSurah: 20,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'إِنِّى ظَنَنتُ أَنِّى مُلَٰقٍ حِسَابِيَهْ',
          tafsir: 'إني أيقنت في الدنيا بأني سأقف بين يدي الله للحساب، فاستعددت له بالعمل الصالح ومخالفة الهوى.',
        ),
        AyahItem(
          number: 5344,
          numberInSurah: 21,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'فَهُوَ فِى عِيشَةٍ رَّاضِيَةٍ',
          tafsir: 'فهو في عيشة مرضية كريمة لا كدر فيها ولا زوال.',
        ),
        AyahItem(
          number: 5345,
          numberInSurah: 22,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'فِى جَنَّةٍ عَالِيَةٍ',
          tafsir: 'في جنة رفيعة المكان والدرجات.',
        ),
        AyahItem(
          number: 5346,
          numberInSurah: 23,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'قُطُوفُهَا دَانِيَةٌ',
          tafsir: 'ثمارها قريبة التناول ينالها القائم والقاعد والمضطجع.',
        ),
        AyahItem(
          number: 5347,
          numberInSurah: 24,
          surahNumber: 69,
          surahName: 'الحاقة',
          page: 567,
          juz: 29,
          text: 'كُلُوا۟ وَٱشْرَبُوا۟ هَنِيٓـًٔۢا بِمَآ أَسْلَفْتُمْ فِى ٱلْأَيَّامِ ٱلْخَالِيَةِ',
          tafsir: 'يقال لهم إكراماً: كلوا واشربوا هنيئاً سالماً من كل أذى بسبب ما قدمتم من الطاعات في أيام الدنيا.',
        ),
      ],
    ),

    // 5. مراقبة الله في الخلوات والسر (سورة ق: 16 - 19)
    SpiritualChallengePassage(
      theme: 'مراقبة الله وسره في الخلوات',
      themeIcon: Icons.remove_red_eye_rounded,
      themeColor: Color(0xFF00897B),
      surahName: 'ق',
      surahNumber: 50,
      ayahRange: '١٦ - ١٩',
      ayahs: [
        AyahItem(
          number: 4646,
          numberInSurah: 16,
          surahNumber: 50,
          surahName: 'ق',
          page: 519,
          juz: 26,
          text: 'وَلَقَدْ خَلَقْنَا ٱلْإِنسَٰنَ وَنَعْلَمُ مَا تُوَسْوِسُ بِهِۦ نَفْسُهُۥ ۖ وَنَحْنُ أَقْرَبُ إِلَيْهِ مِنْ حَبْلِ ٱلْوَرِيدِ',
          tafsir: 'ولقد خلقنا الإنسان ونعلم ما يخطر بباله وتحدثه به نفسه، ونحن أقرب إليه بعلمنا وإحاطتنا من حبل الوريد.',
        ),
        AyahItem(
          number: 4647,
          numberInSurah: 17,
          surahNumber: 50,
          surahName: 'ق',
          page: 519,
          juz: 26,
          text: 'إِذْ يَتَلَقَّى ٱلْمُتَلَقِّيَانِ عَنِ ٱلْيَمِينِ وَعَنِ ٱلشِّمَالِ قَعِيدٌ',
          tafsir: 'حين يتلقى الملكان الموكلان به كل ما يصدر عنه، أحدهما عن يمينه يكتب الحسنات والآخر عن شماله يكتب السيئات.',
        ),
        AyahItem(
          number: 4648,
          numberInSurah: 18,
          surahNumber: 50,
          surahName: 'ق',
          page: 519,
          juz: 26,
          text: 'مَّا يَلْفِظُ مِن قَوْلٍ إِلَّا لَدَيْهِ رَقِيبٌ عَتِيدٌ',
          tafsir: 'ما يتكلم الإنسان بكلمة ولا ينطق بلفظ إلا وعنده ملك رقيب حاضر يكتب قوله.',
        ),
        AyahItem(
          number: 4649,
          numberInSurah: 19,
          surahNumber: 50,
          surahName: 'ق',
          page: 519,
          juz: 26,
          text: 'وَجَآءَتْ سَكْرَةُ ٱلْمَوْتِ بِٱلْحَقِّ ۖ ذَٰلِكَ مَا كُنتَ مِنْهُ تَحِيدُ',
          tafsir: 'وجاءت شدة الموت وغمرته بالحق الذي لا مرد له، ذلك الموت الذي كنت تهرب منه وتفر.',
        ),
      ],
    ),

    // 6. خشية الله بالغيب وسر الصدور (سورة الملك: 12 - 14)
    SpiritualChallengePassage(
      theme: 'خشية الله بالغيب وسر الصدور',
      themeIcon: Icons.favorite_rounded,
      themeColor: Color(0xFF1E88E5),
      surahName: 'الملك',
      surahNumber: 67,
      ayahRange: '١٢ - ١٤',
      ayahs: [
        AyahItem(
          number: 5253,
          numberInSurah: 12,
          surahNumber: 67,
          surahName: 'الملك',
          page: 562,
          juz: 29,
          text: 'إِنَّ ٱلَّذِينَ يَخْشَوْنَ رَبَّهُم بِٱلْغَيْبِ لَهُم مَّغْفِرَةٌ وَأَجْرٌ كَبِيرٌ',
          tafsir: 'إن الذين يخافون ربهم في خلواتهم حيث لا يراهم إلا الله، لهم مغفرة لذنوبهم وثواب جزيل في جنات النعيم.',
        ),
        AyahItem(
          number: 5254,
          numberInSurah: 13,
          surahNumber: 67,
          surahName: 'الملك',
          page: 562,
          juz: 29,
          text: 'وَأَسِرُّوا۟ قَوْلَكُمْ أَوِ ٱجْهَرُوا۟ بِهِۦٓ ۖ إِنَّهُۥ عَلِيمٌۢ بِذَاتِ ٱلصُّدُورِ',
          tafsir: 'وأخفوا كلامكم أيها الناس أو أعلنوه، فإن الله محيط بكل شيء عليم بما تكنه الصدور وتضمره القلوب.',
        ),
        AyahItem(
          number: 5255,
          numberInSurah: 14,
          surahNumber: 67,
          surahName: 'الملك',
          page: 562,
          juz: 29,
          text: 'أَلَا يَعْلَمُ مَنْ خَلَقَ وَهُوَ ٱللَّطِيفُ ٱلْخَبِيرُ',
          tafsir: 'ألا يعلم الخالق جل وعلا مخلوقاته وهو الذي أوجدها؟ وهو اللطيف بعباده، الخبير بجميع أعمالهم ودقائق أمورهم.',
        ),
      ],
    ),
  ];

  late int _passageIndex;
  SpiritualChallengePassage get _currentPassage => _passages[_passageIndex];

  // Audio Playback with Sheikh Yasser Al-Dossari
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingAudio = false;
  int _currentAyahAudioIndex = 0;
  StreamSubscription? _audioCompleteSub;
  StreamSubscription? _audioStateSub;

  @override
  void initState() {
    super.initState();
    // Start with a randomized theme
    _passageIndex = DateTime.now().second % _passages.length;
    _initAudioListeners();
    _startTimer();
    _scrollController.addListener(_onScroll);

    // Auto-start playback of the selected passage & evaluate initial scroll extent
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playAyahAtIndex(0);
      _onScroll();
    });
  }

  void _initAudioListeners() {
    _audioCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      _playNextAyah();
    });

    _audioStateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlayingAudio = (state == PlayerState.playing);
        });
      }
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        t.cancel();
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    // For short passages, require scrolling near bottom or reading the full block
    if ((maxScroll <= 20 || maxScroll - currentScroll <= 30) && !_hasScrolledToBottom) {
      setState(() => _hasScrolledToBottom = true);
    }
  }

  void _switchPassage() async {
    await _stopAudio();
    final nextIdx = (_passageIndex + 1) % _passages.length;
    setState(() {
      _passageIndex = nextIdx;
      _hasScrolledToBottom = false;
      _currentAyahAudioIndex = 0;
    });
    _playAyahAtIndex(0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  // --- Audio Engine (Sheikh Yasser Al-Dossari) ---
  Future<void> _playAyahAtIndex(int index) async {
    final passage = _currentPassage;
    if (index < 0 || index >= passage.ayahs.length) {
      if (mounted) setState(() => _isPlayingAudio = false);
      return;
    }

    _currentAyahAudioIndex = index;
    final ayah = passage.ayahs[index];

    final url = QuranAudioService.getAyahAudioUrl(
      subfolder: 'Yasser_Ad-Dussary_128kbps',
      surahNumber: passage.surahNumber,
      ayahNumber: ayah.numberInSurah,
    );

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(url));
      if (mounted) {
        setState(() => _isPlayingAudio = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isPlayingAudio = false);
      }
    }
  }

  void _playNextAyah() {
    if (_currentAyahAudioIndex + 1 < _currentPassage.ayahs.length) {
      _playAyahAtIndex(_currentAyahAudioIndex + 1);
    } else {
      if (mounted) setState(() => _isPlayingAudio = false);
    }
  }

  Future<void> _toggleAudio() async {
    if (_isPlayingAudio) {
      await _audioPlayer.pause();
      if (mounted) setState(() => _isPlayingAudio = false);
    } else {
      if (_audioPlayer.state == PlayerState.paused) {
        await _audioPlayer.resume();
        if (mounted) setState(() => _isPlayingAudio = true);
      } else {
        _playAyahAtIndex(_currentAyahAudioIndex);
      }
    }
  }

  Future<void> _stopAudio() async {
    try {
      await _audioPlayer.stop();
      if (mounted) setState(() => _isPlayingAudio = false);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioCompleteSub?.cancel();
    _audioStateSub?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  String get _formattedTime {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  bool get _canDeactivate => _remainingSeconds == 0 && _hasScrolledToBottom;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final passage = _currentPassage;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Top Header Alert
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: passage.themeColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  passage.themeIcon,
                  color: passage.themeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'وقفة وتدبر ومحاسبة قبل الإلغاء',
                      style: GoogleFonts.rubik(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'أنت على وشك: ${widget.featureTitle}',
                      style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              TextButton.icon(
                onPressed: _switchPassage,
                icon: const Icon(Icons.sync_rounded, size: 16, color: AppColors.primary),
                label: Text(
                  'مقطع آخر',
                  style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 1. Timer Bar (Mindful Friction: 40s)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  _remainingSeconds == 0 ? Icons.check_circle_rounded : Icons.timer_outlined,
                  color: _remainingSeconds == 0 ? AppColors.accent : AppColors.goldBonus,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _remainingSeconds > 0
                            ? 'وقت التدبر وقراءة الآيات: $_formattedTime'
                            : 'انتهت مدة التدبر • راجع نيتك واستعذ بالله',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: 1.0 - (_remainingSeconds / _totalTimerSeconds),
                          minHeight: 4,
                          backgroundColor: Colors.grey.withValues(alpha: 0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _remainingSeconds == 0 ? AppColors.accent : AppColors.goldBonus,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 2. Sheikh Yasser Al-Dossari Audio Control Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  _isPlayingAudio ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تلاوة الشيخ ياسر الدوسري',
                        style: GoogleFonts.rubik(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _isPlayingAudio
                            ? 'تشغيل الآية ${_currentPassage.ayahs[_currentAyahAudioIndex].numberInSurah} من سورة ${passage.surahName}'
                            : 'التلاوة متوقفة • اضغط للتشغيل أو الاستماع',
                        style: GoogleFonts.rubik(fontSize: 10, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    _isPlayingAudio ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                    color: AppColors.primary,
                    size: 32,
                  ),
                  tooltip: _isPlayingAudio ? 'إيقاف التلاوة' : 'تشغيل التلاوة',
                  onPressed: _toggleAudio,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Short Thematic Quran Container
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F1E17) : const Color(0xFFF9F5EE),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: passage.themeColor.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                children: [
                  // Surah & Ayah Range Banner
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(passage.themeIcon, size: 16, color: passage.themeColor),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'سورة ${passage.surahName} [${passage.ayahRange}]',
                                style: GoogleFonts.amiri(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.accent : AppColors.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: passage.themeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          passage.theme,
                          style: GoogleFonts.rubik(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: passage.themeColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 14),

                  // Verses Text
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Bismillah (except for Surah 9)
                          if (passage.surahNumber != 9) ...[
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                                  style: GoogleFonts.amiri(
                                    fontSize: 16,
                                    color: isDark ? Colors.white70 : AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ],

                          // Rich Quranic Flow
                          RichText(
                            textAlign: TextAlign.justify,
                            textDirection: TextDirection.rtl,
                            text: TextSpan(
                              children: passage.ayahs.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final ayah = entry.value;
                                final isPlaying = idx == _currentAyahAudioIndex;

                                return TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${ayah.text} ',
                                      style: GoogleFonts.amiri(
                                        fontSize: 18.5,
                                        height: 2.1,
                                        fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
                                        backgroundColor: isPlaying
                                            ? AppColors.goldBonus.withValues(alpha: 0.24)
                                            : Colors.transparent,
                                        color: isDark ? Colors.white : const Color(0xFF1B2E24),
                                      ),
                                    ),
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: GestureDetector(
                                        onTap: () => _playAyahAtIndex(idx),
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(horizontal: 4),
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isPlaying
                                                ? AppColors.goldBonus
                                                : AppColors.primary.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(10),
                                            border: isPlaying
                                                ? Border.all(color: Colors.amber.shade700, width: 1)
                                                : null,
                                          ),
                                          child: Text(
                                            '${ayah.numberInSurah}',
                                            style: GoogleFonts.rubik(
                                              fontSize: 11,
                                              color: isPlaying ? Colors.black : AppColors.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),

                          const SizedBox(height: 16),
                          const Divider(height: 1),
                          const SizedBox(height: 10),

                          // Short reflection advice
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.2)
                                  : Colors.white.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.lightbulb_outline_rounded, size: 16, color: AppColors.goldBonus),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'تذكرة: الشهوة العاجلة يعقبها ندم طويل، وحرمان النفس لله يعقبه لذة الإيمان وعوض الرحمن في الجنة.',
                                    style: GoogleFonts.rubik(
                                      fontSize: 11,
                                      color: isDark ? Colors.white70 : Colors.black87,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 1. Primary Action: Retract & Stay Protected (Green / Encouraging)
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () async {
                await _stopAudio();
                if (!context.mounted) return;
                Navigator.of(context).pop(false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ثبتك الله وحفظك.. درع الحماية مستمر في حمايتك ومنع الفتن عنك.'),
                    backgroundColor: AppColors.primary,
                    duration: Duration(seconds: 3),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.shield_rounded, size: 18),
              label: Text(
                'تراجعت واستعذت بالله من الشيطان',
                style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // 2. Secondary Action: Confirm Deactivation (Locked until conditions met)
          SizedBox(
            height: 44,
            child: TextButton(
              onPressed: _canDeactivate ? () => _confirmFinalDeactivation(context) : null,
              style: TextButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                disabledForegroundColor: Colors.grey.withValues(alpha: 0.6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                _canDeactivate
                    ? 'تأكيد الحذف أو الإلغاء (أتحمل المسؤولية)'
                    : (_remainingSeconds > 0
                        ? 'يرجى قراءة الآيات وتدبرها (متبقي $_formattedTime)'
                        : 'مرّر للأسفل لإتمام قراءة الآيات بالكامل'),
                style: GoogleFonts.rubik(
                  fontSize: 12.5,
                  fontWeight: _canDeactivate ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmFinalDeactivation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          'تأكيد نهائي',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Text(
          'هل أنت متأكد من رغبتك في إتمام "${widget.featureTitle}"؟ قد يؤدي ذلك إلى فتح باب من أبواب الفتن التي حصّنت نفسك منها.',
          style: GoogleFonts.rubik(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'إلغاء وإبقاء الحماية',
              style: GoogleFonts.rubik(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _stopAudio();
              if (!dialogCtx.mounted) return;
              Navigator.pop(dialogCtx); // pop dialog
              if (!context.mounted) return;
              Navigator.of(context).pop(true); // return true from sheet
            },
            child: Text(
              'نعم، تأكيد الإجراء',
              style: GoogleFonts.rubik(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
