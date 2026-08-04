import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fintrack/core/theme/app_theme.dart';

/// Helper functions untuk widget testing.
abstract class TestHelpers {
  /// Wrap widget dengan MaterialApp & tema FinTrack.
  static Widget withMaterial(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: Scaffold(body: child),
    );
  }

  /// Wrap widget dengan BlocProvider.
  static Widget withBloc<T extends StateStreamableSource<Object?>>(
    T bloc,
    Widget child,
  ) {
    return BlocProvider<T>.value(
      value: bloc,
      child: withMaterial(child),
    );
  }

  /// Wrap widget dengan multiple BlocProviders.
  static Widget withBlocs(
    List<BlocProvider> providers,
    Widget child,
  ) {
    return MultiBlocProvider(
      providers: providers,
      child: withMaterial(child),
    );
  }
}
