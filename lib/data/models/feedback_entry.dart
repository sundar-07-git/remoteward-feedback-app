import 'package:equatable/equatable.dart';

enum MediaType { image, video }

class MediaItem extends Equatable {
  /// Local path while drafting; after submission this is the saved location
  /// (e.g. "Download/RemoteWardFeedback/media/abc_1.jpg").
  final String path;

  /// content:// URI returned by MediaStore (Android 10+), if any.
  final String? uri;
  final MediaType type;

  const MediaItem({required this.path, required this.type, this.uri});

  MediaItem copyWith({String? path, String? uri}) =>
      MediaItem(path: path ?? this.path, uri: uri ?? this.uri, type: type);

  @override
  List<Object?> get props => [path, uri, type];
}

class UserDetails extends Equatable {
  final String name;
  final String email;
  final String contact;
  const UserDetails({required this.name, required this.email, required this.contact});

  static const empty = UserDetails(name: '', email: '', contact: '');

  @override
  List<Object?> get props => [name, email, contact];
}

class BugReport extends Equatable {
  final String title;
  final String description;
  final String device;
  final String severity; // Low / Medium / High / Critical
  const BugReport({
    required this.title,
    required this.description,
    required this.device,
    required this.severity,
  });

  static const empty = BugReport(title: '', description: '', device: '', severity: 'Medium');

  @override
  List<Object?> get props => [title, description, device, severity];
}

class FeedbackEntry extends Equatable {
  final int? id;
  final String ownerEmail;
  final UserDetails user;
  final BugReport bug;
  final List<MediaItem> media;
  final DateTime createdAt;

  const FeedbackEntry({
    this.id,
    required this.ownerEmail,
    required this.user,
    required this.bug,
    required this.media,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, ownerEmail, user, bug, media, createdAt];
}

class DeviceOwner extends Equatable {
  final String uid;
  final String email;
  final String name;
  const DeviceOwner({required this.uid, required this.email, required this.name});

  @override
  List<Object?> get props => [uid, email, name];
}
