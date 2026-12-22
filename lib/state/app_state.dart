import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import '../models/portal.dart';
import '../models/production_models.dart';
import '../models/tone.dart';
import '../services/mastery_engine.dart';
import '../services/supabase_service.dart';

/// Production application state backed by live Supabase Auth, Postgres,
/// Realtime WebSockets, and Edge Functions. Zero local mock data in production.
class AppState extends ChangeNotifier {
  AppState({this.prefs, this.testMode = false}) {
    _restorePrefs();
    if (!testMode && SupabaseService.isInitialized) {
      _authSub = SupabaseService.authStateChanges.listen((event) {
        if (event.session != null) {
          unawaited(syncFromSupabase());
        } else if (event.event == AuthChangeEvent.signedOut) {
          _clearUserSession();
        }
      });
      if (SupabaseService.currentSession != null) {
        unawaited(syncFromSupabase());
      } else {
        isAuthenticated = false;
        isHydrating = false;
      }
    } else {
      // Isolated test mode (no live Supabase client initialized)
      isAuthenticated = true;
      onboarded = true;
      isHydrating = false;
    }
  }

  final SharedPreferences? prefs;
  final bool testMode;
  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _liveChannel;
  Timer? _clubsRefreshDebounce;
  Timer? _profileRefreshDebounce;

  // ------------------------------------------------------------------ auth
  bool isAuthenticated = false;
  bool isHydrating = true;
  bool onboarded = false;
  String? authError;

  // ------------------------------------------------------------------ user
  Person user = const Person(
    id: '',
    name: 'Clubes Member',
    role: UserRole.student,
  );
  UserRole role = UserRole.student;
  bool isParentView = false;
  bool isMentorWorkspace = false;
  bool guardianApproved = false;
  bool mentorVerified = false;

  bool get hasOwnedClubs => clubs.any((c) => c.mentor.id == user.id);

  void setMentorWorkspace(bool value) {
    if (isMentorWorkspace == value) return;
    isMentorWorkspace = value;
    prefs?.setBool('mentor_workspace', value);
    notifyListeners();
  }

  void toggleWorkspaceMode() => setMentorWorkspace(!isMentorWorkspace);
  String? parentLinkCode;
  String? schoolCode;
  String? schoolName;
  TeacherVerification? teacherVerification;

  AgeBand ageBand = AgeBand.teen;
  int age = 14;
  bool get isKidMode => role == UserRole.student && age <= 12;
  bool get needsGuardian => role == UserRole.student && age < 18 && !guardianApproved;
  BandConfig get band => BandConfig.fromAge(age);

  Set<String> interests = <String>{};
  String goal = '';
  String experience = '';
  String? recommendedClubId;
  String recommendationReason = '';
  String? guardianContact;

  // ----------------------------------------------------------------- clubs
  List<Club> clubs = const [];
  List<String> myClubIds = const [];
  List<String> savedClubIds = const [];
  final Set<String> downloadedClubIds = {};
  final List<Map<String, String>> paymentReceipts = [];
  String activeClubId = '';

  final Map<String, List<ChatMessage>> _messagesByClub = {};
  final Map<String, List<ClubMaterial>> _materialsByClub = {};
  final Map<String, List<PathNode>> _pathNodesByClub = {};
  final Map<String, List<ImagineScene>> _imagineScenesByClub = {};
  final Map<String, List<Person>> _rosterByClub = {};

  // ------------------------------------------------------------ live family
  List<LinkedChild> linkedChildren = const [];
  int selectedChildIndex = 0;

  LinkedChild? get activeChild =>
      linkedChildren.isEmpty
          ? null
          : linkedChildren[selectedChildIndex.clamp(0, linkedChildren.length - 1)];

  String get childName => activeChild?.firstName ?? 'Your child';
  String get childFullName => activeChild?.displayName ?? 'Your child';

