import '../content/site_content.dart';
import '../store/product_models.dart' show kShippingFee;

/// Where a reply can send the visitor.
enum AssistantTarget {
  about,
  services,
  organizations,
  programmes,
  coaching,
  courses,
  store,
  insights,
  stories,
  contact,
  eqQuiz,
  register,
  login,
}

class AssistantReply {
  final String text;
  final AssistantTarget? target;
  final String? targetLabel;
  const AssistantReply(this.text, {this.target, this.targetLabel});
}

class _Faq {
  final List<String> keywords; // single words or short phrases
  final String answer;
  final AssistantTarget? target;
  final String? targetLabel;
  const _Faq(this.keywords, this.answer, {this.target, this.targetLabel});
}

/// A small rule-based FAQ helper. It needs no server and no API key, and it
/// only states things the platform really does. It is NOT an AI model.
class FaqEngine {
  FaqEngine._();

  /// Questions shown as tap-to-ask chips.
  static const List<String> suggestions = [
    'What services do you offer?',
    'How do I enrol in a course?',
    'How does payment work?',
    'How do I get a certificate?',
    'I am an employer. How do I add my team?',
    'How do I contact MT Alchemy?',
  ];

  static const AssistantReply welcome = AssistantReply(
    'Hi! I am the MT Alchemy help assistant. I can answer common questions '
    'about our services, courses, store and accounts. I am an automated '
    'helper, not a live person. What would you like to know?',
  );

  static final List<_Faq> _faqs = [
    _Faq(
      ['hello', 'hi', 'hey', 'good morning', 'good afternoon'],
      'Hello! Ask me about our services, courses, the store, payments, '
          'accounts or how to contact us.',
    ),
    _Faq(
      ['thank', 'thanks', 'bye', 'goodbye'],
      'You are welcome! If you need anything else, just ask.',
    ),
    _Faq(
      ['what is mt alchemy', 'about mt alchemy', 'who are you', 'about us',
        'company', 'founder', 'mabel'],
      'MT Alchemy is a people-development consultancy. Our founder is '
          '$founderName ($founderTitle). We have impacted $participantsImpacted '
          'participants through emotional intelligence, leadership, team '
          'engagement and well-being programmes.',
      target: AssistantTarget.about,
      targetLabel: 'Open About',
    ),
    _Faq(
      ['service', 'offer', 'training', 'what do you do', 'programme', 'program',
        'workshop'],
      'Our services: ${serviceCategories.map((s) => s.title).join('; ')}. '
          'Open Services to read about each one and send an enquiry.',
      target: AssistantTarget.services,
      targetLabel: 'Open Services',
    ),
    _Faq(
      ['course', 'enrol', 'enroll', 'learn', 'upskilling', 'lesson', 'study',
        'register for a course', 'sign up for a course'],
      'Open Upskilling to browse courses. Free courses start straight away. '
          'For paid courses you pay by card and MT Alchemy confirms the '
          'payment, then the course unlocks in My Learning. Each course has '
          'lessons and an assessment.',
      target: AssistantTarget.courses,
      targetLabel: 'Browse courses',
    ),
    _Faq(
      ['certificate', 'certify', 'verify', 'qr', 'proof of completion'],
      'Pass the assessment at the end of a course to receive a certificate. '
          'It has a unique ID and a QR code, can be downloaded as a PDF, and '
          'anyone can check it is genuine using the verification link.',
      target: AssistantTarget.courses,
      targetLabel: 'Browse courses',
    ),
    _Faq(
      ['pay', 'payment', 'card', 'checkout', 'receipt', 'invoice', 'price',
        'cost', 'how much'],
      'Prices are shown on each course and product page. At checkout you pay '
          'by card. This site uses a demo payment (test card 4242 4242 4242 '
          '4242, any future date, any CVC). Your payment shows as "Pending '
          'review" until MT Alchemy confirms it, then you can download a '
          'receipt under My Payments. For corporate programme prices, request '
          'a quote.',
      target: AssistantTarget.store,
      targetLabel: 'Open Store',
    ),
    _Faq(
      ['store', 'shop', 'buy', 'product', 'digital', 'physical', 'download',
        'cart', 'order', 'orders'],
      'The Store has Digital products (available in My Digital Products once '
          'your payment is confirmed) and Physical products (shipped to your '
          'address). Add items with the cart icon, then check out. Track '
          'orders under My Orders in your account menu.',
      target: AssistantTarget.store,
      targetLabel: 'Open Store',
    ),
    _Faq(
      ['shipping', 'delivery', 'deliver', 'ship', 'postage'],
      'Physical items are shipped to the address you enter at checkout. The '
          'shipping fee is currently a flat RM${kShippingFee.toStringAsFixed(0)} '
          'per order (a placeholder until MT Alchemy confirms its rates). '
          'Digital products need no shipping.',
      target: AssistantTarget.store,
      targetLabel: 'Open Store',
    ),
    _Faq(
      ['employer', 'organisation', 'organization', 'my team', 'employees',
        'staff', 'seats', 'assign', 'corporate account', 'report'],
      'For organisations: register as an Employer, add employees one by one '
          'or import a list, buy course seats, assign courses with a deadline, '
          'then track progress and download reports (PDF or CSV). Team members '
          'register as Individuals using the same email you added.',
      target: AssistantTarget.register,
      targetLabel: 'Register',
    ),
    _Faq(
      ['quote', 'enquiry', 'inquiry', 'consultation', 'customised', 'customized',
        'proposal', 'corporate programme'],
      'To ask for a corporate programme or quote, open Organizations or '
          'Corporate Programmes and send an enquiry. MT Alchemy will get in '
          'touch to discuss a customised programme.',
      target: AssistantTarget.organizations,
      targetLabel: 'Open Organizations',
    ),
    _Faq(
      ['coach', 'coaching', 'one to one', 'personal growth', 'career'],
      'Individual coaching is one-to-one, online or in person. Open the '
          'coaching page to read how it works and book a session.',
      target: AssistantTarget.coaching,
      targetLabel: 'Open Coaching',
    ),
    _Faq(
      ['eq', 'emotional intelligence', 'quiz', 'check in', 'check-in', 'test'],
      'Try the free EQ check-in: ten short statements with course '
          'suggestions at the end. It is a reflection tool, not a diagnosis.',
      target: AssistantTarget.eqQuiz,
      targetLabel: 'Start EQ check-in',
    ),
    _Faq(
      ['register', 'sign up', 'signup', 'create account', 'account', 'join'],
      'Choose Register and pick Individual (learners) or Employer '
          '(organisations). Trainer and administrator accounts cannot be '
          'created by yourself; MT Alchemy sets them up.',
      target: AssistantTarget.register,
      targetLabel: 'Register',
    ),
    _Faq(
      ['login', 'log in', 'sign in', 'password', 'forgot', 'reset'],
      'Use Sign in at the top right. If you forgot your password, choose '
          '"Forgot password?" on the sign-in page and we will email a reset '
          'link.',
      target: AssistantTarget.login,
      targetLabel: 'Sign in',
    ),
    _Faq(
      ['contact', 'email', 'phone', 'call', 'reach', 'message', 'talk to',
        'support', 'help'],
      'Use the Contact page: send your name, email, company (optional) and '
          'what your enquiry is about, and the MT Alchemy team will reply.',
      target: AssistantTarget.contact,
      targetLabel: 'Open Contact',
    ),
    _Faq(
      ['insight', 'article', 'blog', 'resource', 'guide', 'video'],
      'Insights has articles, guides and resources from MT Alchemy.',
      target: AssistantTarget.insights,
      targetLabel: 'Open Insights',
    ),
    _Faq(
      ['impact', 'story', 'stories', 'case study', 'client', 'testimonial'],
      'Impact Stories shows how programmes have supported organisations. '
          'You can filter by client type and theme.',
      target: AssistantTarget.stories,
      targetLabel: 'Open Impact Stories',
    ),
  ];

