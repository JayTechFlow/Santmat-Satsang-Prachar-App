import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:santmat_satsang_prachar/core/di/service_locator_registrations.dart';
import 'package:santmat_satsang_prachar/core/services/firestore_service.dart';
import 'package:santmat_satsang_prachar/core/storage/secure_storage_service.dart';
import 'package:santmat_satsang_prachar/features/authentication/data/datasources/firebase_auth_datasource.dart';
import 'package:santmat_satsang_prachar/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUser extends Fake implements User {
  _FakeUser({
    required this.uidValue,
    this.emailValue,
    this.displayNameValue,
    this.phoneNumberValue,
    this.photoURLValue,
  });

  final String uidValue;
  final String? emailValue;
  final String? displayNameValue;
  final String? phoneNumberValue;
  final String? photoURLValue;

  @override
  String get uid => uidValue;

  @override
  String? get email => emailValue;

  @override
  String? get displayName => displayNameValue;

  @override
  String? get phoneNumber => phoneNumberValue;

  @override
  String? get photoURL => photoURLValue;

  @override
  bool get isAnonymous => false;
}

class _FakeUserCredential extends Fake implements UserCredential {
  _FakeUserCredential(this.userValue);

  final User? userValue;

  @override
  User? get user => userValue;
}

class _FakeAuthDataSource extends Fake implements FirebaseAuthDataSource {
  User? fakeCurrentUser;
  UserCredential? googleCredential;
  UserCredential? phoneCredential;

  @override
  User? get currentUser => fakeCurrentUser;

  @override
  Future<UserCredential?> signInWithGoogle() async => googleCredential;

  @override
  Future<UserCredential> signInWithPhone(
    String verificationId,
    String smsCode,
  ) async {
    return phoneCredential!;
  }
}

class _FakeSecureStorageService extends Fake implements SecureStorageService {
  @override
  Future<void> clearLegacyFirebaseTokenCopies() async {}

  @override
  Future<void> setUserId(String userId) async {}

  @override
  Future<void> clearAuthTokens() async {}
}

// ignore: subtype_of_sealed_class
class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot({required this.existsValue, this.dataValue});

  final bool existsValue;
  final Map<String, dynamic>? dataValue;

  @override
  bool get exists => existsValue;

  @override
  Map<String, dynamic>? data() => dataValue;
}

class _FakeFirestoreService extends Fake implements FirestoreService {
  final Map<String, Map<String, dynamic>> docs = {};
  final List<Map<String, dynamic>> setCalls = [];
  final List<Map<String, dynamic>> updateCalls = [];
  bool throwOnUpdate = false;

  @override
  Future<DocumentSnapshot> getDocument(
    String collectionPath,
    String documentId,
  ) async {
    final key = '$collectionPath/$documentId';
    final data = docs[key];
    return _FakeDocumentSnapshot(existsValue: data != null, dataValue: data);
  }

  @override
  Future<void> setDocument(
    String collectionPath,
    String documentId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    setCalls.add({
      'collection': collectionPath,
      'id': documentId,
      'data': data,
    });
    docs['$collectionPath/$documentId'] = Map<String, dynamic>.from(data);
  }

  @override
  Future<void> updateDocument(
    String collectionPath,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    if (throwOnUpdate) {
      throw Exception('Simulated Firestore write failure');
    }
    updateCalls.add({
      'collection': collectionPath,
      'id': documentId,
      'data': data,
    });
    final existing = docs['$collectionPath/$documentId'] ?? {};
    docs['$collectionPath/$documentId'] = {...existing, ...data};
  }
}

