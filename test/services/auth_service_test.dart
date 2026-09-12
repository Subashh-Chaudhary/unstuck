import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unstuck/services/auth_service.dart';

void main() {
  group('AuthService Provider Detection Tests', () {
    final authService = AuthService();

    test('Guest / null user returns false for all provider checks', () {
      expect(authService.hasGoogleAuth(null), isFalse);
      expect(authService.hasEmailAuth(null), isFalse);
      expect(authService.isGoogleUser(null), isFalse);
      expect(authService.getUserDisplayName(null), 'Guest Reader');
    });

    test('Email-only user is identified correctly', () {
      final user = User(
        id: 'user-email-only',
        appMetadata: {
          'provider': 'email',
          'providers': ['email'],
        },
        userMetadata: {'full_name': 'Email Reader'},
        aud: 'authenticated',
        createdAt: '2026-09-10T00:00:00Z',
        email: 'reader@example.com',
        identities: [
          const UserIdentity(
            id: 'ident-1',
            identityId: 'ident-id-1',
            userId: 'user-email-only',
            identityData: {'email': 'reader@example.com'},
            provider: 'email',
            lastSignInAt: '2026-09-10T00:00:00Z',
            createdAt: '2026-09-10T00:00:00Z',
            updatedAt: '2026-09-10T00:00:00Z',
          ),
        ],
      );

      expect(authService.hasEmailAuth(user), isTrue);
      expect(authService.hasGoogleAuth(user), isFalse);
      expect(authService.isGoogleUser(user), isFalse);
    });

    test('Google-only OAuth user is identified correctly', () {
      final user = User(
        id: 'user-google-only',
        appMetadata: {
          'provider': 'google',
          'providers': ['google'],
        },
        userMetadata: {'full_name': 'Google Reader'},
        aud: 'authenticated',
        createdAt: '2026-09-10T00:00:00Z',
        email: 'googler@example.com',
        identities: [
          const UserIdentity(
            id: 'ident-google',
            identityId: 'ident-google-id',
            userId: 'user-google-only',
            identityData: {'email': 'googler@example.com'},
            provider: 'google',
            lastSignInAt: '2026-09-10T00:00:00Z',
            createdAt: '2026-09-10T00:00:00Z',
            updatedAt: '2026-09-10T00:00:00Z',
          ),
        ],
      );

      expect(authService.hasGoogleAuth(user), isTrue);
      expect(authService.hasEmailAuth(user), isFalse);
      expect(authService.isGoogleUser(user), isTrue);
    });

    test('Multi-provider user (both Email and Google linked) is recognized as having both', () {
      final user = User(
        id: 'user-both-linked',
        appMetadata: {
          'provider': 'email',
          'providers': ['email', 'google'],
        },
        userMetadata: {'full_name': 'Subash Tharu'},
        aud: 'authenticated',
        createdAt: '2026-09-10T00:00:00Z',
        email: 'subashtharu.dev@gmail.com',
        identities: [
          const UserIdentity(
            id: 'ident-1',
            identityId: 'ident-id-1',
            userId: 'user-both-linked',
            identityData: {'email': 'subashtharu.dev@gmail.com'},
            provider: 'email',
            lastSignInAt: '2026-09-10T00:00:00Z',
            createdAt: '2026-09-10T00:00:00Z',
            updatedAt: '2026-09-10T00:00:00Z',
          ),
          const UserIdentity(
            id: 'ident-google',
            identityId: 'ident-google-id',
            userId: 'user-both-linked',
            identityData: {'email': 'subashtharu.dev@gmail.com'},
            provider: 'google',
            lastSignInAt: '2026-09-12T00:00:00Z',
            createdAt: '2026-09-12T00:00:00Z',
            updatedAt: '2026-09-12T00:00:00Z',
          ),
        ],
      );

      expect(authService.hasEmailAuth(user), isTrue);
      expect(authService.hasGoogleAuth(user), isTrue);
      expect(authService.isGoogleUser(user), isFalse);
    });
  });
}