  // ----------------------------------------------------------- live teacher
  List<ClubEscalation> escalations = const [];
  List<AssistEvent> assistEvents = const [];
  List<Submission> submissions = const [];
  List<Mastery> mastery = const [];
  final Map<String, MasterySnapshot> masterySnapshots = {};
  List<Map<String, dynamic>> liveNotifications = const [];
  DailyAiUsage dailyAiUsage = const DailyAiUsage.full();

  // Legacy fields retained empty so untouched tests/helpers compile cleanly
  List<LogEntry> logEntries = const [];
  List<DayProgress> week = const [];
  List<DailyQuest> quests = const [];
  int streakWeeks = 0;
  int mercyPassesLeft = 0;
  int points = 0;
  final List<MentorReview> mentorReviews = [];
  final List<MentorReport> mentorReports = [];
  String? continueMilestoneId;

  // ----------------------------------------------------------------- flags
  bool isDark = true;
  bool isOffline = false;
  final ValueNotifier<int> tabRequest = ValueNotifier<int>(-1);

  // ---------------------------------------------------------------- getters
  Club? get activeClubOrNull => _clubOrNull(activeClubId) ?? (clubs.isNotEmpty ? clubs.first : null);
  Club get activeClub =>
      activeClubOrNull ??
      const Club(
        id: '',
        title: 'Clubes',
        focus: '',
        mentor: Person(id: '', name: 'Teacher', role: UserRole.mentor),
        tone: Tone.blue,
        category: 'General',
      );

  List<Club> get myClubs =>
      clubs.where((c) => myClubIds.contains(c.id) || c.mentor.id == user.id).toList();

  List<Club> get savedClubs =>
      clubs.where((c) => savedClubIds.contains(c.id)).toList();

  List<Club> get discoverClubs =>
      clubs.where((c) => !myClubIds.contains(c.id)).toList();

  List<Club> get featuredClubs => clubs.take(4).toList();

  Club clubById(String id) => _clubOrNull(id) ?? activeClub;

