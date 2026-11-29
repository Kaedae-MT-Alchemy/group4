import 'package:flutter/material.dart';

import '../screens/about_screen.dart';
import '../screens/contact_screen.dart';
import '../screens/corporate_programmes_screen.dart';
import '../screens/courses_screen.dart';
import '../screens/eq_quiz_screen.dart';
import '../screens/impact_stories_screen.dart';
import '../screens/individual_coaching_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/login_screen.dart';
import '../screens/organizations_screen.dart';
import '../screens/register_screen.dart';
import '../screens/services_screen.dart';
import '../screens/store_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import 'faq_engine.dart';
import 'gemini_service.dart';

/// Lets the assistant open pages from outside the Navigator tree.
/// It is passed to MaterialApp(navigatorKey: ...) in main.dart.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// True while the chat window is open (the floating button hides itself).
final ValueNotifier<bool> assistantOpen = ValueNotifier<bool>(false);

/// One chat line.
class _Line {
  final bool fromUser;
  final String text;
  final AssistantTarget? target;
  final String? targetLabel;
  const _Line(this.fromUser, this.text, {this.target, this.targetLabel});
}

/// Round button that sits above every page (bottom right) and opens the chat.
class AssistantLauncher extends StatelessWidget {
  const AssistantLauncher({super.key});

  void _open() {
    final ctx = appNavigatorKey.currentContext;
    if (ctx == null) return;
    assistantOpen.value = true;
    showGeneralDialog<void>(
      context: ctx,
      barrierDismissible: true,
      barrierLabel: 'Close assistant',
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => const _AssistantPanel(),
      transitionBuilder: (_, anim, _, child) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
    ).whenComplete(() => assistantOpen.value = false);
  }

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 900;
    return Positioned(
      right: 16,
      // Mobile Home has a bottom navigation bar, so sit above it.
      bottom: narrow ? 84 : 20,
      child: ValueListenableBuilder<bool>(
        valueListenable: assistantOpen,
        // Hidden while the chat is open so it never covers the send button.
        builder: (context, open, _) => open
            ? const SizedBox.shrink()
            : Semantics(
                button: true,
                label: 'Open help assistant',
                child: Material(
                  color: AppTheme.softYellow,
                  elevation: 4,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _open,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded,
                              color: AppTheme.deepBlue, size: 20),
                          SizedBox(width: 8),
                          Text('Ask us',
                              style: TextStyle(
                                  color: AppTheme.deepBlue,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _AssistantPanel extends StatefulWidget {
  const _AssistantPanel();

  @override
  State<_AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<_AssistantPanel> {
  // Kept for the whole visit, so reopening the chat shows the conversation.
  static final List<_Line> _history = [];

  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (_history.isEmpty) {
      _history.add(_Line(false, FaqEngine.welcome.text));
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _thinking = false;

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _thinking) return;

    // Earlier messages are sent to Gemini as context.
    final chatSoFar = [
      for (final l in _history) ChatTurn(l.fromUser, l.text),
    ];

    setState(() {
      _history.add(_Line(true, text));
      _thinking = true;
    });
    _input.clear();
    _scrollDown();

    // 1) Try Gemini (only if a key was supplied when the app was built).
    final ai = await GeminiService.ask(chatSoFar, text);
    // 2) The FAQ match supplies the "Open page" button, and the answer itself
    //    when Gemini is unavailable.
    final faq = FaqEngine.match(text);

    if (!mounted) return;
    setState(() {
      _thinking = false;
      if (ai != null) {
        _history.add(_Line(false, ai,
            target: faq?.target, targetLabel: faq?.targetLabel));
      } else {
        final r = faq ?? FaqEngine.answer(text);
        _history.add(
            _Line(false, r.text, target: r.target, targetLabel: r.targetLabel));
      }
    });
    _scrollDown();
  }

  Widget _pageFor(AssistantTarget t) {
    switch (t) {
      case AssistantTarget.about:
        return const AboutScreen();
      case AssistantTarget.services:
        return const ServicesScreen();
      case AssistantTarget.organizations:
        return const OrganizationsScreen();
      case AssistantTarget.programmes:
        return const CorporateProgrammesScreen();
      case AssistantTarget.coaching:
        return const IndividualCoachingScreen();
      case AssistantTarget.courses:
        return const CoursesScreen();
      case AssistantTarget.store:
        return const StoreScreen();
      case AssistantTarget.insights:
        return const InsightsScreen();
      case AssistantTarget.stories:
        return const ImpactStoriesScreen();
      case AssistantTarget.contact:
        return const ContactScreen(source: 'assistant');
      case AssistantTarget.eqQuiz:
        return const EqQuizScreen();
      case AssistantTarget.register:
        return const RegisterScreen();
      case AssistantTarget.login:
        return const LoginScreen();
    }
  }

  void _go(AssistantTarget t) {
    final nav = appNavigatorKey.currentState;
    Navigator.of(context).pop(); // close the chat
    nav?.push(MaterialPageRoute<void>(builder: (_) => _pageFor(t)));
  }

  Widget _bubble(_Line l) {
    return Align(
      alignment: l.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: l.fromUser ? AppTheme.deepBlue : const Color(0xFFF2F0F8),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.text,
              style: TextStyle(
                color: l.fromUser ? Colors.white : AppTheme.darkText,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            if (!l.fromUser && l.target != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _go(l.target!),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  backgroundColor: AppTheme.softYellow,
                  foregroundColor: AppTheme.deepBlue,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(l.targetLabel ?? 'Open',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 12.5)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width < 420 ? size.width - 24 : 380.0;
    final height = size.height * 0.78 > 600 ? 600.0 : size.height * 0.78;
    final showChips = _history.length <= 1;

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: Colors.white,
            elevation: 12,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: width,
              height: height,
              child: Column(
                children: [
                  Container(
                    color: AppTheme.deepBlue,
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    child: Row(
                      children: [
                        const BrandLogo(size: 36, circle: true),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'MT Alchemy Assistant',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(14),
                      children: [
                        for (final l in _history) _bubble(l),
                        if (_thinking)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Text('Typing…',
                                style: TextStyle(
                                    fontSize: 12, color: AppTheme.greyText)),
                          ),
                        if (showChips)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final q in FaqEngine.suggestions)
                                ActionChip(
                                  label: Text(q,
                                      style: const TextStyle(fontSize: 12)),
                                  onPressed: () => _send(q),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _send,
                            decoration: const InputDecoration(
                              hintText: 'Type your question…',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          tooltip: 'Send',
                          onPressed: () => _send(_input.text),
                          style: IconButton.styleFrom(
                              backgroundColor: AppTheme.deepBlue),
                          icon: const Icon(Icons.send_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'AI-assisted help, not a live person. Check details on the page.',
                      style: TextStyle(fontSize: 11, color: AppTheme.greyText),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