  static const AssistantReply _fallback = AssistantReply(
    'Sorry, I do not have an answer for that yet. Try asking about services, '
    'courses, payments, the store, employer accounts or contacting us. For '
    'anything else, please send us a message.',
    target: AssistantTarget.contact,
    targetLabel: 'Contact us',
  );

  static String _stem(String w) {
    if (w.length > 5 && w.endsWith('ing')) return w.substring(0, w.length - 3);
    if (w.length > 4 && w.endsWith('ed')) return w.substring(0, w.length - 2);
    if (w.length > 4 && w.endsWith('es')) return w.substring(0, w.length - 2);
    if (w.length > 3 && w.endsWith('s')) return w.substring(0, w.length - 1);
    return w;
  }

  static List<String> _words(String input) {
    final cleaned = input.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map(_stem)
        .toList();
  }

  static bool _sameWord(String a, String b) {
    if (a == b) return true;
    // A longer word may match its shorter form ("enroll" ~ "enrol"), but only
    // when the shorter one has at least 5 letters, so "work" no longer
    // matches "workshop".
    final shorter = a.length <= b.length ? a : b;
    final longer = a.length <= b.length ? b : a;
    return shorter.length >= 5 && longer.startsWith(shorter);
  }

  /// Like [answer], but returns null when nothing matches well.
  static AssistantReply? match(String input) {
    final r = answer(input);
    return identical(r, _fallback) ? null : r;
  }

  /// Finds the best matching answer for [input].
  static AssistantReply answer(String input) {
    final words = _words(input);
    if (words.isEmpty) return _fallback;
    final joined = ' ${words.join(' ')} ';

    var bestScore = 0;
    _Faq? best;
    for (final faq in _faqs) {
      var score = 0;
      for (final k in faq.keywords) {
        final kw = _words(k);
        if (kw.isEmpty) continue;
        if (kw.length > 1) {
          if (joined.contains(' ${kw.join(' ')} ')) score += 3;
        } else if (words.any((w) => _sameWord(w, kw.first))) {
          score += 2;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = faq;
      }
    }

    if (best == null || bestScore < 2) return _fallback;
    return AssistantReply(best.answer,
        target: best.target, targetLabel: best.targetLabel);
  }
}