void main() {
  late _FakeAuthDataSource fakeAuthDataSource;
  late _FakeFirestoreService fakeFirestoreService;
  late _FakeSecureStorageService fakeSecureStorage;
  late SharedPreferences prefs;
  late ProviderContainer container;
  late AuthRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    fakeAuthDataSource = _FakeAuthDataSource();
    fakeFirestoreService = _FakeFirestoreService();
    fakeSecureStorage = _FakeSecureStorageService();

    final repoProvider = Provider<AuthRepositoryImpl>(
      (ref) => AuthRepositoryImpl(fakeAuthDataSource, prefs, ref),
    );

    container = ProviderContainer(
      overrides: [
        firestoreServiceProvider.overrideWithValue(fakeFirestoreService),
        secureStorageServiceProvider.overrideWithValue(fakeSecureStorage),
      ],
    );
    repository = container.read(repoProvider);
  });

  tearDown(() {
    container.dispose();
  });

  group('AuthRepositoryImpl Admin sync fields (photoURL & lastLogin)', () {
    test(
      'registerUserProfile writes both photoUrl and photoURL and lastLogin',
      () async {
        const photo = 'https://lh3.googleusercontent.com/a/avatar.jpg';
        fakeAuthDataSource.fakeCurrentUser = _FakeUser(
          uidValue: 'uid-google-1',
          emailValue: 'devotee@example.com',
          displayNameValue: 'Devotee',
          photoURLValue: photo,
        );

        final result = await repository.registerUserProfile(
          name: 'Devotee',
          email: 'devotee@example.com',
        );

        expect(result.isSuccess, isTrue);
        expect(fakeFirestoreService.setCalls, hasLength(1));
        final payload =
            fakeFirestoreService.setCalls.first['data'] as Map<String, dynamic>;
        expect(payload['photoUrl'], equals(photo));
        expect(payload['photoURL'], equals(photo));
        expect(payload['lastLogin'], isA<FieldValue>());
        expect(payload['createdAt'], isA<FieldValue>());
        expect(payload['updatedAt'], isA<FieldValue>());
      },
    );

    test('registerWithPhone writes lastLogin server timestamp', () async {
      fakeAuthDataSource.fakeCurrentUser = _FakeUser(
        uidValue: 'uid-phone-1',
        phoneNumberValue: '+919876543210',
      );

      final result = await repository.registerWithPhone(name: 'Phone Devotee');

      expect(result.isSuccess, isTrue);
      expect(fakeFirestoreService.setCalls, hasLength(1));
      final payload =
          fakeFirestoreService.setCalls.first['data'] as Map<String, dynamic>;
      expect(payload['lastLogin'], isA<FieldValue>());
    });

    test(
      'signInWithGoogle updates lastLogin, photoUrl, and photoURL for existing user without customPhotoUrl',
      () async {
        const photo = 'https://lh3.googleusercontent.com/a/new-avatar.jpg';
        final user = _FakeUser(
          uidValue: 'uid-google-2',
          emailValue: 'existing@example.com',
          photoURLValue: photo,
        );
        fakeAuthDataSource.googleCredential = _FakeUserCredential(user);
        fakeFirestoreService.docs['users/uid-google-2'] = {
          'uid': 'uid-google-2',
          'name': 'Existing User',
          'role': 'mobile_user',
        };

        final result = await repository.signInWithGoogle();

        expect(result.isSuccess, isTrue);
        expect(fakeFirestoreService.updateCalls, hasLength(1));
        final updates =
            fakeFirestoreService.updateCalls.first['data']
                as Map<String, dynamic>;
        expect(updates['lastLogin'], isA<FieldValue>());
        expect(updates['photoUrl'], equals(photo));
        expect(updates['photoURL'], equals(photo));
      },
    );

    test(
      'signInWithGoogle preserves customPhotoUrl and only updates lastLogin',
      () async {
        final user = _FakeUser(
          uidValue: 'uid-google-3',
          photoURLValue: 'https://lh3.googleusercontent.com/a/google.jpg',
        );
        fakeAuthDataSource.googleCredential = _FakeUserCredential(user);
        fakeFirestoreService.docs['users/uid-google-3'] = {
          'uid': 'uid-google-3',
          'customPhotoUrl': 'https://storage.example.com/custom.jpg',
          'photoUrl': 'https://storage.example.com/custom.jpg',
        };

        final result = await repository.signInWithGoogle();

        expect(result.isSuccess, isTrue);
        expect(fakeFirestoreService.updateCalls, hasLength(1));
        final updates =
            fakeFirestoreService.updateCalls.first['data']
                as Map<String, dynamic>;
        expect(updates['lastLogin'], isA<FieldValue>());
        expect(updates.containsKey('photoUrl'), isFalse);
        expect(updates.containsKey('photoURL'), isFalse);
      },
    );

    test(
      'signInWithPhone updates lastLogin for existing user and skips if doc missing',
      () async {
        final user = _FakeUser(
          uidValue: 'uid-phone-2',
          phoneNumberValue: '+919876543210',
        );
        fakeAuthDataSource.phoneCredential = _FakeUserCredential(user);

        // First: profile does not exist yet (e.g. during registration OTP)
        final unregisteredResult = await repository.signInWithPhone(
          'vid',
          '123456',
        );
        expect(unregisteredResult.isSuccess, isTrue);
        expect(fakeFirestoreService.updateCalls, isEmpty);

        // Second: profile exists (regular login)
        fakeFirestoreService.docs['users/uid-phone-2'] = {
          'uid': 'uid-phone-2',
          'role': 'mobile_user',
        };
        final loginResult = await repository.signInWithPhone('vid', '123456');
        expect(loginResult.isSuccess, isTrue);
        expect(fakeFirestoreService.updateCalls, hasLength(1));
        final updates =
            fakeFirestoreService.updateCalls.first['data']
                as Map<String, dynamic>;
        expect(updates['lastLogin'], isA<FieldValue>());
      },
    );

    test(
      'signInWithPhone does not fail login if metadata update throws',
      () async {
        final user = _FakeUser(
          uidValue: 'uid-phone-3',
          phoneNumberValue: '+919876543210',
        );
        fakeAuthDataSource.phoneCredential = _FakeUserCredential(user);
        fakeFirestoreService.docs['users/uid-phone-3'] = {'uid': 'uid-phone-3'};
        fakeFirestoreService.throwOnUpdate = true;

        final result = await repository.signInWithPhone('vid', '123456');
        expect(result.isSuccess, isTrue);
      },
    );
  });
}
