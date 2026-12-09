// Scope sederhana tanpa paket pihak ketiga:
// SiamStore disuntikkan lewat InheritedNotifier sehingga seluruh pohon widget
// dapat rebuild instan saat data berubah (simulasi real-time antar dashboard).

import 'package:flutter/widgets.dart';

import '../data/store.dart';

class SiamScope extends InheritedNotifier<SiamStore> {
  const SiamScope({super.key, required SiamStore store, required super.child})
      : super(notifier: store);

  static SiamStore of(BuildContext context) {
    final scope =
    context.dependOnInheritedWidgetOfExactType<SiamScope>();
    assert(scope != null, 'SiamScope tidak ditemukan di atas tree');
    return scope!.notifier!;
  }

  static SiamStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SiamScope>()?.notifier;
}

extension StoreContext on BuildContext {
  SiamStore get store => SiamScope.of(this);
}

/// Builder yang rebuild setiap store berubah.
class StoreView extends StatelessWidget {
  final Widget Function(BuildContext context, SiamStore store) builder;
  const StoreView({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final store = SiamScope.maybeOf(context);
    if (store == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: store,
      builder: (ctx, _) => builder(ctx, store),
    );
  }
}