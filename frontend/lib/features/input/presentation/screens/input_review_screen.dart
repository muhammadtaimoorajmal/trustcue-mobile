import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_colors.dart';
import 'package:trustcue_mobile/core/theme/app_spacing.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_card.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';
import 'package:trustcue_mobile/core/widgets/app_text_field.dart';
import 'package:trustcue_mobile/features/input/domain/models/sensitive_data_candidate.dart';
import 'package:trustcue_mobile/features/input/domain/validation/message_text_validator.dart';
import 'package:trustcue_mobile/features/input/presentation/controllers/input_review_controller.dart';
import 'package:trustcue_mobile/features/localization/domain/models/app_language.dart';
import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';

/// Screen allowing users to inspect, correct, and optionally redact sensitive details
/// from prepared message text or OCR extraction results.
class InputReviewScreen extends GetView<InputReviewController> {
  const InputReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final canPop = await controller.handleBackNavigation();
        if (canPop) {
          Get.back();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(trOr('review_title', 'Review text')),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: trOr('back', 'Back'),
            onPressed: () async {
              final canPop = await controller.handleBackNavigation();
              if (canPop) {
                Get.back();
              }
            },
          ),
        ),
        body: AppPageBody(
          child: Obx(() {
            if (!controller.hasValidInput) {
              return _buildMissingInputState(theme);
            }
            return _buildReviewContent(theme, brightness);
          }),
        ),
      ),
    );
  }

  Widget _buildMissingInputState(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.pagePaddingLarge),
        AppCard(
          child: Column(
            children: [
              Icon(
                Icons.find_in_page_outlined,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.pagePaddingSmall),
              Text(
                trOr('ui_no_text_to_review_c3fc68', 'No text to review'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                trOr(
                  'ui_there_is_no_active_message_or_b61f7b',
                  'There is no active message or OCR text ready for review. Prepare a message or select a screenshot first.',
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.pagePaddingSmall),
              AppButton.primary(
                label: trOr('ui_back_to_home_ce7472', 'Back to Home'),
                onPressed: () => Get.offAllNamed(AppRoutes.home),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewContent(ThemeData theme, Brightness brightness) {
    final isSuccessDark = brightness == Brightness.dark;
    final successColor = isSuccessDark
        ? AppColors.successDark
        : AppColors.successLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Privacy & Local-Only Boundary Banner
        Container(
          padding: const EdgeInsets.all(AppSpacing.pagePaddingSmall),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 20,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trOr(
                    'review_privacy_banner',
                    'Reviewing text does not analyze it or authorize uploading it.',
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.pagePaddingSmall),

        // Subtitle instructions
        Text(
          controller.isScreenshotSource
              ? trOr(
                  'review_instructions_ocr',
                  'Check the extracted text against your screenshot. Words or numbers may have been misread.',
                )
              : trOr(
                  'review_instructions_text',
                  'Check the message and remove details you do not want included.',
                ),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.pagePaddingSmall),

        // Screenshot Comparison Section (if screenshot source)
        if (controller.isScreenshotSource) ...[
          _buildScreenshotComparisonSection(theme, brightness),
          const SizedBox(height: AppSpacing.pagePaddingSmall),
        ],

        // Editable Text Editor
        AppTextField(
          controller: controller.textEditingController,
          focusNode: controller.focusNode,
          label: trOr('review_field_label', 'Message text'),
          hint: trOr(
            'review_field_hint',
            'Review and correct message content here...',
          ),
          multiline: true,
          minLines: 5,
          maxLines: 12,
          counterText: MessageTextValidator.formatCharacterCount(
            controller.codePointCount.value,
          ),
          errorText: controller.validationError.value?.message,
        ),
        const SizedBox(height: AppSpacing.pagePaddingSmall),

        // Review Action Toolbar (Wrap ensures clean 200% font scaling & >=48dp targets)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton.secondary(
              label: trOr(
                'review_check_sensitive_btn',
                'Check for sensitive details',
              ),
              onPressed: controller.checkSensitiveDetails,
            ),
            Tooltip(
              message: trOr(
                'review_redact_tooltip',
                'Replace highlighted text in editor with [REDACTED]',
              ),
              child: AppButton.secondary(
                label: trOr('review_redact_selection_btn', 'Redact selection'),
                icon: Icons.visibility_off_outlined,
                onPressed: controller.hasTextSelection.value
                    ? controller.redactSelectedText
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.pagePaddingSmall),

        // Sensitive Data Suggestions Section
        if (controller.hasDetected.value) ...[
          Semantics(
            liveRegion: true,
            child: _buildSensitiveDataSection(theme, brightness),
          ),
          const SizedBox(height: AppSpacing.pagePaddingSmall),
        ],

        // Read-only Final Text Preview
        _buildPreviewSection(theme, brightness),
        const SizedBox(height: AppSpacing.pagePaddingSmall),

        // Confirm Button
        AppButton.primary(
          label: trOr('review_confirm_btn', 'Confirm reviewed text'),
          onPressed: controller.isConfirmed.value
              ? null
              : () => controller.confirmReviewedText(),
        ),
        const SizedBox(height: AppSpacing.pagePaddingSmall),

        // Confirmed Success Banner & Analyze Action
        if (controller.isConfirmed.value) ...[
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle_outline, color: successColor, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      trOr(
                        'review_confirmed_banner',
                        'Reviewed text is ready on this device. It has not been analyzed or sent anywhere.',
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: successColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingSmall),
          AppButton.primary(
            label: trOr('review_analyze_btn', 'Analyze on this device'),
            onPressed: controller.analyzeOnThisDevice,
          ),
          const SizedBox(height: 4),
          Text(
            trOr(
              'review_analyze_note',
              'Checks the reviewed text using local rules. Nothing is uploaded.',
            ),
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.pagePaddingSmall),
        ],

        // Safe-use guidance card
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trOr('review_handling_title', 'How TrustCue handles your text'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                trOr(
                  'review_handling_desc',
                  'All corrections and redactions remain local to your device session.',
                ),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              AppButton.secondary(
                label: trOr('home_safe_use_btn', 'Review safe-use guidance'),
                onPressed: controller.openSafeUseGuidance,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.pagePaddingLarge),
      ],
    );
  }

  Widget _buildScreenshotComparisonSection(
    ThemeData theme,
    Brightness brightness,
  ) {
    if (!controller.isComparisonImageAvailable) {
      return AppCard(
        child: Row(
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 20,
              color: theme.hintColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                trOr(
                  'ui_screenshot_comparison_is_unavailable_you_c530ea',
                  'Screenshot comparison is unavailable; you can still review and edit the text.',
                ),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                trOr(
                  'ui_screenshot_comparison_a0ea31',
                  'Screenshot comparison',
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: controller.toggleComparisonImage,
                icon: Icon(
                  controller.showComparisonImage.value
                      ? Icons.expand_less
                      : Icons.expand_more,
                ),
                label: Text(
                  controller.showComparisonImage.value ? 'Hide' : 'Show',
                ),
              ),
            ],
          ),
          if (controller.showComparisonImage.value) ...[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(controller.reviewInput!.imagePath!),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSensitiveDataSection(ThemeData theme, Brightness brightness) {
    final candidates = controller.candidates;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            trOr('review_sensitive_heading', 'Possible sensitive details'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trOr(
              'review_sensitive_disclaimer',
              'These checks can miss information or flag ordinary text. Review the message yourself.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            trOr(
              'review_sensitive_ocr_note',
              'Redactions apply to this text, not to the original screenshot.',
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 12),
          if (candidates.isEmpty) ...[
            Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: theme.hintColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trOr(
                      'review_no_sensitive_found',
                      'No suggestions found. This does not mean the text contains no sensitive information.',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ] else ...[
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: controller.selectAllCandidates,
                  child: Text(trOr('review_select_all', 'Select all')),
                ),
                TextButton(
                  onPressed: controller.clearCandidateSelections,
                  child: Text(trOr('review_clear_all', 'Clear all')),
                ),
              ],
            ),
            const Divider(),
            ...candidates.map((c) => _buildCandidateTile(c, theme, brightness)),
          ],
        ],
      ),
    );
  }

  Widget _buildCandidateTile(
    SensitiveDataCandidate candidate,
    ThemeData theme,
    Brightness brightness,
  ) {
    final isSelected = controller.selectedCandidateIds.contains(candidate.id);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Semantics(
        label:
            '${candidate.type.placeholder}: ${candidate.maskedLabel}. ${candidate.contextSummary}',
        checked: isSelected,
        child: InkWell(
          onTap: () => controller.toggleCandidate(candidate.id),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.dividerColor,
              ),
              borderRadius: BorderRadius.circular(8),
              color: isSelected
                  ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => controller.toggleCandidate(candidate.id),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              candidate.type.placeholder,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                          Text(
                            candidate.maskedLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        candidate.contextSummary,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.8,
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
      ),
    );
  }

  static final RegExp _redactionTokenPattern = RegExp(
    r'\[(?:CARD NUMBER|VERIFICATION CODE|PHONE|EMAIL|REDACTED)\]',
  );

  /// Highlights redaction tokens inside preview text with strong high-contrast styling.
  TextSpan _buildHighlightedPreviewSpan(String text, ThemeData theme) {
    final baseStyle = theme.textTheme.bodyMedium;
    if (text.isEmpty) {
      return TextSpan(
        text: trOr('ui_no_text_entered_660906', '(No text entered)'),
        style: baseStyle,
      );
    }

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in _redactionTokenPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: baseStyle?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onPrimaryContainer,
            backgroundColor: theme.colorScheme.primaryContainer,
          ),
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  Widget _buildPreviewSection(ThemeData theme, Brightness brightness) {
    final currentPreview = controller.previewText.value;
    final redactedSpanCount = _redactionTokenPattern
        .allMatches(currentPreview)
        .length;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    trOr('review_preview_heading', 'Final text preview'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (redactedSpanCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$redactedSpanCount redacted ${redactedSpanCount == 1 ? 'span' : 'spans'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Directionality(
              textDirection: determineExcerptDirection(currentPreview),
              child: SelectableText.rich(
                _buildHighlightedPreviewSpan(currentPreview, theme),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
