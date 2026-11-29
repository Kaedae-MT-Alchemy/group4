import 'package:flutter_test/flutter_test.dart';
import 'package:mt_alchemy_app/assistant/faq_engine.dart';
import 'package:mt_alchemy_app/auth/app_user.dart';
import 'package:mt_alchemy_app/auth/portal_gate.dart';
import 'package:mt_alchemy_app/learning/youtube_lesson.dart';
import 'package:mt_alchemy_app/auth/auth_widgets.dart';
import 'package:mt_alchemy_app/employer/employee_import.dart';
import 'package:mt_alchemy_app/learning/course_models.dart';
import 'package:mt_alchemy_app/payments/card_payment_sheet.dart';
import 'package:mt_alchemy_app/store/cart_provider.dart';
import 'package:mt_alchemy_app/store/product_models.dart';

// Small logic tests. They need no Firebase connection.
void main() {
  group('Card checks', () {
    test('Luhn accepts the demo card and rejects a wrong number', () {
      expect(luhnValid('4242424242424242'), isTrue);
      expect(luhnValid('4242424242424241'), isFalse);
    });

    test('Card brand is detected', () {
      expect(cardBrandOf('4242424242424242'), 'Visa');
      expect(cardBrandOf('5555555555554444'), 'Mastercard');
      expect(cardBrandOf('378282246310005'), 'Amex');
    });
  });

  group('Form validators', () {
    test('email', () {
      expect(Validators.email('name@company.com'), isNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });

    test('phone', () {
      expect(Validators.phone('+60 12 345 6789'), isNull);
      expect(Validators.phone('123'), isNotNull);
    });

    test('password needs 8 characters with letters and numbers', () {
      expect(Validators.password('abcd1234'), isNull);
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
    });
  });

  group('Shopping cart', () {
    const digital = Product(
      id: 'd1',
      name: 'Workbook',
      category: 'Personal Growth',
      type: 'Digital',
      price: 29,
      description: 'A digital workbook',
    );
    const physical = Product(
      id: 'p1',
      name: 'Journal',
      category: 'Personal Growth',
      type: 'Physical',
      price: 19,
      description: 'A printed journal',
      stock: 3,
    );

    test('a digital product can only be added once', () {
      final cart = CartProvider();
      expect(cart.add(digital), isNull);
      expect(cart.add(digital), isNotNull);
      expect(cart.count, 1);
    });

    test('physical quantity is limited by stock', () {
      final cart = CartProvider();
      expect(cart.add(physical, quantity: 2), isNull);
      expect(cart.add(physical, quantity: 2), isNotNull);
      expect(cart.count, 2);
    });

    test('shipping is charged only when an order has a physical item', () {
      final digitalOnly = CartProvider()..add(digital);
      expect(digitalOnly.shipping, 0);
      expect(digitalOnly.total, 29);

      final mixed = CartProvider()
        ..add(digital)
        ..add(physical, quantity: 2);
      expect(mixed.subtotal, 67);
      expect(mixed.total, 67 + kShippingFee);
    });
  });

  group('Assessment marking', () {
    test('single, multiple and short answers', () {
      final single = Question.single('Q', ['a', 'b', 'c'], 1);
      expect(single.isCorrect(picked: {1}), isTrue);
      expect(single.isCorrect(picked: {0}), isFalse);

      final multiple = Question.multiple('Q', ['a', 'b', 'c'], [0, 2]);
      expect(multiple.isCorrect(picked: {0, 2}), isTrue);
      expect(multiple.isCorrect(picked: {0}), isFalse);

      final short = Question.short('Q', ['action']);
      expect(short.isCorrect(typed: 'Turn it into ACTION'), isTrue);
      expect(short.isCorrect(typed: 'nothing'), isFalse);
    });

    test('lesson keys and minutes', () {
      final course = Course(
        id: 'c1',
        title: 'Course',
        category: 'Test',
        description: 'Test course',
        modules: [
          CourseModule(title: 'M1', lessons: [
            Lesson(title: 'L1', minutes: 10),
            Lesson(title: 'L2', minutes: 20),
          ]),
        ],
      );
      expect(lessonKey(0, 1), '0-1');
      expect(course.lessonCount, 2);
      expect(course.minutesFor(['0-0', '0-1']), 30);
    });
  });

  group('Employee import', () {
    test('reads comma, semicolon and tab separated rows', () {
      final r = parseEmployeeText(
        'Name,Email,Department,Job Role\n'
        'Aisha Rahman,Aisha@Example.com,Finance,Accountant\n'
        'Daniel Lim;daniel@example.com;Sales;Manager\n'
        'Mei Ling\tmei@example.com\tIT\tDeveloper\n',
      );
      expect(r.valid.length, 3);
      expect(r.valid.first.email, 'aisha@example.com'); // lowercased
      expect(r.rows.first.line, 2); // header row skipped
    });

    test('skips bad rows and duplicates with a reason', () {
      final r = parseEmployeeText(
        'No Mail,,HR,Clerk\n'
        'Bad Mail,not-an-email,HR,Clerk\n'
        'Good One,good@example.com,HR,Clerk\n'
        'Good Again,good@example.com,HR,Clerk\n'
        'Already Here,here@example.com,HR,Clerk\n',
        existingEmails: {'here@example.com'},
      );
      expect(r.valid.length, 1);
      expect(r.skipped.length, 4);
    });
  });

  group('FAQ assistant', () {
    test('answers common questions and points to a page', () {
      final pay = FaqEngine.answer('How does payment work?');
      expect(pay.text.contains('4242'), isTrue);

      final course = FaqEngine.answer('how do I enrolling in a course');
      expect(course.target, AssistantTarget.courses);
    });

    test('falls back politely when it does not know', () {
      final r = FaqEngine.answer('zzz qqq');
      expect(r.target, AssistantTarget.contact);
    });
  });

  group('Portal doors', () {
    test('each door accepts only the matching roles', () {
      expect(PortalKind.learner.allows(UserRole.individual), isTrue);
      expect(PortalKind.learner.allows(UserRole.employer), isTrue);
      expect(PortalKind.learner.allows(UserRole.trainer), isFalse);
      expect(PortalKind.staff.allows(UserRole.trainer), isTrue);
      expect(PortalKind.staff.allows(UserRole.individual), isFalse);
      expect(PortalKind.staff.allows(UserRole.admin), isFalse);
      expect(PortalKind.any.allows(UserRole.admin), isTrue);
    });
  });

  group('YouTube links', () {
    test('finds the video id in common link formats', () {
      expect(youtubeIdFrom('https://www.youtube.com/watch?v=qp0HIF3SfI4'), 'qp0HIF3SfI4');
      expect(youtubeIdFrom('https://youtu.be/qp0HIF3SfI4'), 'qp0HIF3SfI4');
      expect(youtubeIdFrom('https://www.youtube.com/embed/qp0HIF3SfI4'), 'qp0HIF3SfI4');
      expect(youtubeIdFrom('not a link'), isNull);
    });
  });
}