  Club? _clubOrNull(String id) {
    for (final c in clubs) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<ChatMessage> messagesFor(String clubId) =>
      _messagesByClub[clubId] ?? const <ChatMessage>[];

  List<ClubMaterial> materialsFor(String clubId) =>
      _materialsByClub[clubId] ?? const <ClubMaterial>[];

  List<PathNode> pathNodesFor(String clubId) =>
      _pathNodesByClub[clubId] ?? const <PathNode>[];

  List<ImagineScene> imagineScenesFor(String clubId) =>
      _imagineScenesByClub[clubId] ?? const <ImagineScene>[];

  List<Person> rosterFor(String clubId) =>
      _rosterByClub[clubId] ?? const <Person>[];

  List<String> lessonOutline(String clubId) {
    final nodes = pathNodesFor(clubId);
    if (nodes.isNotEmpty) {
      return nodes.map((n) => n.title).toList(growable: false);
    }
    final out = <String>[];
    for (final m in materialsFor(clubId)) {
      for (final s in m.sections) {
        if (!out.contains(s)) out.add(s);
      }
    }
    if (out.isNotEmpty) return out;
    final club = _clubOrNull(clubId);
    return club != null ? <String>[club.title] : const <String>[];
  }

  PathNode? activePathNodeFor(String clubId) {
    final nodes = pathNodesFor(clubId);
    if (nodes.isEmpty) return null;
    for (final n in nodes) {
      if (n.isActive) return n;
    }
    for (final n in nodes) {
      if (!n.isCompleted) return n;
    }
    return nodes.last;
  }

  double progressForClub(String clubId) {
    final nodes = pathNodesFor(clubId);
    if (nodes.isEmpty) return 0;
    final done = nodes.where((n) => n.isCompleted).length;
    return (done / nodes.length).clamp(0.0, 1.0);
  }

  double get clubProgress => progressForClub(activeClubId);

  List<Submission> get pendingSubmissions =>
      submissions.where((s) => !s.isConfirmed).toList(growable: false);

  List<Submission> get confirmedSubmissions =>
      submissions.where((s) => s.isConfirmed).toList(growable: false);

  /// Only teacher-confirmed submissions are ever exposed for a club/parent view.
  List<Submission> submissionsForClub(String clubId) => submissions
      .where((s) => s.clubId == clubId && s.isConfirmed)
      .toList(growable: false);

  List<String> get stuckStudents =>
      escalations.map((e) => '${e.studentName} · ${e.concept}').toList(growable: false);

  int get masteredCount => mastery.where((m) => m.level >= 3).length;
  int get xp => 0;
  int get level => 1;
  double get levelProgress => 0;
  double get weekMinutes => 0;
  int get weeklyGoal => 120;
  double get weeklyProgress => 0;
  List<ClubLevelProgress> get clubLevels => const [];
  List<ClubPoints> get pointsByClub => const [];
  List<LogEntry> get verifiedEntries => const [];
  int get verifiedWorkCount => confirmedSubmissions.length;
  List<ClubWorkOutline> get workOutlines => const [];
  Club? get recommendedClub => null;

  List<ChatMessage> get messages => messagesFor(activeClubId);
  List<ClubMaterial> get materials => materialsFor(activeClubId);
  set materials(List<ClubMaterial> value) {
    _materialsByClub[activeClubId] = value;
    notifyListeners();
  }
  List<Milestone> get milestones => const [];
  List<Milestone> milestonesFor(String clubId) => const [];

  MasterySnapshot? masteryFor(String concept) => masterySnapshots[concept];

  // --------------------------------------------------------- Supabase Sync
  bool _syncing = false;

  Future<void> syncFromSupabase() async {
    if (!SupabaseService.isInitialized) return;
    if (_syncing) return;
    final session = SupabaseService.currentSession;
    if (session == null) {
      _clearUserSession();
      return;
    }

    _syncing = true;
    isAuthenticated = true;
    isHydrating = true;
    authError = null;
    notifyListeners();

    try {
      var profile = await SupabaseService.fetchCurrentProfile();
      if (profile == null) {
        // Brief retry in case handle_new_user trigger is still committing right after OAuth signup
        await Future<void>.delayed(const Duration(milliseconds: 450));
        profile = await SupabaseService.fetchCurrentProfile();
      }
      if (profile == null) {
        final meta = session.user.userMetadata ?? const <String, dynamic>{};
        final fallbackName = (meta['full_name'] as String?) ??
            (meta['name'] as String?) ??
            (meta['display_name'] as String?) ??
            session.user.email?.split('@').first ??
            'Clubes Member';
        user = Person(
          id: session.user.id,
          name: fallbackName,
          role: UserRole.student,
          avatarUrl: meta['avatar_url'] as String?,
        );
        onboarded = false;
        isHydrating = false;
        notifyListeners();
        return;
      }

      user = profile.toPerson();
      role = profile.role;
      isParentView = role == UserRole.parent;
      final savedMentorPref = prefs?.getBool('mentor_workspace');
      isMentorWorkspace = savedMentorPref ?? (role == UserRole.mentor);
      age = profile.age;
      ageBand = BandConfig.fromAge(age).band;
      guardianApproved = profile.guardianApproved;
      mentorVerified = profile.mentorVerified;
      parentLinkCode = profile.parentLinkCode;
      schoolCode = profile.schoolCode;
      schoolName = profile.schoolName;
      interests = profile.interests.toSet();
      onboarded = profile.onboardingCompleted;

      final futures = await Future.wait<dynamic>([
        SupabaseService.fetchClubs(),
        SupabaseService.fetchMyClubIds(),
        SupabaseService.fetchSavedClubIds(),
        SupabaseService.fetchMyMastery(),
        SupabaseService.fetchDailyAiUsage(),
        if (role == UserRole.mentor) SupabaseService.fetchTeacherVerification() else Future.value(null),
        if (role == UserRole.parent) SupabaseService.fetchLinkedChildren() else Future.value(<LinkedChild>[]),
      ]);

      clubs = futures[0] as List<Club>;
      myClubIds = futures[1] as List<String>;
      savedClubIds = futures[2] as List<String>;
      mastery = futures[3] as List<Mastery>;
      dailyAiUsage = futures[4] as DailyAiUsage;
      teacherVerification = futures[5] as TeacherVerification?;
      linkedChildren = futures[6] as List<LinkedChild>;

      if (activeClubId.isEmpty && clubs.isNotEmpty) {
        activeClubId = myClubIds.isNotEmpty ? myClubIds.first : clubs.first.id;
      }

      // Hydrate mentor escalations & AI assist logs for any clubs this user mentors
      final ownedIds = clubs
          .where((c) => c.mentor.id == user.id)
          .map((c) => c.id)
          .toList();
      if (ownedIds.isNotEmpty) {
        final teacherData = await Future.wait<dynamic>([
          SupabaseService.fetchClubEscalations(ownedIds),
          SupabaseService.fetchAssistEventsForClubs(ownedIds),
        ]);
        escalations = teacherData[0] as List<ClubEscalation>;
        assistEvents = teacherData[1] as List<AssistEvent>;
      }

      // Pre-load path & materials for joined clubs in parallel
      final toHydrate = myClubs.take(5).map((c) => c.id).toList();
      if (toHydrate.isNotEmpty) {
        await Future.wait(toHydrate.map(hydrateClub));
      }

      _setupRealtime(profile.id);
    } catch (e) {
      authError = e.toString();
      debugPrint('Supabase sync error: $e');
    } finally {
      _syncing = false;
      isHydrating = false;
      notifyListeners();
    }
  }

  void _setupRealtime(String userId) {
    if (_liveChannel != null) return;
    _liveChannel = SupabaseService.subscribeGlobalLiveChanges(
      userId: userId,
      onClubsChanged: () {
        _clubsRefreshDebounce?.cancel();
        _clubsRefreshDebounce = Timer(const Duration(milliseconds: 650), () {
          unawaited(refreshClubs());
        });
      },
      onProfileChanged: () {
        _profileRefreshDebounce?.cancel();
        _profileRefreshDebounce = Timer(const Duration(milliseconds: 650), () {
          unawaited(refreshProfile());
        });
      },
      onNotificationsChanged: () => notifyListeners(),
    );
  }

  Future<void> refreshProfile() async {
    if (!SupabaseService.isInitialized || !isAuthenticated) return;
    try {
      final profile = await SupabaseService.fetchCurrentProfile();
      if (profile == null) return;
      user = profile.toPerson();
      role = profile.role;
      isParentView = role == UserRole.parent;
      final savedMentorPref = prefs?.getBool('mentor_workspace');
      isMentorWorkspace = savedMentorPref ?? (role == UserRole.mentor);
      age = profile.age;
      ageBand = BandConfig.fromAge(age).band;
      guardianApproved = profile.guardianApproved;
      mentorVerified = profile.mentorVerified;
      parentLinkCode = profile.parentLinkCode;
      onboarded = profile.onboardingCompleted;
      if (role == UserRole.mentor) {
        teacherVerification = await SupabaseService.fetchTeacherVerification();
      } else if (role == UserRole.parent) {
        linkedChildren = await SupabaseService.fetchLinkedChildren();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshDailyAiUsage() async {
    if (!SupabaseService.isInitialized || !isAuthenticated) return;
    try {
      dailyAiUsage = await SupabaseService.fetchDailyAiUsage();
      notifyListeners();
    } catch (_) {}
  }

  void applyUsageMap(Map<String, dynamic> usageJson) {
    dailyAiUsage = DailyAiUsage.fromJson({
      'remaining_ratio': usageJson['remaining_ratio'] ?? dailyAiUsage.remainingRatio,
      'remaining_pct': usageJson['remaining_pct'] ?? dailyAiUsage.remainingPct,
      'limit_reached': usageJson['limit_reached'] ?? dailyAiUsage.limitReached,
      'chat_today': usageJson['chat_today'] ?? dailyAiUsage.chatToday,
      'imagine_today': usageJson['imagine_today'] ?? dailyAiUsage.imagineToday,
      'assess_today': usageJson['assess_today'] ?? dailyAiUsage.assessToday,
      'resets_at': usageJson['resets_at'] ?? dailyAiUsage.resetsAt?.toIso8601String(),
    });
    notifyListeners();
  }

  Future<void> refreshClubs() async {
    if (!SupabaseService.isInitialized || !isAuthenticated) return;
    try {
      final results = await Future.wait<dynamic>([
        SupabaseService.fetchClubs(),
        SupabaseService.fetchMyClubIds(),
        SupabaseService.fetchSavedClubIds(),
      ]);
      clubs = results[0] as List<Club>;
      myClubIds = results[1] as List<String>;
      savedClubIds = results[2] as List<String>;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> hydrateClub(String clubId) async {
    if (!SupabaseService.isInitialized || clubId.isEmpty) return;
    try {
      final results = await Future.wait<dynamic>([
        SupabaseService.fetchMaterials(clubId),
        SupabaseService.fetchClubPath(clubId),
        SupabaseService.fetchMessages(clubId),
        SupabaseService.fetchImagineScenes(clubId),
      ]);
      _materialsByClub[clubId] = results[0] as List<ClubMaterial>;
      _pathNodesByClub[clubId] = results[1] as List<PathNode>;
      _messagesByClub[clubId] = results[2] as List<ChatMessage>;
      _imagineScenesByClub[clubId] = results[3] as List<ImagineScene>;
      notifyListeners();
    } catch (e) {
      debugPrint('hydrateClub($clubId) error: $e');
    }
  }

  Future<void> loadClubRoster(String clubId) async {
    if (!SupabaseService.isInitialized || clubId.isEmpty) return;
    try {
      _rosterByClub[clubId] = await SupabaseService.fetchClubRoster(clubId);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> signOut() async {
    await SupabaseService.removeChannel(_liveChannel);
    _liveChannel = null;
    await SupabaseService.signOut();
    _clearUserSession();
  }

  void _clearUserSession() {
    isAuthenticated = false;
    onboarded = false;
    isHydrating = false;
    clubs = const [];
    myClubIds = const [];
    savedClubIds = const [];
    linkedChildren = const [];
    escalations = const [];
    assistEvents = const [];
    submissions = const [];
    mastery = const [];
    _messagesByClub.clear();
    _materialsByClub.clear();
    _pathNodesByClub.clear();
    _imagineScenesByClub.clear();
    _rosterByClub.clear();
    teacherVerification = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _clubsRefreshDebounce?.cancel();
    _profileRefreshDebounce?.cancel();
    _authSub?.cancel();
    unawaited(SupabaseService.removeChannel(_liveChannel));
    tabRequest.dispose();
    super.dispose();
  }

  // --------------------------------------------------------- Actions
  void openClub(String clubId) {
    activeClubId = clubId;
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(hydrateClub(clubId));
    }
    notifyListeners();
  }

  bool isSaved(String clubId) => savedClubIds.contains(clubId);
  bool isClubDownloaded(String clubId) => downloadedClubIds.contains(clubId);

  Future<void> toggleSave(String clubId) async {
    final willSave = !savedClubIds.contains(clubId);
    if (willSave) {
      savedClubIds = [...savedClubIds, clubId];
    } else {
      savedClubIds = savedClubIds.where((id) => id != clubId).toList();
    }
    notifyListeners();
    if (SupabaseService.isInitialized && isAuthenticated) {
      try {
        await SupabaseService.setSavedClub(clubId, willSave);
      } catch (_) {}
    }
  }

  Future<bool> joinClubAsync(String clubId) async {
    final club = _clubOrNull(clubId);
    if (club == null || club.isPaid) return false;
    if (myClubIds.contains(clubId)) return true;
    if (SupabaseService.isInitialized && isAuthenticated) {
      await SupabaseService.joinFreeClub(clubId);
      await refreshClubs();
      await hydrateClub(clubId);
      return true;
    }
    myClubIds = [...myClubIds, clubId];
    notifyListeners();
    return true;
  }

  bool joinClub(String clubId) {
    final club = _clubOrNull(clubId);
    if (club == null || club.isPaid) return false;
    if (myClubIds.contains(clubId)) return true;
    myClubIds = [...myClubIds, clubId];
    notifyListeners();
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(SupabaseService.joinFreeClub(clubId).then((_) => hydrateClub(clubId)));
    }
    return true;
  }

  Future<Map<String, dynamic>> completeDemoPaidJoin({
    required String clubId,
    String? studentId,
    bool paidByParent = false,
  }) async {
    final res = await SupabaseService.completeDemoPayment(
      clubId: clubId,
      studentId: studentId,
      paidByParent: paidByParent,
    );
    await refreshClubs();
    if (role == UserRole.parent) {
      linkedChildren = await SupabaseService.fetchLinkedChildren();
    } else {
      await hydrateClub(clubId);
    }
    notifyListeners();
    return res;
  }

  bool completePaidJoin(String clubId, {required String reference}) {
    if (!myClubIds.contains(clubId)) {
      myClubIds = [...myClubIds, clubId];
    }
    paymentReceipts.insert(0, {'clubId': clubId, 'reference': reference});
    notifyListeners();
    return true;
  }

  void leaveClub(String clubId) {
    myClubIds = myClubIds.where((id) => id != clubId).toList();
    notifyListeners();
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(SupabaseService.leaveClub(clubId));
    }
  }

  void addMessage(ChatMessage msg, {String? clubId}) {
    final target = clubId ?? activeClubId;
    final list = List<ChatMessage>.of(_messagesByClub[target] ?? const []);
    if (list.any((m) => m.id == msg.id)) return;
    list.add(msg);
    _messagesByClub[target] = list;
    notifyListeners();
  }

  void addImagineScene(ImagineScene scene) {
    final list = List<ImagineScene>.of(_imagineScenesByClub[scene.clubId] ?? const []);
    list.removeWhere((s) => s.id == scene.id);
    list.insert(0, scene);
    _imagineScenesByClub[scene.clubId] = list;
    notifyListeners();
  }

  Future<void> completePathNode(String clubId, String nodeId) async {
    final nodes = List<PathNode>.of(pathNodesFor(clubId));
    final idx = nodes.indexWhere((n) => n.id == nodeId);
    if (idx >= 0) {
      nodes[idx] = nodes[idx].copyWith(status: PathNodeStatus.completed);
      if (idx + 1 < nodes.length && nodes[idx + 1].isLocked) {
        nodes[idx + 1] = nodes[idx + 1].copyWith(status: PathNodeStatus.active);
      }
      _pathNodesByClub[clubId] = nodes;
      notifyListeners();
    }
    if (SupabaseService.isInitialized && isAuthenticated) {
      try {
        await SupabaseService.markLessonComplete(
          clubId: clubId,
          learningObjectId: nodeId,
        );
      } catch (_) {}
    }
  }

  Future<void> linkChildByCode(String code) async {
    await SupabaseService.linkChildByCode(code);
    linkedChildren = await SupabaseService.fetchLinkedChildren();
    selectedChildIndex = linkedChildren.isEmpty ? 0 : linkedChildren.length - 1;
    notifyListeners();
  }

  void selectChild(int index) {
    if (index < 0 || index >= linkedChildren.length) return;
    selectedChildIndex = index;
    notifyListeners();
  }

  Future<void> setChildConsent(String childId, bool approved) async {
    await SupabaseService.setChildChatConsent(
      childId: childId,
      approved: approved,
    );
    linkedChildren = await SupabaseService.fetchLinkedChildren();
    notifyListeners();
  }

  // ------------------------------------------------ Theme & Prefs helpers
  void toggleTheme() {
    isDark = !isDark;
    prefs?.setBool('dark_mode', isDark);
    notifyListeners();
  }

  void setDark(bool value) {
    isDark = value;
    prefs?.setBool('dark_mode', isDark);
    notifyListeners();
  }

  void toggleDownloadClub(String clubId) {
    if (downloadedClubIds.contains(clubId)) {
      downloadedClubIds.remove(clubId);
    } else {
      downloadedClubIds.add(clubId);
    }
    prefs?.setStringList('downloaded_club_ids', downloadedClubIds.toList());
    notifyListeners();
  }

  int estimatedClubMb(String clubId) => 8;

  void _restorePrefs() {
    final p = prefs;
    if (p == null) return;
    isDark = p.getBool('dark_mode') ?? true;
    final dl = p.getStringList('downloaded_club_ids');
    if (dl != null) downloadedClubIds.addAll(dl);
    if (testMode || !SupabaseService.isInitialized) {
      final savedRole = p.getString('user_role');
      if (savedRole != null) {
        role = UserRoleX.fromName(savedRole);
        isParentView = role == UserRole.parent;
      }
    }
  }

  // -------------------------------------------- Reviews & Reports (Live)
  double ratingForClub(String clubId) {
    final club = _clubOrNull(clubId);
    final revs = reviewsForClub(clubId);
    if (revs.isEmpty) return club?.rating ?? 4.8;
    final avg = revs.fold<int>(0, (s, r) => s + r.stars) / revs.length;
    return avg;
  }

  List<MentorReview> reviewsForClub(String clubId) =>
      mentorReviews.where((r) => r.clubId == clubId).toList(growable: false);

  List<MentorReview> reviewsForMentor(String mentorId) =>
      mentorReviews.where((r) => r.mentorId == mentorId).toList(growable: false);

  void addMentorReview({
    required String clubId,
    required String mentorId,
    required String mentorName,
    required int stars,
    required String comment,
    UserRole? reporterRole,
  }) {
    mentorReviews.insert(
      0,
      MentorReview(
        id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
        clubId: clubId,
        mentorId: mentorId,
        mentorName: mentorName,
        reviewerName: user.name,
        stars: stars.clamp(1, 5),
        comment: comment.trim(),
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(SupabaseService.submitMentorReview(
        clubId: clubId,
        mentorId: mentorId,
        stars: stars,
        comment: comment,
        role: reporterRole ?? role,
      ));
    }
  }

  void addMentorReport({
    required String clubId,
    required String mentorId,
    required String mentorName,
    required List<MentorReportCategory> categories,
    required String comment,
    UserRole? reporterRole,
  }) {
    mentorReports.insert(
      0,
      MentorReport(
        id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
        clubId: clubId,
        mentorId: mentorId,
        mentorName: mentorName,
        categories: categories,
        comment: comment.trim(),
        reporterRole: reporterRole ?? role,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(SupabaseService.submitMentorReport(
        clubId: clubId,
        mentorId: mentorId,
        categories: categories.map((c) => c.label).toList(),
        comment: comment,
        role: reporterRole ?? role,
      ));
    }
  }

  // Test/compat helpers (server owns state when Supabase is active)
  void setRole(UserRole next) {
    role = next;
    isParentView = next == UserRole.parent;
    isMentorWorkspace = next == UserRole.mentor;
    prefs?.setString('user_role', next.name);
    prefs?.setBool('mentor_workspace', isMentorWorkspace);
    notifyListeners();
  }

  void setAge(int nextAge) {
    age = nextAge.clamp(6, 99);
    ageBand = BandConfig.fromAge(age).band;
    notifyListeners();
  }

  void setGuardianApproved(bool value) {
    guardianApproved = value;
    notifyListeners();
  }

  void completeOnboarding({
    required int age,
    required Set<String> interests,
    required String goal,
    required String experience,
    String? recommendedClubId,
    String recommendationReason = '',
    bool guardianApproved = false,
    String? guardianContact,
    String? schoolCode,
  }) {
    this.age = age.clamp(6, 99);
    ageBand = BandConfig.fromAge(this.age).band;
    this.interests = Set<String>.of(interests);
    this.goal = goal;
    this.experience = experience;
    this.recommendedClubId = recommendedClubId;
    this.recommendationReason = recommendationReason;
    this.guardianApproved = guardianApproved || this.age >= 18;
    this.guardianContact = guardianContact;
    this.schoolCode = schoolCode;
    onboarded = true;
    notifyListeners();
  }

  void requestGuardian(String contact) {
    guardianContact = contact.trim();
    notifyListeners();
  }

  void approveGuardian({String? contact}) {
    if (contact != null && contact.trim().isNotEmpty) {
      guardianContact = contact.trim();
    }
    guardianApproved = true;
    notifyListeners();
  }

  void createClubFromRequest({
    required String title,
    required String category,
    required String focus,
    bool isCourse = false,
  }) {
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(SupabaseService.createClub(
        title: title,
        focus: focus,
        category: category,
        tone: Tone.blue.name,
      ).then((_) => refreshClubs()));
      return;
    }
    final club = Club(
      id: 'c_req_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      focus: focus,
      mentor: user,
      tone: Tone.blue,
      category: category,
      tags: [category, if (isCourse) 'Course' else 'Club'],
    );
    clubs = [club, ...clubs];
    if (!myClubIds.contains(club.id)) {
      myClubIds = [club.id, ...myClubIds];
    }
    notifyListeners();
  }

  void setDisplayName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    user = Person(
      id: user.id,
      name: trimmed,
      role: user.role,
      avatarSeed: user.avatarSeed,
      avatarUrl: user.avatarUrl,
      headline: user.headline,
      verified: user.verified,
    );
    notifyListeners();
    if (SupabaseService.isInitialized && isAuthenticated) {
      unawaited(SupabaseService.updateProfileBasics(displayName: trimmed));
    }
  }

  void setChildName(String first, {String? fullName}) {}
  void addXp(int delta) {}
  void advanceQuest(String questId, {int by = 1}) {}
  void markTodayDone() {}
  void addLogEntry(LogEntry entry) {
    logEntries = [entry, ...logEntries];
    notifyListeners();
  }
  void recordAssistUse({required String clubId, required String level, required String topic}) {}
  void upsertSubmission(Submission s) {
    submissions = [s, ...submissions.where((x) => x.id != s.id)];
    notifyListeners();
  }

  Submission confirmSubmission({
    required String id,
    required List<bool> teacherMarks,
    required String teacherFeedback,
  }) {
    Submission? updated;
    submissions = submissions.map((s) {
      if (s.id != id) return s;
      updated = s.copyWith(
        teacherMarks: teacherMarks,
        teacherFeedback: teacherFeedback,
        confirmedAt: DateTime.now(),
      );
      return updated!;
    }).toList();
    notifyListeners();
    if (updated == null) {
      throw StateError('Submission "$id" not found.');
    }
    return updated!;
  }

  MasterySnapshot observeMastery({
    required String concept,
    required bool correct,
    int hintLevel = 0,
    String itemType = 'mcq4',
  }) {
    final prev = masterySnapshots[concept] ?? MasterySnapshot.initial(band);
    final next = MasteryEngine.observe(
      prior: prev,
      correct: correct,
      band: band,
      hintLevel: hintLevel,
      itemType: itemType,
    );
    masterySnapshots[concept] = next;
    final idx = mastery.indexWhere((m) => m.concept == concept);
    final row = Mastery(
      concept: concept,
      level: next.level,
      accuracy: next.probability,
      streak: next.streak,
      lastSeen: DateTime.now(),
    );
    if (idx >= 0) {
      mastery = [for (var i = 0; i < mastery.length; i++) i == idx ? row : mastery[i]];
    } else {
      mastery = [...mastery, row];
    }
    notifyListeners();
    return next;
  }

  void addMaterial(ClubMaterial material, {String? clubId}) {
    final target = clubId ?? activeClubId;
    final list = List<ClubMaterial>.of(_materialsByClub[target] ?? const []);
    list.insert(0, material);
    _materialsByClub[target] = list;
    notifyListeners();
  }

  void updateMessage(String id, ChatMessage updated, {String? clubId}) {
    final target = clubId ?? activeClubId;
    final list = List<ChatMessage>.of(_messagesByClub[target] ?? const []);
    final idx = list.indexWhere((m) => m.id == id);
    if (idx >= 0) {
      list[idx] = updated;
      _messagesByClub[target] = list;
      notifyListeners();
    }
  }
}
