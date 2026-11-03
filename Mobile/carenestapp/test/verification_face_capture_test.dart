import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:carenestapp/core/network/api_client.dart';
import 'package:carenestapp/core/network/session_store.dart';
import 'package:carenestapp/core/theme/app_theme.dart';
import 'package:carenestapp/features/auth/models/authenticated_user.dart';
import 'package:carenestapp/features/verification/data/face_camera_session.dart';
import 'package:carenestapp/features/verification/data/verification_service.dart';
import 'package:carenestapp/features/verification/presentation/face_capture_dialog.dart';
import 'package:carenestapp/features/verification/presentation/verification_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _photo = ApiFile(
  bytes: base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg==',
  ),
  filename: 'test-face.png',
  mimeType: 'image/png',
);

class _Camera implements FaceCameraSession {
  _Camera({this.initError, this.pendingInit});
  final Object? initError;
  final Completer<void>? pendingInit;
  int initCalls = 0;
  int disposeCalls = 0;
  int photoCalls = 0;

  @override
  Future<void> initialize() async {
    initCalls++;
    if (pendingInit != null) await pendingInit!.future;
    if (initError != null) throw initError!;
  }

  @override
  Widget buildPreview() => const Center(child: Text('Camera test preview'));
  @override
  Future<ApiFile> takePhoto() async {
    photoCalls++;
    return _photo;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class _Service extends VerificationService {
  final deleted = <String>[];
  final uploadedTypes = <int>[];
  bool submitted = false;
  final request = <String, dynamic>{
    'id': 'draft',
    'requestType': 1,
    'status': 0,
    'documents': [
      for (final type in [1, 2, 3])
        {
          'id': 'document-$type',
          'documentType': type,
          'fileName': 'test-$type.jpg',
        },
    ],
  };
  @override
  Future<Map<String, dynamic>> detail(String id) async => request;
  @override
  Future<void> upload(
    String id,
    int type,
    ApiFile file,
    DateTime? issueDate,
  ) async {
    uploadedTypes.add(type);
    (request['documents'] as List).add({
      'id': 'new-face',
      'documentType': type,
      'fileName': file.filename,
    });
  }

  @override
  Future<void> submit(String id) async {
    submitted = true;
    request['status'] = 1;
  }

  @override
  Future<void> deleteDocument(String id, String documentId) async {
    deleted.add(documentId);
    (request['documents'] as List).removeWhere((d) => d['id'] == documentId);
  }
}

const _user = AuthenticatedUser(
  id: 'test-caregiver',
  email: 'test@example.test',
  firstName: 'Test',
  lastName: 'Caregiver',
  roles: {'caregiver'},
);

Future<void> _openDialog(
  WidgetTester tester,
  FaceCameraSession Function() factory, {
  void Function(ApiFile?)? onResult,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final photo = await showDialog<ApiFile>(
                context: context,
                builder: (_) => FaceCaptureDialog(cameraFactory: factory),
              );
              onResult?.call(photo);
            },
            child: const Text('Open test camera'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open test camera'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader('Lato')
          ..addFont(rootBundle.load('assets/fonts/Lato-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Lato-Bold.ttf')))
        .load();
  });

  test('Portrait is an image with a 5 MB limit, not a certificate PDF', () {
    expect(
      validateVerificationFile('face.pdf', 100, facePortraitDocumentType),
      isNotNull,
    );
    expect(
      validateVerificationFile(
        'face.png',
        5 * 1024 * 1024,
        facePortraitDocumentType,
      ),
      isNull,
    );
    expect(
      validateVerificationFile(
        'face.jpg',
        5 * 1024 * 1024 + 1,
        facePortraitDocumentType,
      ),
      isNotNull,
    );
  });

