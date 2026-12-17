part of 'visit_form_cubit.dart';

enum VisitFormStatus { editing, submitting, success, failure }

final class VisitFormState extends Equatable {
  const VisitFormState({
    this.initialVisit,
    this.shopName = '',
    this.outcome,
    this.note = '',
    this.status = VisitFormStatus.editing,
    this.showErrors = false,
    this.errorMessage,
    this.photo,
    this.photoVersion = 0,
    this.photoChanged = false,
    this.isLoadingPhoto = false,
    this.canUseCamera = false,
    this.photoIssue,
    this.photoIssueAt,
  });

  factory VisitFormState.from(Visit? visit, {required bool canUseCamera}) => VisitFormState(
        initialVisit: visit,
        shopName: visit?.shopName ?? '',
        outcome: visit?.outcome,
        note: visit?.note ?? '',
        isLoadingPhoto: visit?.hasPhoto ?? false,
        canUseCamera: canUseCamera,
      );

  /// Null when creating; the visit being edited otherwise.
  final Visit? initialVisit;
  final String shopName;
  final VisitOutcome? outcome;
  final String note;
  final VisitFormStatus status;

  /// Errors only show after the first submit attempt.
  final bool showErrors;
  final String? errorMessage;

  /// Shop-front photo (JPEG bytes), if any.
  final Uint8List? photo;

  /// Bumped on every photo change. Used for equality instead of comparing
  /// hundreds of KB of bytes on every rebuild.
  final int photoVersion;

  /// True once the user picked or removed a photo in this form.
  final bool photoChanged;
  final bool isLoadingPhoto;
  final bool canUseCamera;

  /// Last problem picking a photo (drives a snackbar).
  final PhotoPickStatus? photoIssue;
  final DateTime? photoIssueAt;

  bool get isEditing => initialVisit != null;
  bool get isValid => shopName.trim().isNotEmpty && outcome != null;
  bool get isSubmitting => status == VisitFormStatus.submitting;

  // The UI turns these into translated messages.
  bool get showShopNameError => showErrors && shopName.trim().isEmpty;
  bool get showOutcomeError => showErrors && outcome == null;

  VisitFormState copyWith({
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    VisitFormStatus? status,
    bool? showErrors,
    String? Function()? errorMessage,
    Uint8List? Function()? photo,
    bool? photoChanged,
    bool? isLoadingPhoto,
    PhotoPickStatus? photoIssue,
    DateTime? photoIssueAt,
  }) {
    return VisitFormState(
      initialVisit: initialVisit,
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      status: status ?? this.status,
      showErrors: showErrors ?? this.showErrors,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      photo: photo != null ? photo() : this.photo,
      photoVersion: photo != null ? photoVersion + 1 : photoVersion,
      photoChanged: photoChanged ?? this.photoChanged,
      isLoadingPhoto: isLoadingPhoto ?? this.isLoadingPhoto,
      canUseCamera: canUseCamera,
      photoIssue: photoIssue ?? this.photoIssue,
      photoIssueAt: photoIssueAt ?? this.photoIssueAt,
    );
  }

  @override
  List<Object?> get props => [
        initialVisit,
        shopName,
        outcome,
        note,
        status,
        showErrors,
        errorMessage,
        photoVersion,
        photoChanged,
        isLoadingPhoto,
        photoIssue,
        photoIssueAt,
      ];
}
