import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'study_job_store.dart';

/// Disk-backed [StudyJobStore] storing `<library>/jobs/<jobId>.folio-job.json`
/// checkpoints using atomic write-then-rename swaps so crashes or abrupt
/// interruptions never leave half-written JSON behind (STUDY-02).
class FolderStudyJobStore implements StudyJobStore {
  FolderStudyJobStore(Directory libraryFolder) : dir = Directory('${libraryFolder.path}/jobs');

  final Directory dir;

  static const _suffix = '.folio-job.json';

  File _fileFor(String jobId) {
    if (!isValidStudyJobId(jobId)) {
      throw FormatException('Unsafe study job id "$jobId"');
    }
    return File('${dir.path}/$jobId$_suffix');
  }

  @override
  Future<StudyJobRecord?> readJob(String jobId) async {
    final file = _fileFor(jobId);
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<Object?, Object?>) {
      throw FormatException('Corrupt study job checkpoint for "$jobId"');
    }
    return StudyJobRecord.fromJson(decoded.cast<String, Object?>());
  }

  @override
  Future<void> writeJob(StudyJobRecord record) async {
    final target = _fileFor(record.jobId);
    await dir.create(recursive: true);
    final tmp = File('${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}');
    final encoded = '${const JsonEncoder.withIndent('  ').convert(record.toJson())}\n';
    await tmp.writeAsString(encoded, flush: true);
    await tmp.rename(target.path);
  }

  @override
  Future<bool> deleteJob(String jobId) async {
    final file = _fileFor(jobId);
    if (!await file.exists()) return false;
    await file.delete();
    return true;
  }

  @override
  Future<List<StudyJobRecord>> listJobs() async {
    if (!await dir.exists()) return const [];
    final out = <StudyJobRecord>[];
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (!name.endsWith(_suffix)) continue;
      try {
        final decoded = jsonDecode(await entity.readAsString());
        if (decoded is Map<Object?, Object?>) {
          out.add(StudyJobRecord.fromJson(decoded.cast<String, Object?>()));
        }
      } on FormatException {
        // Ignore corrupt/orphan checkpoint files rather than blocking other jobs.
      }
    }
    out.sort((a, b) => b.updatedAtIso.compareTo(a.updatedAtIso));
    return out;
  }
}
