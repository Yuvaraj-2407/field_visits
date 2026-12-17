import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/media/photo_picker_service.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/visit.dart';
import '../../domain/usecases/visit_usecases.dart';

part 'visit_form_state.dart';

/// Form state for creating or editing a visit, including its photo.
class VisitFormCubit extends Cubit<VisitFormState> {
  VisitFormCubit({
    required AddVisit addVisit,
    required UpdateVisit updateVisit,
    required GetVisitPhoto getVisitPhoto,
    required PhotoPickerService photoPicker,
    this.onSaved,
    Visit? initialVisit,
    DateTime Function()? clock,
  })  : _addVisit = addVisit,
        _updateVisit = updateVisit,
        _getVisitPhoto = getVisitPhoto,
        _photoPicker = photoPicker,
        _clock = clock ?? DateTime.now,
        super(
          VisitFormState.from(
            initialVisit,
            canUseCamera: photoPicker.supports(PhotoSource.camera),
          ),
        ) {
    if (initialVisit != null && initialVisit.hasPhoto) {
      _loadExistingPhoto(initialVisit.id);
    }
  }

  /// Called once a visit is safe on the phone, to start uploading it.
  final void Function()? onSaved;

  final AddVisit _addVisit;
  final UpdateVisit _updateVisit;
  final GetVisitPhoto _getVisitPhoto;
  final PhotoPickerService _photoPicker;
  final DateTime Function() _clock;

  void shopNameChanged(String value) => emit(state.copyWith(shopName: value));

  void outcomeChanged(VisitOutcome value) => emit(state.copyWith(outcome: value));

  void noteChanged(String value) => emit(state.copyWith(note: value));

  Future<void> pickPhoto(PhotoSource source) async {
    final result = await _photoPicker.pick(source);
    if (isClosed) return;
    switch (result.status) {
      case PhotoPickStatus.picked:
        emit(state.copyWith(photo: () => result.bytes, photoChanged: true));
      case PhotoPickStatus.cancelled:
        break;
      case PhotoPickStatus.permissionDenied:
      case PhotoPickStatus.failed:
        emit(state.copyWith(photoIssue: result.status, photoIssueAt: _clock()));
    }
  }

  void removePhoto() => emit(state.copyWith(photo: () => null, photoChanged: true));

  Future<void> openSystemSettings() => _photoPicker.openSystemSettings();

  Future<void> submit() async {
    if (state.isSubmitting) return;
    if (!state.isValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(status: VisitFormStatus.submitting, errorMessage: () => null));

    final original = state.initialVisit;
    final result = original == null
        ? await _addVisit(
            AddVisitParams(
              shopName: state.shopName,
              outcome: state.outcome!,
              note: state.note,
              photo: state.photo,
            ),
          )
        : await _updateVisit(
            UpdateVisitParams(
              original.copyWith(
                shopName: state.shopName,
                outcome: state.outcome,
                note: state.note,
              ),
              // Only touch the stored photo if the user changed it here.
              photo: state.photoChanged ? state.photo : null,
              removePhoto: state.photoChanged && state.photo == null,
            ),
          );

    if (result is Ok<Visit>) onSaved?.call();
    if (isClosed) return;
    result.when(
      ok: (_) => emit(state.copyWith(status: VisitFormStatus.success)),
      err: (failure) => emit(
        state.copyWith(
          status: VisitFormStatus.failure,
          errorMessage: () => failure.message,
        ),
      ),
    );
  }

  Future<void> _loadExistingPhoto(String visitId) async {
    final bytes = await _getVisitPhoto(visitId);
    if (isClosed || state.photoChanged) return;
    emit(state.copyWith(photo: () => bytes, isLoadingPhoto: false));
  }
}
