import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/feedback_entry.dart';
import '../../data/repositories/feedback_repository.dart';

// ---- Events -------------------------------------------------------------------
sealed class FeedbackEvent extends Equatable {
  const FeedbackEvent();
  @override
  List<Object?> get props => [];
}

class FeedbackStarted extends FeedbackEvent {
  final String ownerEmail;
  const FeedbackStarted(this.ownerEmail);
  @override
  List<Object?> get props => [ownerEmail];
}

class UserDetailsSubmitted extends FeedbackEvent {
  final UserDetails details;
  const UserDetailsSubmitted(this.details);
  @override
  List<Object?> get props => [details];
}

class BugDescriptionSubmitted extends FeedbackEvent {
  final BugReport bug;
  const BugDescriptionSubmitted(this.bug);
  @override
  List<Object?> get props => [bug];
}

class MediaAdded extends FeedbackEvent {
  final List<MediaItem> items;
  const MediaAdded(this.items);
  @override
  List<Object?> get props => [items];
}

class MediaRemoved extends FeedbackEvent {
  final int index;
  const MediaRemoved(this.index);
  @override
  List<Object?> get props => [index];
}

class FeedbackSubmitted extends FeedbackEvent {
  const FeedbackSubmitted();
}

class FeedbackStepBack extends FeedbackEvent {
  const FeedbackStepBack();
}

/// Fired by the Thank-you screen to start a fresh entry.
class FeedbackReset extends FeedbackEvent {
  const FeedbackReset();
}

// ---- State --------------------------------------------------------------------
enum FeedbackStep { userDetails, bugDescription, media, submitting, thankYou }

class FeedbackState extends Equatable {
  final FeedbackStep step;
  final String ownerEmail;
  final UserDetails user;
  final BugReport bug;
  final List<MediaItem> media;
  final String detectedDevice;
  final int totalSubmitted;
  final String? error;

  const FeedbackState({
    this.step = FeedbackStep.userDetails,
    this.ownerEmail = '',
    this.user = UserDetails.empty,
    this.bug = BugReport.empty,
    this.media = const [],
    this.detectedDevice = '',
    this.totalSubmitted = 0,
    this.error,
  });

  FeedbackState copyWith({
    FeedbackStep? step,
    String? ownerEmail,
    UserDetails? user,
    BugReport? bug,
    List<MediaItem>? media,
    String? detectedDevice,
    int? totalSubmitted,
    String? error,
    bool clearError = false,
  }) =>
      FeedbackState(
        step: step ?? this.step,
        ownerEmail: ownerEmail ?? this.ownerEmail,
        user: user ?? this.user,
        bug: bug ?? this.bug,
        media: media ?? this.media,
        detectedDevice: detectedDevice ?? this.detectedDevice,
        totalSubmitted: totalSubmitted ?? this.totalSubmitted,
        error: clearError ? null : (error ?? this.error),
      );

  /// 0-based index used by the progress indicator (3 input steps).
  int get stepIndex => switch (step) {
        FeedbackStep.userDetails => 0,
        FeedbackStep.bugDescription => 1,
        _ => 2,
      };

  @override
  List<Object?> get props =>
      [step, ownerEmail, user, bug, media, detectedDevice, totalSubmitted, error];
}

// ---- Bloc ---------------------------------------------------------------------
class FeedbackBloc extends Bloc<FeedbackEvent, FeedbackState> {
  final FeedbackRepository _repo;
  static const maxMedia = 6;

  FeedbackBloc(this._repo) : super(const FeedbackState()) {
    on<FeedbackStarted>(_onStarted);
    on<UserDetailsSubmitted>((e, emit) =>
        emit(state.copyWith(user: e.details, step: FeedbackStep.bugDescription, clearError: true)));
    on<BugDescriptionSubmitted>((e, emit) =>
        emit(state.copyWith(bug: e.bug, step: FeedbackStep.media, clearError: true)));
    on<MediaAdded>(_onMediaAdded);
    on<MediaRemoved>((e, emit) {
      final list = [...state.media]..removeAt(e.index);
      emit(state.copyWith(media: list, clearError: true));
    });
    on<FeedbackStepBack>(_onBack);
    on<FeedbackSubmitted>(_onSubmit);
    on<FeedbackReset>((e, emit) => emit(FeedbackState(
          ownerEmail: state.ownerEmail,
          detectedDevice: state.detectedDevice,
          totalSubmitted: state.totalSubmitted,
          bug: BugReport.empty.copyDevice(state.detectedDevice),
        )));
  }

  Future<void> _onStarted(FeedbackStarted e, Emitter<FeedbackState> emit) async {
    final device = await _repo.describeThisDevice();
    final count = await _repo.count();
    emit(FeedbackState(
      ownerEmail: e.ownerEmail,
      detectedDevice: device,
      totalSubmitted: count,
      bug: BugReport.empty.copyDevice(device),
    ));
  }

  void _onMediaAdded(MediaAdded e, Emitter<FeedbackState> emit) {
    final combined = [...state.media, ...e.items];
    if (combined.length > maxMedia) {
      emit(state.copyWith(
          media: combined.take(maxMedia).toList(),
          error: 'You can attach up to $maxMedia files per report.'));
    } else {
      emit(state.copyWith(media: combined, clearError: true));
    }
  }

  void _onBack(FeedbackStepBack e, Emitter<FeedbackState> emit) {
    final prev = switch (state.step) {
      FeedbackStep.media => FeedbackStep.bugDescription,
      FeedbackStep.bugDescription => FeedbackStep.userDetails,
      _ => state.step,
    };
    emit(state.copyWith(step: prev, clearError: true));
  }

  Future<void> _onSubmit(FeedbackSubmitted e, Emitter<FeedbackState> emit) async {
    emit(state.copyWith(step: FeedbackStep.submitting, clearError: true));
    try {
      await _repo.submit(FeedbackEntry(
        ownerEmail: state.ownerEmail,
        user: state.user,
        bug: state.bug,
        media: state.media,
        createdAt: DateTime.now(),
      ));
      emit(state.copyWith(step: FeedbackStep.thankYou, totalSubmitted: state.totalSubmitted + 1));
    } catch (err) {
      emit(state.copyWith(step: FeedbackStep.media, error: 'Could not save feedback: $err'));
    }
  }
}

extension on BugReport {
  BugReport copyDevice(String device) =>
      BugReport(title: title, description: description, device: device, severity: severity);
}
