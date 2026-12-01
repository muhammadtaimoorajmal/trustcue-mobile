import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trustcue_mobile/features/analysis/domain/models/finding_origin.dart';
import 'package:trustcue_mobile/features/analysis/domain/models/local_assessment.dart';
import 'package:trustcue_mobile/features/export/data/services/pdf_export_builder.dart';
import 'package:trustcue_mobile/features/export/domain/models/export_report_data.dart';
import 'package:trustcue_mobile/features/input/domain/models/input_source.dart';

void main() {
  group('PdfExportBuilder Tests', () {
    test('builds valid PDF binary document for standard report', () async {
      final data = ExportReportData(
        reportId: 'tc-pdf-001',
        analyzedAt: DateTime.utc(2026, 10, 15, 10, 0, 0),
        exportedAt: DateTime.utc(2026, 10, 17, 12, 0, 0),
        inputSource: InputSource.messageText,
        hasAiAnalysis: true,
        aiProvider: 'Groq',
        aiModel: 'llama-3.3-70b-versatile',
        outcomeState: AssessmentOutcomeState.indicatorsDetected,
        outcomeSummary: 'Analysis detected high-urgency scam indicators.',
        findings: const [
          ExportFindingItem(
            category: 'urgency',
            origin: FindingOrigin.localRule,
            producerId: 'rule.urgency',
            explanation: 'Immediate action demanded under threat.',
            evidenceQuotes: ['Act now or account locked!'],
          ),
        ],
        limitations: const [
          'Evaluates observable patterns only.',
          'Cannot verify sender identity.',
        ],
        suggestedActions: const ['Contact institution using official numbers.'],
        reviewedText: 'Act now or account locked! Verify immediately.',
        isCloudSummaryOnly: false,
      );

      final bytes = await PdfExportBuilder.buildPdf(data);

      expect(bytes, isNotNull);
      expect(bytes.isNotEmpty, isTrue);

      // Verify PDF magic bytes '%PDF-'
      final header = latin1.decode(bytes.sublist(0, 5));
      expect(header, '%PDF-');
    });

    test('detects non-Latin / Urdu text and throws UnsupportedPdfScriptException rather than corrupting content', () async {
      final data = ExportReportData(
        reportId: 'tc-pdf-urdu',
        analyzedAt: DateTime.utc(2026, 10, 15, 10, 0, 0),
        exportedAt: DateTime.utc(2026, 10, 17, 12, 0, 0),
        inputSource: InputSource.messageText,
        hasAiAnalysis: false,
        outcomeState: AssessmentOutcomeState.indicatorsDetected,
        outcomeSummary: 'اردو ٹیکسٹ کے ساتھ ٹیسٹ۔ ⚠️',
        findings: const [
          ExportFindingItem(
            category: 'urgency',
            origin: FindingOrigin.localRule,
            producerId: 'rule.urgency',
            explanation: 'فوری کارروائی کی ڈیمانڈ۔',
            evidenceQuotes: ['فوری ادائیگی کریں'],
          ),
        ],
        limitations: const ['اردو میں محدود قواعد۔'],
        suggestedActions: const ['تصدیق کریں۔'],
        reviewedText: 'پیغام: آپ کی لاٹری نکل آئی ہے۔ 🎁',
      );

      final canRender = PdfExportBuilder.canRenderFaithfully(data);
      expect(canRender, isFalse);

      final supportReason = PdfExportBuilder.checkUnsupportedScript(data);
      expect(supportReason, isNotNull);
      expect(supportReason, contains('Urdu or emojis'));

      // Building PDF must throw UnsupportedPdfScriptException
      expect(
        () => PdfExportBuilder.buildPdf(data),
        throwsA(isA<UnsupportedPdfScriptException>()),
      );
    });

    test(
      'builds valid PDF when reviewed text is excluded for privacy',
      () async {
        final data = ExportReportData(
          reportId: 'tc-pdf-no-text',
          analyzedAt: DateTime.utc(2026, 10, 15, 10, 0, 0),
          exportedAt: DateTime.utc(2026, 10, 17, 12, 0, 0),
          inputSource: InputSource.link,
          hasAiAnalysis: false,
          outcomeState: AssessmentOutcomeState.noIndicatorsMatched,
          outcomeSummary: 'No matching indicators.',
          findings: const [],
          limitations: const ['Scope disclaimer.'],
          suggestedActions: const [],
          reviewedText: null, // Excluded
        );

        final bytes = await PdfExportBuilder.buildPdf(data);
        expect(bytes.isNotEmpty, isTrue);
      },
    );

    test('Module 72: normalizes BiDi marks, NBSP, Euro symbol, smart quotes, and strips control chars', () async {
      final data = ExportReportData(
        reportId: 'tc-pdf-m72-unicode-${"x" * 40}',
        analyzedAt: DateTime.utc(2026, 12, 1, 10, 0, 0),
        exportedAt: DateTime.utc(2026, 12, 1, 12, 0, 0),
        inputSource: InputSource.messageText,
        hasAiAnalysis: true,
        aiProvider: 'Groq™',
        aiModel: 'llama-3.3-70b-versatile',
        outcomeState: AssessmentOutcomeState.indicatorsDetected,
        outcomeSummary:
            '\u200ESummary:\u00A0“Pay\u202F€250\u200B now\u2014urgent…”\u200F',
        findings: const [
          ExportFindingItem(
            category: 'investment_or_return_promises',
            origin: FindingOrigin.localRule,
            producerId: 'rule.investment.guaranteed_return',
            explanation: 'Claimed “risk‑free” • rapid €500 payout\u0007.',
            evidenceQuotes: ['“Earn €500” — act now…'],
          ),
        ],
        limitations: const ['Evaluates English patterns only…'],
        suggestedActions: const ['Verify\u00A0through official bank'],
        reviewedText: '\uFEFFHello\u200E, pay €250\u200B at https://example.test/claim?id=1234567890',
        isCloudSummaryOnly: false,
      );

      expect(PdfExportBuilder.canRenderFaithfully(data), isTrue);
      final bytes = await PdfExportBuilder.buildPdf(data);
      expect(bytes.isNotEmpty, isTrue);
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test('Module 72: handles multi-page PDF pagination cleanly with many findings without overflow', () async {
      final findings = List<ExportFindingItem>.generate(
        18,
        (i) => ExportFindingItem(
          category: 'category_with_long_name_for_layout_audit_$i',
          origin: i.isEven ? FindingOrigin.localRule : FindingOrigin.remoteAi,
          producerId: 'rule.audit.long_producer_identifier_$i',
          explanation:
              'Detailed multi-sentence explanation #$i verifying clean A4 wrapping, margin alignment, and multi-page header/footer continuation across page boundaries.',
          evidenceQuotes: ['Excerpt #$i: urgent request to verify account'],
        ),
      );

      final data = ExportReportData(
        reportId: 'tc-pdf-m72-multipage',
        analyzedAt: DateTime.utc(2026, 12, 1, 10, 0, 0),
        exportedAt: DateTime.utc(2026, 12, 1, 12, 0, 0),
        inputSource: InputSource.screenshot,
        hasAiAnalysis: true,
        aiProvider: 'Groq',
        aiModel: 'llama-3.3-70b-versatile',
        outcomeState: AssessmentOutcomeState.indicatorsDetected,
        outcomeSummary: 'Multi-page export stress verification report.',
        findings: findings,
        limitations: const ['Evaluates observable patterns only.'],
        suggestedActions: const ['Verify independently before responding.'],
        reviewedText: List<String>.filled(
          12,
          'Sample reviewed text line for monospace layout wrapping.',
        ).join('\n'),
      );

      final bytes = await PdfExportBuilder.buildPdf(data);
      final decoded = latin1.decode(bytes, allowInvalid: true);
      expect(bytes.length, greaterThan(2000));
      expect(decoded.startsWith('%PDF-'), isTrue);
    });

    test('Module 72: normalizes BiDi marks, NBSP, Euro symbol, smart quotes, and strips control chars', () async {
      final data = ExportReportData(
        reportId: 'tc-pdf-m72-unicode-${"x" * 40}',
        analyzedAt: DateTime.utc(2026, 12, 1, 10, 0, 0),
        exportedAt: DateTime.utc(2026, 12, 1, 12, 0, 0),
        inputSource: InputSource.messageText,
        hasAiAnalysis: true,
        aiProvider: 'Groq™',
        aiModel: 'llama-3.3-70b-versatile',
        outcomeState: AssessmentOutcomeState.indicatorsDetected,
        outcomeSummary:
            '\u200ESummary:\u00A0“Pay\u202F€250\u200B now\u2014urgent…”\u200F',
        findings: const [
          ExportFindingItem(
            category: 'investment_or_return_promises',
            origin: FindingOrigin.localRule,
            producerId: 'rule.investment.guaranteed_return',
            explanation: 'Claimed “risk‑free” • rapid €500 payout\u0007.',
            evidenceQuotes: ['“Earn €500” — act now…'],
          ),
        ],
        limitations: const ['Evaluates English patterns only…'],
        suggestedActions: const ['Verify\u00A0through official bank'],
        reviewedText: '\uFEFFHello\u200E, pay €250\u200B at https://example.test/claim?id=1234567890',
        isCloudSummaryOnly: false,
      );

      expect(PdfExportBuilder.canRenderFaithfully(data), isTrue);
      final bytes = await PdfExportBuilder.buildPdf(data);
      expect(bytes.isNotEmpty, isTrue);
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    });

    test('Module 72: handles multi-page PDF pagination cleanly with many findings without overflow', () async {
      final findings = List<ExportFindingItem>.generate(
        18,
        (i) => ExportFindingItem(
          category: 'category_with_long_name_for_layout_audit_$i',
          origin: i.isEven ? FindingOrigin.localRule : FindingOrigin.remoteAi,
          producerId: 'rule.audit.long_producer_identifier_$i',
          explanation:
              'Detailed multi-sentence explanation #$i verifying clean A4 wrapping, margin alignment, and multi-page header/footer continuation across page boundaries.',
          evidenceQuotes: ['Excerpt #$i: urgent request to verify account'],
        ),
      );

      final data = ExportReportData(
        reportId: 'tc-pdf-m72-multipage',
        analyzedAt: DateTime.utc(2026, 12, 1, 10, 0, 0),
        exportedAt: DateTime.utc(2026, 12, 1, 12, 0, 0),
        inputSource: InputSource.screenshot,
        hasAiAnalysis: true,
        aiProvider: 'Groq',
        aiModel: 'llama-3.3-70b-versatile',
        outcomeState: AssessmentOutcomeState.indicatorsDetected,
        outcomeSummary: 'Multi-page export stress verification report.',
        findings: findings,
        limitations: const ['Evaluates observable patterns only.'],
        suggestedActions: const ['Verify independently before responding.'],
        reviewedText: List<String>.filled(
          12,
          'Sample reviewed text line for monospace layout wrapping.',
        ).join('\n'),
      );

      final bytes = await PdfExportBuilder.buildPdf(data);
      final decoded = latin1.decode(bytes, allowInvalid: true);
      expect(bytes.length, greaterThan(2000));
      expect(decoded.startsWith('%PDF-'), isTrue);
    });
  });
}