  testWidgets(
    'Camera capture stops the camera, supports retake, and returns only a confirmed photo',
    (tester) async {
      final first = _Camera();
      final second = _Camera();
      final cameras = [first, second];
      ApiFile? selected;
      await _openDialog(
        tester,
        () => cameras.removeAt(0),
        onResult: (value) => selected = value,
      );
      expect(first.initCalls, 1);
      await tester.tap(find.byKey(const ValueKey('face-take-photo')));
      await tester.pumpAndSettle();
      expect(first.photoCalls, 1);
      expect(first.disposeCalls, 1);
      expect(selected, isNull);
      await tester.tap(find.text('Chụp lại'));
      await tester.pumpAndSettle();
      expect(second.initCalls, 1);
      await tester.tap(find.byKey(const ValueKey('face-take-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dùng ảnh này'));
      await tester.pumpAndSettle();
      expect(selected, same(_photo));
      expect(second.disposeCalls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Denied camera permission displays recovery and can be closed without a photo',
    (tester) async {
      final camera = _Camera(
        initError: CameraException('CameraAccessDenied', 'test only'),
      );
      var returned = false;
      await _openDialog(
        tester,
        () => camera,
        onResult: (photo) {
          returned = true;
          expect(photo, isNull);
        },
      );
      expect(find.textContaining('Chưa được cấp quyền camera'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
      expect(camera.disposeCalls, 1);
      await tester.tap(find.byTooltip('Đóng camera'));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
    },
  );

  testWidgets(
    'Closing during initialization disposes the session and ignores late completion',
    (tester) async {
      final pending = Completer<void>();
      final camera = _Camera(pendingInit: pending);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: FaceCaptureDialog(cameraFactory: () => camera),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(camera.disposeCalls, 1);
      pending.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Camera is released on background and restarted on resume', (
    tester,
  ) async {
    final first = _Camera();
    final second = _Camera();
    final cameras = [first, second];
    await _openDialog(tester, () => cameras.removeAt(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(first.disposeCalls, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(second.initCalls, 1);
    await tester.tap(find.byTooltip('Đóng camera'));
    await tester.pumpAndSettle();
    expect(second.disposeCalls, 1);
  });

  testWidgets(
    'Portrait stays optional; camera starts only on click and the chosen image can be removed',
    (tester) async {
      var opened = 0;
      final camera = _Camera();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: VerificationEditor(
            user: _user,
            service: _Service(),
            requestId: 'draft',
            profileLoader: () async => {},
            faceCameraFactory: () {
              opened++;
              return camera;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(opened, 0);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('verification-submit')),
            )
            .onPressed,
        isNotNull,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-open-face-camera')),
      );
      await tester.tap(
        find.byKey(const ValueKey('verification-open-face-camera')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('face-take-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dùng ảnh này'));
      await tester.pumpAndSettle();
      expect(find.text('Ảnh đã sẵn sàng để gửi'), findsOneWidget);
      await tester.tap(find.text('Bỏ ảnh'));
      await tester.pumpAndSettle();
      expect(find.text('Ảnh đã sẵn sàng để gửi'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('verification-submit')),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Optional portrait already saved in a draft can be removed through the existing endpoint',
    (tester) async {
      final service = _Service();
      (service.request['documents'] as List).add({
        'id': 'saved-face',
        'documentType': facePortraitDocumentType,
        'fileName': 'face.jpg',
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: VerificationEditor(
            user: _user,
            service: service,
            requestId: 'draft',
            profileLoader: () async => {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bỏ ảnh'));
      await tester.tap(find.text('Bỏ ảnh'));
      await tester.pumpAndSettle();
      expect(service.deleted, ['saved-face']);
      expect(find.text('Đã có ảnh khuôn mặt trong bản nháp'), findsNothing);
    },
  );

  testWidgets(
    'A confirmed portrait is uploaded only when the owner submits the request',
    (tester) async {
      final camera = _Camera();
      final service = _Service();
      await SessionStore.save({
        'accessToken': 'test-only-access',
        'refreshToken': 'test-only-refresh',
        'user': {
          'id': _user.id,
          'email': _user.email,
          'firstName': _user.firstName,
          'lastName': _user.lastName,
          'roles': ['Caregiver'],
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VerificationEditor(
                      user: _user,
                      service: service,
                      requestId: 'draft',
                      profileLoader: () async => {},
                      faceCameraFactory: () => camera,
                    ),
                  ),
                ),
                child: const Text('Open test editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open test editor'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-open-face-camera')),
      );
      await tester.tap(
        find.byKey(const ValueKey('verification-open-face-camera')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('face-take-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dùng ảnh này'));
      await tester.pumpAndSettle();
      expect(service.uploadedTypes, isEmpty);
      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-submit')),
      );
      await tester.tap(find.byKey(const ValueKey('verification-submit')));
      await tester.pumpAndSettle();
      expect(service.uploadedTypes, [facePortraitDocumentType]);
      expect(service.submitted, isTrue);
      expect(find.text('Open test editor'), findsOneWidget);
    },
  );
}
