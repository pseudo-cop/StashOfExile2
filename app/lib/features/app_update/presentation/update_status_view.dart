import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stashofexile2/core/config/app_info.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/features/app_update/presentation/update_cubit.dart';
import 'package:stashofexile2/features/app_update/presentation/update_state.dart';

/// The update status in the settings panel: the running version, whether a
/// newer one is out, and the button to check or install.
class UpdateStatusView extends StatelessWidget {
  /// Creates the view.
  const new({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<UpdateCubit, UpdateState>(
    builder: (context, state) {
      final cubit = context.read<UpdateCubit>();
      final text = Theme.of(context).textTheme;
      final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);

      Widget row(Widget status, [Widget? action]) => Padding(
        padding: const .only(top: 6),
        child: Row(
          children: [
            Expanded(child: status),
            if (action != null) ...[const SizedBox(width: 8), action],
          ],
        ),
      );

      final checkNow = TextButton(
        key: const Key('check-updates'),
        onPressed: cubit.check,
        child: const Text('Check now'),
      );

      return switch (state) {
        UpdateIdle() => row(
          Text('Version $appVersion', style: muted),
          checkNow,
        ),
        UpdateChecking() => row(
          Row(
            children: [
              const SizedBox.square(
                dimension: 12,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text('Checking for updates…', style: muted),
            ],
          ),
        ),
        UpdateUpToDate() => row(
          Text('Version $appVersion is the latest.', style: muted),
          checkNow,
        ),
        UpdateAvailable(:final release) => Padding(
          padding: const .only(top: 6),
          child: Container(
            padding: const .all(10),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.10),
              borderRadius: const .all(.circular(6)),
              border: .all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.system_update_alt_rounded,
                  size: 18,
                  color: AppColors.gold,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Text(
                        'Version ${release.version} is available',
                        style: text.labelLarge,
                      ),
                      InkWell(
                        key: const Key('release-notes'),
                        onTap: () => cubit.openReleasePage(release),
                        child: Text(
                          'What’s new',
                          style: muted?.copyWith(
                            color: AppColors.gold,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  key: const Key('install-update'),
                  onPressed: cubit.install,
                  child: Text(cubit.canInstall ? 'Install' : 'Download page'),
                ),
              ],
            ),
          ),
        ),
        UpdateDownloading(:final release, :final progress) => Padding(
          padding: const .only(top: 6),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(
                'Downloading ${release.version}…'
                '${progress == null ? '' : ' ${(progress * 100).round()}%'}',
                style: muted,
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: const .all(.circular(2)),
                child: LinearProgressIndicator(value: progress, minHeight: 4),
              ),
            ],
          ),
        ),
        UpdateInstalling(:final release) => row(
          Text(
            'Installing ${release.version}. The app restarts when done.',
            style: muted,
          ),
        ),
        UpdateFailed(:final message, :final release) => row(
          Row(
            crossAxisAlignment: .start,
            children: [
              const Padding(
                padding: .only(top: 1),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 15,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(message, style: muted)),
            ],
          ),
          TextButton(
            key: const Key('retry-update'),
            onPressed: release == null ? cubit.check : cubit.install,
            child: const Text('Try again'),
          ),
        ),
      };
    },
  );
}
