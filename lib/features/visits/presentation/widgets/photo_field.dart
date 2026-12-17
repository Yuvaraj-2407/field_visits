import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/media/photo_picker_service.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/visit_form_cubit.dart';

/// Optional shop-front photo: take one, pick one, preview, change or remove.
class PhotoField extends StatelessWidget {
  const PhotoField({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VisitFormCubit>();

    return BlocListener<VisitFormCubit, VisitFormState>(
      listenWhen: (p, c) => p.photoIssueAt != c.photoIssueAt && c.photoIssue != null,
      listener: (context, state) {
        final denied = state.photoIssue == PhotoPickStatus.permissionDenied;
        context.showAppSnackBar(
          denied ? l10n.photoAccessDenied : l10n.photoFailed,
          icon: Icons.no_photography_outlined,
          actionLabel: denied ? l10n.openSettings : null,
          onAction: cubit.openSystemSettings,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: l10n.shopPhoto,
              children: [
                TextSpan(
                  text: '  ${l10n.photoOptional}',
                  style: TextStyle(color: context.colors.onSurfaceVariant),
                ),
              ],
            ),
            style: context.textStyles.titleSmall,
          ),
          AppSpacing.gapXs,
          BlocBuilder<VisitFormCubit, VisitFormState>(
            buildWhen: (p, c) =>
                p.photoVersion != c.photoVersion || p.isLoadingPhoto != c.isLoadingPhoto,
            builder: (context, state) {
              final Widget child;
              if (state.isLoadingPhoto) {
                child = const _PhotoFrame(
                  key: ValueKey('loading'),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                );
              } else if (state.photo != null) {
                child = _PhotoPreview(
                  key: ValueKey('photo-${state.photoVersion}'),
                  state: state,
                );
              } else {
                child = _EmptyPhoto(
                  key: const ValueKey('empty'),
                  canUseCamera: state.canUseCamera,
                );
              }
              return AnimatedSwitcher(
                duration: AppDurations.medium,
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.97, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: child,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({super.key, required this.child, this.dashed = false});

  final Widget child;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: dashed ? context.colors.surface : context.colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: context.colors.outlineVariant),
        ),
        child: child,
      ),
    );
  }
}

class _EmptyPhoto extends StatelessWidget {
  const _EmptyPhoto({super.key, required this.canUseCamera});

  final bool canUseCamera;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VisitFormCubit>();
    return _PhotoFrame(
      dashed: true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_a_photo_outlined, size: 32, color: context.colors.primary),
              AppSpacing.gapXs,
              Text(
                l10n.addShopPhoto,
                textAlign: TextAlign.center,
                style: context.textStyles.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              AppSpacing.gapSm,
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                children: [
                  if (canUseCamera)
                    FilledButton.tonalIcon(
                      key: const Key('takePhotoButton'),
                      onPressed: () => cubit.pickPhoto(PhotoSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.camera),
                    ),
                  OutlinedButton.icon(
                    key: const Key('choosePhotoButton'),
                    onPressed: () => cubit.pickPhoto(PhotoSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.gallery),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({super.key, required this.state});

  final VisitFormState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VisitFormCubit>();
    return _PhotoFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(state.photo!, fit: BoxFit.cover, gaplessPlayback: true),
          PositionedDirectional(
            end: AppSpacing.xs,
            bottom: AppSpacing.xs,
            child: Row(
              children: [
                if (state.canUseCamera)
                  _OverlayButton(
                    tooltip: l10n.camera,
                    icon: Icons.photo_camera_outlined,
                    onPressed: () => cubit.pickPhoto(PhotoSource.camera),
                  ),
                _OverlayButton(
                  tooltip: l10n.gallery,
                  icon: Icons.photo_library_outlined,
                  onPressed: () => cubit.pickPhoto(PhotoSource.gallery),
                ),
                _OverlayButton(
                  key: const Key('removePhotoButton'),
                  tooltip: l10n.removePhoto,
                  icon: Icons.delete_outline_rounded,
                  onPressed: cubit.removePhoto,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
