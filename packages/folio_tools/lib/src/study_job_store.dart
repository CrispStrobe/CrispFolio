import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Storage backend for persistent background study job checkpoints
/// (`.folio-job.json`, STUDY-02).
abstract interface class StudyJobStore {
  Future<StudyJobRecord?> readJob(String jobId);
  Future<void> writeJob(StudyJobRecord record);
  Future<bool> deleteJob(String jobId);
  Future<List<StudyJobRecord>> listJobs();
}

/// Mixin interface for [Library] implementations that persist background
/// study job checkpoints alongside installed packs (STUDY-02).
abstract interface class StudyJobLibrary implements Library {
  StudyJobStore get studyJobStore;
}

/// In-memory [StudyJobStore] used by [MemoryLibrary], browser sessions without
/// filesystem access, and unit tests. Stores deep JSON copies so callers cannot
/// mutate persisted checkpoints in place.
class MemoryStudyJobStore implements StudyJobStore {
  final Map<String, String> _blobs = {};

  @override
  Future<StudyJobRecord?> readJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) {
      throw FormatException('Invalid study job id "$jobId"');
    }
    final raw = _blobs[jobId];
    if (raw == null) return null;
    final decoded = jsonDecode(raw) as Map<Object?, Object?>;
    return StudyJobRecord.fromJson(decoded.cast<String, Object?>());
  }

  @override
  Future<void> writeJob(StudyJobRecord record) async {
    if (!isValidStudyJobId(record.jobId)) {
      throw FormatException('Invalid study job id "${record.jobId}"');
    }
    _blobs[record.jobId] = jsonEncode(record.toJson());
  }

  @override
  Future<bool> deleteJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) {
      throw FormatException('Invalid study job id "$jobId"');
    }
    return _blobs.remove(jobId) != null;
  }

  @override
  Future<List<StudyJobRecord>> listJobs() async {
    final out = <StudyJobRecord>[];
    for (final raw in _blobs.values) {
      final decoded = jsonDecode(raw) as Map<Object?, Object?>;
      out.add(StudyJobRecord.fromJson(decoded.cast<String, Object?>()));
    }
    out.sort((a, b) => b.updatedAtIso.compareTo(a.updatedAtIso));
    return out;
  }
}
