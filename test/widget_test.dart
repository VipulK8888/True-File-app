import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fir_ui/screens/chatbot_screen.dart';
import 'package:smart_fir_ui/screens/citizen_attestation_screen.dart';
import 'package:smart_fir_ui/screens/home_screen.dart';
import 'package:smart_fir_ui/screens/incident_summary_screen.dart';
import 'package:smart_fir_ui/screens/jurisdiction_assistant_screen.dart';
import 'package:smart_fir_ui/screens/result_screen.dart';
import 'package:smart_fir_ui/utils/complaint_guard.dart';
import 'package:smart_fir_ui/utils/localization.dart';

void main() {
  testWidgets('V2 Localization translates new feature keys in En, Hi, Mr', (WidgetTester tester) async {
    AppLocals.currentLocale.value = 'en';
    expect('smart_jurisdiction'.tr, 'Jurisdiction Check');
    expect('zero_fir'.tr, 'Zero FIR Guide');

    AppLocals.currentLocale.value = 'hi';
    expect('smart_jurisdiction'.tr, 'क्षेत्राधिकार जांच');
    expect('official_portals'.tr, 'आधिकारिक पोर्टल');

    AppLocals.currentLocale.value = 'mr';
    expect('legal_awareness'.tr, 'कायदेशीर जनजागृती');
    AppLocals.currentLocale.value = 'en';
  });

  testWidgets('HomeScreen removes manual Quality Checker and Citizen Declaration cards', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(email: 'citizen@example.com', name: 'Asha'),
      ),
    );
    await tester.pump();

    expect(find.text('Quality Checker'), findsNothing);
    expect(find.text('Citizen Declaration'), findsNothing);
    expect(find.text('Jurisdiction Check'), findsOneWidget);
    expect(find.text('Zero FIR Guide'), findsOneWidget);
    expect(find.text('Official Portals'), findsOneWidget);
  });

  testWidgets('ResultScreen hides Copy button until attested and shows it after declaration', (WidgetTester tester) async {
    // 1. Without attestation -> copy actions locked & hidden
    await tester.pumpWidget(
      const MaterialApp(
        home: ResultScreen(
          firText: 'UPI fraud test narrative.',
          firData: {'crime_type': 'Cyber Fraud', 'complainant_name': 'Asha'},
          description: 'UPI fraud test narrative.',
          email: 'test@example.com',
          classification: {
            'crime_branch': 'Cyber Crime',
            'is_unnecessary_fir': false,
            'recommended_portals': [
              {'portal_name': 'National Cyber Crime Portal', 'official_url': 'https://cybercrime.gov.in/'}
            ],
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('CITIZEN-PREPARED COMPLAINT DRAFT – NOT AN OFFICIALLY REGISTERED FIR.'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsNothing);
    expect(find.text('Copy Official Format'), findsNothing);
    expect(find.text('Complete Self-Declaration Now'), findsOneWidget);

    // 2. With Checkbox Self-Declaration reference -> copy buttons unlocked
    await tester.pumpWidget(
      const MaterialApp(
        home: ResultScreen(
          firText: 'UPI fraud test narrative.',
          firData: {'crime_type': 'Cyber Fraud', 'complainant_name': 'Asha'},
          description: 'UPI fraud test narrative.',
          email: 'test@example.com',
          declarationReference: 'CAS-20261208-OK1234',
          classification: {
            'crime_branch': 'Cyber Crime',
            'is_unnecessary_fir': false,
            'recommended_portals': [
              {'portal_name': 'National Cyber Crime Portal', 'official_url': 'https://cybercrime.gov.in/'}
            ],
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.copy_rounded), findsAtLeastNWidgets(1));
    expect(find.text('Copy Official Format'), findsOneWidget);
    expect(find.text('Open Portal'), findsOneWidget);
  });

  testWidgets('IncidentSummaryScreen renders Unnecessary FIR warning, branch, portal and actions', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: IncidentSummaryScreen(
          draftText: 'Defective phone refund refused by seller.',
          originalStatement: 'Defective phone refund refused by seller.',
          email: 'test@example.com',
          classification: {
            'crime_branch': 'Consumer Court / Consumer Dispute',
            'branch_reason': 'Belongs in Consumer Commission.',
            'is_unnecessary_fir': true,
            'unnecessary_fir_warning': 'WARNING: Unnecessary FIR Report — Consumer dispute.',
            'recommended_portals': [
              {'portal_name': 'National Consumer Helpline (NCH)', 'official_url': 'https://consumerhelpline.gov.in/'}
            ],
            'concise_incident_summary': 'Product refund issue.',
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Unnecessary FIR Warning'), findsOneWidget);
    expect(find.text('Consumer Court / Consumer Dispute'), findsOneWidget);
    expect(find.text('https://consumerhelpline.gov.in/'), findsOneWidget);
    expect(find.text('Confirm Summary is Correct (Proceed to Declaration)'), findsOneWidget);
    expect(find.text('Not Correct? Make Changes Using AI'), findsOneWidget);
    expect(find.text('Copy Official Format'), findsNothing);
  });

  testWidgets('JurisdictionAssistantScreen renders 3 distinct location sections', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: JurisdictionAssistantScreen(email: 'test@example.com'),
      ),
    );
    await tester.pump();

    expect(find.text('Smart Jurisdiction Assistant'), findsOneWidget);
    expect(find.text('A. Incident Location (Required for Competence Check)'), findsOneWidget);
    expect(find.text('B. Current User Location (Optional)'), findsOneWidget);
    expect(find.text('C. Intended Reporting Station'), findsOneWidget);
  });

  testWidgets('CitizenAttestationScreen uses checkbox declaration only without video UI', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CitizenAttestationScreen(
          draftId: 'DRAFT-1',
          draftVersion: 1,
          draftContent: 'Phone snatching outside station.',
          email: 'test@example.com',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Citizen Attestation (CAS)'), findsOneWidget);
    expect(find.textContaining('knowingly providing false information may have legal consequences'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.text('Start Video Declaration'), findsNothing);
    expect(find.byIcon(Icons.videocam), findsNothing);
  });

  testWidgets('ChatbotScreen displays English lock and max 8-question unified chat indicator', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatbotScreen(email: 'citizen@example.com', userName: 'Asha'),
      ),
    );
    await tester.pump();

    expect(find.text('Language: English (switch only if you ask)'), findsOneWidget);
    expect(find.text('Q 0/8 max'), findsOneWidget);
  });

  test('ComplaintGuard blocks silly/unnecessary FIR requests while allowing real crimes', () {
    final penBlock = ComplaintGuard.evaluateForBlockedFir('My pen was stolen today in class');
    expect(penBlock, isNotNull);
    final penCls = penBlock!['classification'] as Map<String, dynamic>;
    expect(penCls['allow_fir_draft'], isFalse);
    expect(penCls['branch_code'], 'TRIVIAL_NOT_ALLOWABLE');
    expect(penBlock['reply'].toString(), contains('FIR Drafting Not Allowed'));

    final consumerBlock = ComplaintGuard.evaluateForBlockedFir(
      'Flipkart customer care refused refund for defective headphones',
    );
    expect(consumerBlock, isNotNull);
    expect((consumerBlock!['classification'] as Map)['branch_code'], 'CONSUMER_COURT');
    expect((consumerBlock['classification'] as Map)['allow_fir_draft'], isFalse);

    // Real offences ("pen drive + laptop" or mobile snatching) MUST NOT be blocked
    expect(
      ComplaintGuard.evaluateForBlockedFir('Someone stole my pen drive and laptop from bag'),
      isNull,
    );
    expect(
      ComplaintGuard.evaluateForBlockedFir('Someone snatched my mobile phone at Pune station'),
      isNull,
    );
  });
}
