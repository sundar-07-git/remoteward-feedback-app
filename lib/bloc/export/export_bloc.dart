import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/feedback_entry.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/export_service.dart';

// ---- Events -------------------------------------------------------------------
sealed class ExportEvent extends Equatable {
  const ExportEvent();
  @override
  List<Object?> get props => [];
}

class ExportRequested extends ExportEvent {
  final DeviceOwner owner;
  const ExportRequested(this.owner);
  @override
  List<Object?> get props => [owner];
}

class ExportDismissed extends ExportEvent {
  const ExportDismissed();
}

// ---- State --------------------------------------------------------------------
enum ExportStatus { idle, authenticating, exporting, success, failure }

class ExportState extends Equatable {
  final ExportStatus status;
  final String? savedPath;
  final int rows;
  final String? message;
  const ExportState({this.status = ExportStatus.idle, this.savedPath, this.rows = 0, this.message});

  @override
  List<Object?> get props => [status, savedPath, rows, message];
}

// ---- Bloc ---------------------------------------------------------------------
/// Export flow: biometric / device-credential check → read SQLite → write CSV
/// to Downloads via scoped storage.
class ExportBloc extends Bloc<ExportEvent, ExportState> {
  final BiometricService _bio;
  final FeedbackRepository _repo;
  final ExportService _export;

  ExportBloc(this._bio, this._repo, this._export) : super(const ExportState()) {
    on<ExportRequested>(_onExport);
    on<ExportDismissed>((e, emit) => emit(const ExportState()));
  }

  Future<void> _onExport(ExportRequested e, Emitter<ExportState> emit) async {
    final entries = await _repo.all();
    if (entries.isEmpty) {
      emit(const ExportState(status: ExportStatus.failure, message: 'No feedback to export yet.'));
      return;
    }

    emit(const ExportState(status: ExportStatus.authenticating));
    if (!await _bio.isAvailable()) {
      emit(const ExportState(
          status: ExportStatus.failure,
          message: 'Set up a fingerprint or screen lock on this device to export data.'));
      return;
    }
    final ok = await _bio.authenticate('Confirm it\'s you to export ${entries.length} feedback entries');
    if (!ok) {
      emit(const ExportState(status: ExportStatus.failure, message: 'Authentication failed. Export cancelled.'));
      return;
    }

    emit(const ExportState(status: ExportStatus.exporting));
    try {
      final saved = await _export.exportToDownloads(e.owner, entries);
      emit(ExportState(status: ExportStatus.success, savedPath: saved.displayPath, rows: entries.length));
    } catch (err) {
      emit(ExportState(status: ExportStatus.failure, message: 'Export failed: $err'));
    }
  }
}
