import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_package.dart';
import '../models/homestay_unit.dart';
import '../models/local_info.dart';
import 'auth_provider.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final localInfoProvider = Provider<LocalInfo>((ref) {
  return const LocalInfo();
});

final activeUnitsProvider = StreamProvider<List<HomestayUnit>>((ref) {
  final db = ref.watch(firestoreProvider);
  return db
      .collection('units')
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map(
        (snap) => snap.docs.map(HomestayUnit.fromDoc).toList(growable: false),
      );
});

final hostUnitsProvider = StreamProvider<List<HomestayUnit>>((ref) async* {
  final profile = await ref.watch(currentAppUserProvider.future);
  final db = ref.watch(firestoreProvider);
  yield* db
      .collection('units')
      .where('hostId', isEqualTo: profile.uid)
      .snapshots()
      .map(
        (snap) => snap.docs.map(HomestayUnit.fromDoc).toList(growable: false),
      );
});

final unitPackagesProvider =
    StreamProvider.family<List<ActivityPackage>, String>((ref, unitId) {
  final db = ref.watch(firestoreProvider);
  return db
      .collection('packages')
      .where('unitId', isEqualTo: unitId)
      .where('isAvailable', isEqualTo: true)
      .snapshots()
      .map(
        (snap) =>
            snap.docs.map(ActivityPackage.fromDoc).toList(growable: false),
      );
});

class ListingController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> saveUnit(HomestayUnit unit) async {
    state = const AsyncLoading();
    final db = ref.read(firestoreProvider);
    state = await AsyncValue.guard(() async {
      final refDoc = unit.id.isEmpty
          ? db.collection('units').doc()
          : db.collection('units').doc(unit.id);
      await refDoc.set(unit.toMap(), SetOptions(merge: true));
    });
  }

  Future<void> savePackage(ActivityPackage pkg) async {
    state = const AsyncLoading();
    final db = ref.read(firestoreProvider);
    state = await AsyncValue.guard(() async {
      final refDoc = pkg.id.isEmpty
          ? db.collection('packages').doc()
          : db.collection('packages').doc(pkg.id);
      await refDoc.set(pkg.toMap(), SetOptions(merge: true));
    });
  }
}

final listingControllerProvider =
    AsyncNotifierProvider<ListingController, void>(ListingController.new);