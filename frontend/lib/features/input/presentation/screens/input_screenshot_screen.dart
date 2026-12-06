import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/app/routes/app_routes.dart';
import 'package:trustcue_mobile/core/theme/app_spacing.dart';
import 'package:trustcue_mobile/core/widgets/app_button.dart';
import 'package:trustcue_mobile/core/widgets/app_card.dart';
import 'package:trustcue_mobile/core/widgets/app_page_body.dart';

import 'package:trustcue_mobile/features/localization/presentation/translations/app_translations.dart';

import '../controllers/input_screenshot_controller.dart';
import '../../domain/models/selected_image_descriptor.dart';

/// Screen allowing users to select, validate, interactively preview, and extract
/// text from a suspicious screenshot on-device.
class InputScreenshotScreen extends GetView<InputScreenshotController> {
  const InputScreenshotScreen({super.key, this.imageBuilder});

  final Widget Function(BuildContext context, String filePath)? imageBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      final canDirectlyPop =
          Navigator.of(context).canPop() &&
          (!controller.hasImage || controller.isNavigatingAway.value);

      return PopScope(
        canPop: canDirectlyPop,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await controller.handleBack(context);
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(trOr('screenshot_title', 'Screenshot')),
            leading: BackButton(
              onPressed: () => controller.handleBack(context),
            ),
          ),
          body: AppPageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: AppSpacing.pagePaddingSmall),
                if (!controller.hasImage) ...[
                  Text(
                    trOr(
                      'ui_choose_a_screenshot_of_the_message_776b6e',
                      'Choose a screenshot of the message you want to review.',
                    ),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trOr(
                      'ui_for_suspicious_messages_captured_in_an_02aaa7',
                      'For suspicious messages captured in an image.',
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingLarge),
                  AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            trOr(
                              'ui_image_preview_text_extraction_and_local_76ee90',
                              'Image preview, text extraction, and local checks are available. Results are indicators, not a verdict.',
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingSmall),
                  AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.photo_size_select_actual_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            trOr(
                              'ui_supported_formats_png_jpeg_up_to_98b7f2',
                              'Supported formats: PNG, JPEG (up to 10 MB, 20 MP).',
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (controller.validationError.value != null) ...[
                    const SizedBox(height: AppSpacing.pagePaddingSmall),
                    AppCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 20,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                controller.validationError.value!.message,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.pagePaddingLarge),
                  AppButton.primary(
                    label: trOr('ui_choose_image_6c406b', 'Choose image'),
                    icon: Icons.photo_library_outlined,
                    isLoading: controller.isProcessing.value,
                    onPressed: controller.isProcessing.value
                        ? null
                        : () => controller.chooseImage(),
                  ),
                ] else ...[
                  Text(
                    trOr('ui_screenshot_preview_3dc06a', 'Screenshot preview'),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trOr(
                      'ui_inspect_the_image_before_proceeding_zoom_0df4fb',
                      'Inspect the image before proceeding. Zoom and pan are available.',
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingLarge),
                  _buildPreviewArea(context, controller.selectedImage.value!),
                  const SizedBox(height: 8),
                  Text(
                    trOr(
                      'ui_pinch_or_drag_to_zoom_and_bf045f',
                      'Pinch or drag to zoom and pan.',
                    ),
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingLarge),
                  _buildDetailsCard(context, controller.selectedImage.value!),
                  const SizedBox(height: AppSpacing.pagePaddingSmall),
                  AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            trOr(
                              'ui_selected_for_local_preview_trustcue_has_374712',
                              'Selected for local preview. TrustCue has not uploaded or analyzed this image.',
                            ),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingSmall),
                  AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.translate_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            trOr(
                              'ui_text_extraction_currently_supports_latin_a2c507',
                              'Text extraction currently supports Latin-script text, including English. Urdu and Arabic text in images are not supported yet.',
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingSmall),
                  AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            trOr(
                              'ui_text_extraction_can_miss_or_misread_e2ca8b',
                              'Text extraction can miss or misread words. Check the result against your screenshot.',
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (controller.validationError.value != null) ...[
                    const SizedBox(height: AppSpacing.pagePaddingSmall),
                    AppCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 20,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                controller.validationError.value!.message,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.pagePaddingLarge),

                  // OCR extraction area
                  _buildOcrSection(context),

                  const SizedBox(height: AppSpacing.pagePaddingLarge),
                  AppButton.secondary(
                    label: trOr('ui_replace_image_bc0a10', 'Replace image'),
                    icon: Icons.refresh_outlined,
                    isLoading: controller.isProcessing.value,
                    onPressed:
                        (controller.isProcessing.value ||
                            controller.isExtracting.value)
                        ? null
                        : () => controller.chooseImage(),
                  ),
                  const SizedBox(height: AppSpacing.pagePaddingSmall),
                  AppButton.secondary(
                    label: trOr('ui_remove_image_5f94b0', 'Remove image'),
                    icon: Icons.delete_outline,
                    onPressed:
                        (controller.isProcessing.value ||
                            controller.isExtracting.value)
                        ? null
                        : () => controller.requestRemoveImage(context),
                  ),
                ],
                const SizedBox(height: AppSpacing.pagePaddingLarge),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trOr('ui_safety_reminder_6a2153', 'Safety reminder'),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        trOr(
                          'ui_check_the_image_for_passwords_otps_8487fb',
                          'Check the image for passwords, OTPs, account numbers, and personal details before reviewing.',
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.pagePaddingSmall),
                AppButton.secondary(
                  label: trOr(
                    'ui_review_safe_use_guidance_bff38e',
                    'Review safe-use guidance',
                  ),
                  onPressed: () {
                    if (Get.currentRoute != AppRoutes.guidance) {
                      Get.toNamed(AppRoutes.guidance);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildOcrSection(BuildContext context) {
    final theme = Theme.of(context);

    if (controller.isExtracting.value) {
      return AppCard(
        child: Column(
          children: [
            const SizedBox(height: 8),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              trOr(
                'ui_extracting_text_on_this_device_f282da',
                'Extracting text on this device...',
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              trOr(
                'ui_processing_image_with_on_device_latin_cebda7',
                'Processing image with on-device Latin model.',
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            AppButton.secondary(
              label: trOr('ui_cancel_extraction_89ecef', 'Cancel extraction'),
              icon: Icons.cancel_outlined,
              onPressed: () => controller.cancelExtraction(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    }

    if (controller.ocrFailure.value != null) {
      final failure = controller.ocrFailure.value!;
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        failure.message,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        failure.recoverySuggestion,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppButton.primary(
                    label: controller.isNativeSettling.value
                        ? 'Settling...'
                        : 'Retry extraction',
                    icon: Icons.refresh_outlined,
                    onPressed: controller.isNativeSettling.value
                        ? null
                        : () => controller.extractText(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary(
                    label: trOr(
                      'ui_enter_text_manually_ea9d3b',
                      'Enter text manually',
                    ),
                    icon: Icons.edit_note_outlined,
                    onPressed: () => controller.navigateToMessageInput(),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (controller.ocrResult.value != null) {
      final result = controller.ocrResult.value!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            trOr('ui_extracted_text_5ea632', 'Extracted text'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        trOr(
                          'ui_extracted_on_this_device_this_text_10fbb7',
                          'Extracted on this device. This text has not been reviewed or analyzed.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: SelectableText(
                    result.snapshot.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.pagePaddingSmall),
          AppButton.primary(
            label: trOr(
              'ui_review_and_correct_text_034a13',
              'Review and correct text',
            ),
            icon: Icons.rate_review_outlined,
            onPressed: () => controller.navigateToReview(),
          ),
          if (controller.reviewedResult.value != null) ...[
            const SizedBox(height: AppSpacing.pagePaddingSmall),
            AppCard(
              child: Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      trOr(
                        'ui_reviewed_text_confirmed_on_device_31ca4c',
                        'Reviewed text confirmed on device.',
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.pagePaddingSmall),
          AppButton.secondary(
            label: trOr('ui_extract_text_again_1f2dcd', 'Extract text again'),
            icon: Icons.document_scanner_outlined,
            onPressed: controller.isNativeSettling.value
                ? null
                : () => controller.extractText(),
          ),
        ],
      );
    }

    return AppButton.primary(
      label: trOr('ui_extract_text_fa5e79', 'Extract text'),
      icon: Icons.document_scanner_outlined,
      isLoading: controller.isProcessing.value,
      onPressed:
          (controller.isProcessing.value || controller.isNativeSettling.value)
          ? null
          : () => controller.extractText(),
    );
  }

  Widget _buildPreviewArea(
    BuildContext context,
    SelectedImageDescriptor image,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      height: 320,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InteractiveViewer(
        minScale: 0.8,
        maxScale: 4.0,
        child: Center(
          child: imageBuilder != null
              ? imageBuilder!(context, image.filePath)
              : Image.file(
                  File(image.filePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            size: 40,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            trOr(
                              'ui_unable_to_display_image_preview_362e41',
                              'Unable to display image preview.',
                            ),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildDetailsCard(
    BuildContext context,
    SelectedImageDescriptor image,
  ) {
    final theme = Theme.of(context);
    final sizeKb = (image.byteCount / 1024).toStringAsFixed(1);
    final sizeMb = (image.byteCount / (1024 * 1024)).toStringAsFixed(2);
    final formattedSize = image.byteCount > 1024 * 1024
        ? '$sizeMb MB'
        : '$sizeKb KB';
    final formatLabel = image.format.name.toUpperCase();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trOr('ui_image_details_c131a3', 'Image details'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            children: [
              Text(
                trOr('ui_format_041a5d', 'Format'),
                style: theme.textTheme.bodySmall,
              ),
              Text(
                formatLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            children: [
              Text(
                trOr('ui_dimensions_9f4ca9', 'Dimensions'),
                style: theme.textTheme.bodySmall,
              ),
              Text(
                '${image.width} × ${image.height} px',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            children: [
              Text(
                trOr('ui_file_size_45d0df', 'File size'),
                style: theme.textTheme.bodySmall,
              ),
              Text(
                formattedSize,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
