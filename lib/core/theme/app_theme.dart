import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_type.dart';

abstract final class AppTheme {
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    listTileTheme: const ListTileThemeData(
      titleTextStyle: TextStyle(
        fontSize: AppType.body,
        height: 1.4,
        color: AppColors.text,
        fontWeight: FontWeight.w500,
      ),
      subtitleTextStyle: TextStyle(
        fontSize: AppType.bodySmall,
        height: 1.45,
        color: AppColors.muted,
      ),
      minVerticalPadding: 12,
    ),
    // Transparent so the shared ribbon-blue canvas follows every route.
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _CrossFadePageTransitions(),
        TargetPlatform.iOS: _CrossFadePageTransitions(),
        TargetPlatform.windows: _CrossFadePageTransitions(),
        TargetPlatform.macOS: _CrossFadePageTransitions(),
        TargetPlatform.linux: _CrossFadePageTransitions(),
      },
    ),
    colorScheme: const ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.espresso,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.muted,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: AppColors.night,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.elevated,
      surfaceContainerHigh: AppColors.softSurface,
      error: AppColors.error,
      onError: AppColors.ink,
      secondary: AppColors.champagne,
      onSecondary: AppColors.ink,
      surfaceContainerHighest: AppColors.softSurface,
      primaryContainer: AppColors.ribbonBlue,
      onPrimaryContainer: AppColors.text,
      secondaryContainer: AppColors.softSurface,
      onSecondaryContainer: AppColors.text,
      inverseSurface: AppColors.cream,
      onInverseSurface: AppColors.ink,
      inversePrimary: AppColors.ribbonBlue,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.softSurface,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.softSurface,
      surfaceTintColor: Colors.transparent,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: AppType.title,
        fontWeight: FontWeight.w600,
        color: AppColors.text,
      ),
    ),
    // Master pack: bottom bar has no pill; the active tab is simply gold.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.night.withValues(alpha: .94),
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: AppType.caption,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.muted,
        ),
      ),
    ),
    // Readable mobile scale (see AppType): 14 / 16 / 18 / 20 / 22 / 26 / 34.
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontFamily: 'JimmyEditorial',
        fontSize: AppType.display,
        height: 1.15,
        color: AppColors.text,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'JimmyEditorial',
        fontSize: AppType.headline,
        height: 1.2,
        color: AppColors.text,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        fontSize: AppType.title,
        height: 1.25,
        color: AppColors.text,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        fontSize: AppType.body,
        height: 1.35,
        color: AppColors.text,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: TextStyle(
        fontSize: AppType.bodySmall,
        height: 1.35,
        color: AppColors.text,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        fontSize: AppType.body,
        height: 1.5,
        color: AppColors.text,
      ),
      bodyMedium: TextStyle(
        fontSize: AppType.body,
        height: 1.5,
        color: AppColors.text,
      ),
      bodySmall: TextStyle(
        fontSize: AppType.caption,
        height: 1.4,
        color: AppColors.muted,
      ),
      labelLarge: TextStyle(
        fontSize: AppType.bodySmall,
        height: 1.2,
        color: AppColors.text,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: TextStyle(
        fontSize: AppType.caption,
        height: 1.3,
        color: AppColors.muted,
      ),
    ),
  );
}

/// Pages are transparent over the shared backdrop, so the outgoing page must
/// fade out while the incoming one fades in or both would overlap.
class _CrossFadePageTransitions extends PageTransitionsBuilder {
  const _CrossFadePageTransitions();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(
          opacity: animation,
          child: FadeTransition(
            opacity: ReverseAnimation(secondaryAnimation),
            child: child,
          ),
        );
}
